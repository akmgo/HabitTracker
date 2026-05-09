import Foundation
import SwiftData

@Model
final class Habit {
    var id: UUID = UUID()
    var name: String = ""
    var notes: String? = nil
    var sortOrder: Int = 0
    var icon: String = "star.fill"
    var color: String = "#5C7CFA"
    var goalType: GoalType.RawValue = GoalType.atLeast.rawValue
    var goalCount: Int = 1
    var goalPeriod: GoalPeriod.RawValue = GoalPeriod.daily.rawValue
    var scheduledDays: [Int] = []
    var reminderTimes: [Date] = []
    var isArchived: Bool = false
    var createdAt: Date = Date()
    var modifiedAt: Date = Date()
    var archivedAt: Date? = nil
    var sharingStatus: SharingStatus.RawValue = SharingStatus.private.rawValue
    var sharedHabitMetaID: UUID? = nil
    var ownerID: String = ""

    @Relationship(deleteRule: .cascade, inverse: \Entry.habit)
    var entries: [Entry]? = []

    @Relationship(inverse: \UserProfile.habits)
    var owner: UserProfile? = nil

    init(
        id: UUID = UUID(),
        name: String,
        notes: String? = nil,
        sortOrder: Int = 0,
        icon: String = "star.fill",
        color: String = "#5C7CFA",
        goalType: GoalType = .atLeast,
        goalCount: Int = 1,
        goalPeriod: GoalPeriod = .daily,
        scheduledDays: [Int] = [],
        reminderTimes: [Date] = [],
        isArchived: Bool = false,
        createdAt: Date = Date(),
        modifiedAt: Date = Date(),
        archivedAt: Date? = nil,
        sharingStatus: SharingStatus = .private,
        sharedHabitMetaID: UUID? = nil,
        ownerID: String = ""
    ) {
        self.id = id
        self.name = name
        self.notes = notes
        self.sortOrder = sortOrder
        self.icon = icon
        self.color = color
        self.goalType = goalType.rawValue
        self.goalCount = goalCount
        self.goalPeriod = goalPeriod.rawValue
        self.scheduledDays = scheduledDays
        self.reminderTimes = reminderTimes
        self.isArchived = isArchived
        self.createdAt = createdAt
        self.modifiedAt = modifiedAt
        self.archivedAt = archivedAt
        self.sharingStatus = sharingStatus.rawValue
        self.sharedHabitMetaID = sharedHabitMetaID
        self.ownerID = ownerID
    }

    // MARK: - Computed

    var wrappedGoalType: GoalType {
        get { GoalType(rawValue: goalType) ?? .atLeast }
        set { goalType = newValue.rawValue }
    }

    var wrappedGoalPeriod: GoalPeriod {
        get { GoalPeriod(rawValue: goalPeriod) ?? .daily }
        set { goalPeriod = newValue.rawValue }
    }

    var wrappedSharingStatus: SharingStatus {
        get { SharingStatus(rawValue: sharingStatus) ?? .private }
        set { sharingStatus = newValue.rawValue }
    }

    var isScheduledForToday: Bool {
        guard !scheduledDays.isEmpty else { return true }
        return scheduledDays.contains(Calendar.current.component(.weekday, from: Date()))
    }

    func entry(for date: Date) -> Entry? {
        let targetDay = date.startOfDay
        return entries?.first { Calendar.current.isDate($0.date, inSameDayAs: targetDay) }
    }

    func isCompleted(on date: Date) -> Bool {
        guard let entry = entry(for: date) else { return false }
        return entry.entryStatus == .done
    }

    func isSkipped(on date: Date) -> Bool {
        guard let entry = entry(for: date) else { return false }
        return entry.entryStatus == .skipped
    }
}

extension Habit {
    static let sampleMeditation = Habit(name: "冥想", notes: "每天早晨冥想 10 分钟", icon: "brain.head.profile", color: "#7950F2")
    static let sampleRunning = Habit(name: "跑步", notes: "户外慢跑", icon: "figure.run", color: "#F783AC", goalCount: 3, goalPeriod: .weekly)
    static let sampleReading = Habit(name: "阅读", notes: "睡前阅读 30 分钟", icon: "book.fill", color: "#40C057")
}
