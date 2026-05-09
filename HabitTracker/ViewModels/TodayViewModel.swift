import SwiftUI
import SwiftData
import Observation
@MainActor
@Observable
final class TodayViewModel {
    var selectedDate: Date = Date.today
    var completedExpanded = false

    private let service: HabitService

    init(modelContainer: ModelContainer) {
        self.service = HabitService(modelContainer: modelContainer)
    }

    init(modelContext: ModelContext) {
        self.service = HabitService(modelContext: modelContext)
    }

    // MARK: - Data access

    func fetchActiveHabits() -> [Habit] {
        (try? service.fetchActiveHabits()) ?? []
    }

    var completedCount: Int {
        fetchActiveHabits()
            .filter { $0.isScheduledForToday && $0.isCompleted(on: selectedDate) }
            .count
    }

    var activeCount: Int {
        fetchActiveHabits()
            .filter { habit in
                habit.isScheduledForToday
                && !habit.isCompleted(on: selectedDate)
                && !habit.isSkipped(on: selectedDate)
            }
            .count
    }

    var allDone: Bool {
        activeCount == 0 && totalScheduledCount > 0
    }

    var totalScheduledCount: Int {
        fetchActiveHabits().filter { $0.isScheduledForToday }.count
    }

    // MARK: - Actions

    func toggleHabit(_ habit: Habit) {
        let date = selectedDate
        if habit.isCompleted(on: date) {
            undoCheckIn(habit: habit, date: date)
        } else {
            checkIn(habit: habit, date: date)
        }
    }

    func checkIn(habit: Habit, date: Date) {
        do {
            try service.checkIn(habit: habit, date: date, status: .done)
        } catch {
            print("[TodayViewModel] checkIn failed: \(error)")
        }
    }

    func skipHabit(_ habit: Habit) {
        do {
            try service.checkIn(habit: habit, date: selectedDate, status: .skipped)
        } catch {
            print("[TodayViewModel] skipHabit failed: \(error)")
        }
    }

    func undoCheckIn(habit: Habit, date: Date) {
        do {
            try service.deleteEntry(for: habit, date: date)
            try service.save()
        } catch {
            print("[TodayViewModel] undoCheckIn failed: \(error)")
        }
    }

    // MARK: - Streak

    func currentStreak(for habit: Habit) -> Int {
        let entries = (try? service.fetchEntries(
            for: habit,
            from: Date.today.addingDays(-365),
            to: Date.today
        )) ?? []

        let result = StreakCalculator.calculate(
            habit: habit,
            entries: entries,
            from: Date.today.addingDays(-365),
            to: Date.today
        )
        return result.currentStreak
    }

    // MARK: - Navigation

    func goToToday() { selectedDate = Date.today }
    func goToDate(_ date: Date) { selectedDate = date }

    var isToday: Bool { selectedDate.isSameDay(as: Date.today) }
    var isYesterday: Bool { selectedDate.isSameDay(as: Date.today.addingDays(-1)) }
    var isTomorrow: Bool { selectedDate.isSameDay(as: Date.today.addingDays(1)) }

    var formattedDate: String {
        if isToday { return "今天" }
        if isYesterday { return "昨天" }
        if isTomorrow { return "明天" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日 EEEE"
        return formatter.string(from: selectedDate)
    }
}
