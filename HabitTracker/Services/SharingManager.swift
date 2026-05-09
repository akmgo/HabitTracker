import SwiftUI
import SwiftData

@MainActor
@Observable
final class SharingManager {
    static let shared = SharingManager()
    var modelContext: ModelContext?
    var refreshToken = 0
    private init() {}

    func configure(modelContext: ModelContext? = nil, userID: String, displayName: String) {
        self.modelContext = modelContext ?? self.modelContext
    }

    // MARK: - Create shared habit

    func createSharedMeta(from habit: Habit, userID: String) -> SharedHabitMeta {
        guard let ctx = modelContext else { fatalError("SharingManager not configured") }
        let meta = SharedHabitMeta(
            ownerAppleUserID: userID,
            title: habit.name,
            icon: habit.icon,
            color: habit.color,
            goalType: habit.wrappedGoalType,
            goalCount: habit.goalCount,
            goalPeriod: habit.wrappedGoalPeriod,
            inviteCode: SharedHabitMeta.generateInviteCode()
        )
        ctx.insert(meta)

        // Create membership for owner
        let membership = HabitMembership(
            appleUserID: userID,
            displayName: UserIdentity.shared.displayName,
            avatarLetter: String(UserIdentity.shared.displayName.prefix(1)),
            avatarColor: habit.color,
            avatarData: UserIdentity.shared.avatarThumbnailData,
            role: .owner
        )
        membership.sharedHabitMeta = meta
        ctx.insert(membership)

        // Link habit
        habit.sharingStatus = SharingStatus.shared.rawValue
        habit.sharedHabitMetaID = meta.id
        habit.ownerID = userID
        try? ctx.save()
        return meta
    }

    func joinSharedHabit(inviteCode: String, userID: String) -> Habit? {
        guard let ctx = modelContext else { return nil }
        let descriptor = FetchDescriptor<SharedHabitMeta>(
            predicate: #Predicate { $0.inviteCode == inviteCode && $0.isActive }
        )
        guard let meta = (try? ctx.fetch(descriptor))?.first else { return nil }

        // Check existing membership
        let memberDescriptor = FetchDescriptor<HabitMembership>(
            predicate: #Predicate { $0.appleUserID == userID }
        )
        let existingMemberships = (try? ctx.fetch(memberDescriptor)) ?? []
        if existingMemberships.contains(where: { $0.sharedHabitMeta?.id == meta.id }) {
            return nil // already joined
        }

        // Create membership
        let membership = HabitMembership(
            appleUserID: userID,
            displayName: UserIdentity.shared.displayName,
            avatarLetter: String(UserIdentity.shared.displayName.prefix(1)),
            avatarColor: meta.color,
            avatarData: UserIdentity.shared.avatarThumbnailData,
            role: .member
        )
        membership.sharedHabitMeta = meta
        ctx.insert(membership)

        // Create local Habit copy
        let habit = Habit(
            name: meta.title,
            icon: meta.icon,
            color: meta.color,
            goalType: meta.wrappedGoalType,
            goalCount: meta.goalCount,
            goalPeriod: meta.wrappedGoalPeriod,
            sharingStatus: .shared,
            sharedHabitMetaID: meta.id,
            ownerID: meta.ownerAppleUserID
        )
        ctx.insert(habit)
        try? ctx.save()

        return habit
    }

    // MARK: - Check in

    func checkIn(metaID: UUID, userID: String) async throws {
        guard let ctx = modelContext else { throw SharingError.notConfigured }
        let today = Date.today

        // Dedup: check existing
        let allEntries = FetchDescriptor<SharedEntry>()
        let existing = (try? ctx.fetch(allEntries)) ?? []
        if existing.contains(where: { $0.sharedHabitMeta?.id == metaID && $0.appleUserID == userID && $0.date.isSameDay(as: today) }) {
            print("[SharingManager] checkIn skipped: already exists")
            return // idempotent — don't throw, just skip
        }

        // Fetch meta
        let metaDescriptor = FetchDescriptor<SharedHabitMeta>(predicate: #Predicate { $0.id == metaID })
        guard let meta = (try? ctx.fetch(metaDescriptor))?.first else {
            print("[SharingManager] checkIn failed: meta not found")
            return
        }

        let entry = SharedEntry(
            appleUserID: userID,
            displayName: UserIdentity.shared.displayName,
            avatarLetter: String(UserIdentity.shared.displayName.prefix(1)),
            avatarColor: "#5C7CFA",
            avatarData: UserIdentity.shared.avatarThumbnailData,
            date: today
        )
        entry.sharedHabitMeta = meta
        ctx.insert(entry)

        // Also write local Habit Entry
        let allHabits = FetchDescriptor<Habit>()
        if let localHabit = (try? ctx.fetch(allHabits))?.first(where: { $0.sharedHabitMetaID == metaID }) {
            let localEntry = Entry(habit: localHabit, date: today, status: .done)
            localEntry.sharedEntryID = entry.id
            ctx.insert(localEntry)
        }

        try ctx.save()
        refreshToken &+= 1

        print("[SharingManager] checkIn OK: metaID=\(metaID), user=\(userID.prefix(8))")
    }

    func undoCheckIn(metaID: UUID, userID: String) {
        guard let ctx = modelContext else { return }
        let today = Date.today
        let allEntries = FetchDescriptor<SharedEntry>()
        guard let existing = (try? ctx.fetch(allEntries))?.first(where: {
            $0.sharedHabitMeta?.id == metaID && $0.appleUserID == userID && $0.date.isSameDay(as: today)
        }) else {
            print("[SharingManager] undoCheckIn: no entry to undo")
            return
        }

        // Remove linked local Entry first
        let allLocal = FetchDescriptor<Entry>()
        if let localEntry = (try? ctx.fetch(allLocal))?.first(where: { $0.sharedEntryID == existing.id }) {
            ctx.delete(localEntry)
        }

        ctx.delete(existing)
        try? ctx.save()
        refreshToken &+= 1

        print("[SharingManager] undoCheckIn OK: metaID=\(metaID)")
    }

    // MARK: - Fetch

    func fetchActiveMetas() -> [SharedHabitMeta] {
        guard let ctx = modelContext else { return [] }
        let descriptor = FetchDescriptor<SharedHabitMeta>(
            predicate: #Predicate { $0.isActive },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        return (try? ctx.fetch(descriptor)) ?? []
    }

    func fetchSharedEntries(for metaID: UUID, on date: Date) -> [SharedEntry] {
        guard let ctx = modelContext else { return [] }
        let start = date.startOfDay
        let end = Calendar.current.date(byAdding: .day, value: 1, to: start) ?? date
        let descriptor = FetchDescriptor<SharedEntry>(
            predicate: #Predicate { $0.date >= start && $0.date < end },
            sortBy: [SortDescriptor(\.completedAt)]
        )
        return ((try? ctx.fetch(descriptor)) ?? []).filter { $0.sharedHabitMeta?.id == metaID }
    }

    /// Check if current user has checked in today for the given shared habit
    func isCheckedToday(metaID: UUID, userID: String) -> Bool {
        fetchSharedEntries(for: metaID, on: Date.today).contains { $0.appleUserID == userID }
    }

    // MARK: - Avatar sync

    /// Propagate updated avatar to all existing memberships and recent shared entries
    func updateMyAvatar(userID: String) {
        guard let ctx = modelContext,
              let avatarData = UserIdentity.shared.avatarThumbnailData else { return }

        // Update all memberships for this user
        let memberDescriptor = FetchDescriptor<HabitMembership>(
            predicate: #Predicate { $0.appleUserID == userID }
        )
        if let memberships = try? ctx.fetch(memberDescriptor) {
            for m in memberships {
                m.avatarData = avatarData
            }
        }

        // Update recent shared entries (last 7 days)
        let weekAgo = Date.today.addingDays(-7)
        let entriesDescriptor = FetchDescriptor<SharedEntry>(
            predicate: #Predicate { $0.appleUserID == userID && $0.date >= weekAgo }
        )
        if let entries = try? ctx.fetch(entriesDescriptor) {
            for e in entries {
                e.avatarData = avatarData
            }
        }

        try? ctx.save()
    }

    // MARK: - Display name sync

    /// Propagate updated display name to all existing memberships and recent shared entries
    func updateMyDisplayName(userID: String, newName: String) {
        guard let ctx = modelContext else { return }

        let memberDescriptor = FetchDescriptor<HabitMembership>(
            predicate: #Predicate { $0.appleUserID == userID }
        )
        if let memberships = try? ctx.fetch(memberDescriptor) {
            for m in memberships {
                m.displayName = newName
            }
        }

        let weekAgo = Date.today.addingDays(-7)
        let entriesDescriptor = FetchDescriptor<SharedEntry>(
            predicate: #Predicate { $0.appleUserID == userID && $0.date >= weekAgo }
        )
        if let entries = try? ctx.fetch(entriesDescriptor) {
            for e in entries {
                e.displayName = newName
            }
        }

        try? ctx.save()
    }

    // MARK: - Stop sharing

    func stopSharing(metaID: UUID) {
        guard let ctx = modelContext else { return }
        let descriptor = FetchDescriptor<SharedHabitMeta>(predicate: #Predicate { $0.id == metaID })
        if let meta = (try? ctx.fetch(descriptor))?.first {
            meta.isActive = false
        }
        // Reset local habits
        let habitDescriptor = FetchDescriptor<Habit>(predicate: #Predicate { $0.sharedHabitMetaID == metaID })
        if let habits = try? ctx.fetch(habitDescriptor) {
            for h in habits {
                h.sharingStatus = SharingStatus.private.rawValue
                h.sharedHabitMetaID = nil
            }
        }
        try? ctx.save()

    }
}

enum SharingError: LocalizedError {
    case notConfigured
    case alreadyCheckedIn
    var errorDescription: String? {
        switch self {
        case .notConfigured: "请先登录 Apple 账号"
        case .alreadyCheckedIn: "今天已经打过卡了"
        }
    }
}
