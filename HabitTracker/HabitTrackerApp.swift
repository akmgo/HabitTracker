import SwiftUI
import SwiftData
import UserNotifications

@main
struct HabitTrackerApp: App {
    let modelContainer: ModelContainer
    @State private var notificationService = NotificationService.shared
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    init() {
        do {
            let schema = Schema([UserProfile.self, Habit.self, Entry.self, SharedHabitMeta.self, HabitMembership.self, SharedEntry.self])
            let config = ModelConfiguration(isStoredInMemoryOnly: false, allowsSave: true)
            modelContainer = try ModelContainer(for: schema, configurations: config)

            let ctx = modelContainer.mainContext
            let descriptor = FetchDescriptor<Habit>()
            let count = (try? ctx.fetchCount(descriptor)) ?? 0
            if count == 0 {
                let service = HabitService(modelContainer: modelContainer)
                try? service.generateSampleData()
            }
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            if hasCompletedOnboarding {
                ContentView()
                    .task { await setupNotifications() }
            } else {
                OnboardingView()
            }
        }
        .modelContainer(modelContainer)
    }

    private func setupNotifications() async {
        notificationService.registerCategories()
        let granted = await notificationService.requestPermission()
        if granted {
            await scheduleDailySummary()
        }
    }

    private func scheduleDailySummary() async {
        let hour = UserDefaults.standard.integer(forKey: "notifyHour")
        let notifyHour = hour > 0 ? hour : 21
        let scope = UserDefaults.standard.integer(forKey: "notifyScope")

        let content = UNMutableNotificationContent()
        let service = HabitService(modelContainer: modelContainer)

        var personalPending = 0
        var sharedPending = 0

        if scope == 0 || scope == 1 {
            let habits = (try? service.fetchActiveHabits()) ?? []
            personalPending = habits.filter { $0.isScheduledForToday && !$0.isCompleted(on: Date.today) && $0.wrappedSharingStatus != .shared }.count
        }
        if scope == 0 || scope == 2 {
            let metas = SharingManager.shared.fetchActiveMetas()
            let userID = UserIdentity.shared.userID
            sharedPending = metas.filter { !SharingManager.shared.isCheckedToday(metaID: $0.id, userID: userID) }.count
        }

        var body = ""
        if personalPending > 0 && sharedPending > 0 {
            body = "还有 \(personalPending) 个个人习惯和 \(sharedPending) 个共享习惯未完成"
        } else if personalPending > 0 {
            body = "还有 \(personalPending) 个习惯未完成"
        } else if sharedPending > 0 {
            body = "还有 \(sharedPending) 个共享习惯未完成"
        } else {
            return
        }

        content.title = "今日习惯提醒"
        content.body = body
        content.sound = .default

        var components = DateComponents()
        components.hour = notifyHour
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)

        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["daily-summary"])
        let request = UNNotificationRequest(identifier: "daily-summary", content: content, trigger: trigger)
        try? await UNUserNotificationCenter.current().add(request)
    }
}
