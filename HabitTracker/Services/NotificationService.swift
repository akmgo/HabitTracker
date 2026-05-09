import UserNotifications
import SwiftData

@MainActor
final class NotificationService {
    static let shared = NotificationService()

    private let center = UNUserNotificationCenter.current()

    private init() {}

    // MARK: - Permission

    func requestPermission() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            return granted
        } catch {
            print("[NotificationService] Permission error: \(error)")
            return false
        }
    }

    func checkPermissionStatus() async -> UNAuthorizationStatus {
        let settings = await center.notificationSettings()
        return settings.authorizationStatus
    }

    // MARK: - Habit reminders

    func scheduleReminder(for habit: Habit) async {
        await removeReminders(for: habit)

        guard !habit.reminderTimes.isEmpty else { return }

        for reminderDate in habit.reminderTimes {
            let components = Calendar.current.dateComponents([.hour, .minute], from: reminderDate)

            let trigger = UNCalendarNotificationTrigger(
                dateMatching: components,
                repeats: true
            )

            let content = UNMutableNotificationContent()
            content.title = habit.name
            content.body = notificationBody(for: habit)
            content.sound = .default
            content.userInfo = [
                "habitID": habit.id.uuidString,
                "type": "reminder",
            ]
            content.categoryIdentifier = "HABIT_REMINDER"

            let identifier = "reminder-\(habit.id)-\(components.hour ?? 0)-\(components.minute ?? 0)"
            let request = UNNotificationRequest(
                identifier: identifier,
                content: content,
                trigger: trigger
            )

            do {
                try await center.add(request)
            } catch {
                print("[NotificationService] Schedule error: \(error)")
            }
        }
    }

    func removeReminders(for habit: Habit) async {
        let pending = await center.pendingNotificationRequests()
        let toRemove = pending.filter { $0.identifier.hasPrefix("reminder-\(habit.id)") }
        center.removePendingNotificationRequests(withIdentifiers: toRemove.map(\.identifier))
    }

    func removeAllReminders() {
        center.removeAllPendingNotificationRequests()
    }

    private func notificationBody(for habit: Habit) -> String {
        let streak = calculateCurrentStreakQuick(for: habit)

        var parts: [String] = []
        if let notes = habit.notes, !notes.isEmpty {
            parts.append(notes)
        }
        if streak > 1 {
            parts.append("已连续 \(streak) 天")
        }

        if parts.isEmpty {
            return "该打卡啦，保持好习惯！"
        }
        return parts.joined(separator: " · ")
    }

    // MARK: - Evening summary

    func scheduleEveningSummary() {
        let content = UNMutableNotificationContent()
        content.title = "今日习惯总结"
        content.body = "来看看今天的完成情况吧"
        content.sound = .default
        content.userInfo = ["type": "summary"]
        content.categoryIdentifier = "EVENING_SUMMARY"

        var components = DateComponents()
        components.hour = 21
        components.minute = 0

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(
            identifier: "evening-summary",
            content: content,
            trigger: trigger
        )

        Task {
            try? await center.add(request)
        }
    }

    func removeEveningSummary() {
        center.removePendingNotificationRequests(withIdentifiers: ["evening-summary"])
    }

    // MARK: - Notification categories

    func registerCategories() {
        let completeAction = UNNotificationAction(
            identifier: "COMPLETE_HABIT",
            title: "标记完成",
            options: .foreground
        )
        let skipAction = UNNotificationAction(
            identifier: "SKIP_HABIT",
            title: "跳过",
            options: .destructive
        )

        let reminderCategory = UNNotificationCategory(
            identifier: "HABIT_REMINDER",
            actions: [completeAction, skipAction],
            intentIdentifiers: [],
            options: .customDismissAction
        )

        let summaryCategory = UNNotificationCategory(
            identifier: "EVENING_SUMMARY",
            actions: [],
            intentIdentifiers: []
        )

        center.setNotificationCategories([reminderCategory, summaryCategory])
    }

    // MARK: - Reschedule all

    func rescheduleAllReminders(for habits: [Habit]) async {
        removeAllReminders()
        for habit in habits where !habit.isArchived {
            await scheduleReminder(for: habit)
        }
        scheduleEveningSummary()
    }

    // MARK: - Badge

    func updateBadge(for habits: [Habit]) {
        let today = Date.today
        let activeCount = habits.filter { habit in
            habit.isScheduledForToday && !habit.isArchived
        }.count
        let completedCount = habits.filter { habit in
            habit.isCompleted(on: today) && !habit.isArchived
        }.count
        let remaining = max(0, activeCount - completedCount)

        Task {
            try? await center.setBadgeCount(remaining)
        }
    }

    // MARK: - Quick streak

    private func calculateCurrentStreakQuick(for habit: Habit) -> Int {
        let entries = (habit.entries ?? []).sorted { $0.date > $1.date }
        let today = Date.today
        guard !entries.isEmpty else { return 0 }

        // Check if most recent entry is today
        guard entries.first?.date.isSameDay(as: today) ?? false,
              entries.first?.entryStatus == .done else {
            return 0
        }

        var streak = 0
        var checkDate = today
        for entry in entries {
            if entry.date.isSameDay(as: checkDate), entry.entryStatus == .done {
                streak += 1
                checkDate = checkDate.addingDays(-1)
            } else if entry.date < checkDate {
                break
            }
        }
        return streak
    }
}
