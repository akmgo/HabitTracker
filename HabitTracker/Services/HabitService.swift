import Foundation
import SwiftData

@MainActor
final class HabitService {
    private let modelContainer: ModelContainer
    let modelContext: ModelContext

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
        self.modelContext = modelContainer.mainContext
    }

    init(modelContext: ModelContext) {
        self.modelContainer = modelContext.container
        self.modelContext = modelContext
    }

    // MARK: - Habit

    func createHabit(
        name: String,
        notes: String? = nil,
        icon: String = "star.fill",
        color: String = "#5C7CFA",
        goalType: GoalType = .atLeast,
        goalCount: Int = 1,
        goalPeriod: GoalPeriod = .daily,
        scheduledDays: [Int] = [],
        reminderTimes: [Date] = []
    ) throws -> Habit {
        let maxOrder = try fetchActiveHabits().map(\.sortOrder).max() ?? -1
        let habit = Habit(
            name: name,
            notes: notes,
            sortOrder: maxOrder + 1,
            icon: icon,
            color: color,
            goalType: goalType,
            goalCount: goalCount,
            goalPeriod: goalPeriod,
            scheduledDays: scheduledDays,
            reminderTimes: reminderTimes
        )
        modelContext.insert(habit)
        try modelContext.save()
        return habit
    }

    func fetchActiveHabits() throws -> [Habit] {
        let descriptor = FetchDescriptor<Habit>(
            predicate: #Predicate { !$0.isArchived },
            sortBy: [SortDescriptor(\.sortOrder)]
        )
        return try modelContext.fetch(descriptor)
    }

    func fetchArchivedHabits() throws -> [Habit] {
        let descriptor = FetchDescriptor<Habit>(
            predicate: #Predicate { $0.isArchived },
            sortBy: [SortDescriptor(\.archivedAt, order: .reverse)]
        )
        return try modelContext.fetch(descriptor)
    }

    func fetchHabitsForToday() throws -> [Habit] {
        let today = Date.today
        return try fetchActiveHabits().filter { habit in
            habit.isScheduledForToday && !habit.isCompleted(on: today)
        }
    }

    func fetchCompletedHabitsForToday() throws -> [Habit] {
        let today = Date.today
        return try fetchActiveHabits().filter { habit in
            habit.isScheduledForToday && habit.isCompleted(on: today)
        }
    }

    func updateHabit(
        _ habit: Habit,
        name: String? = nil,
        notes: String? = nil,
        icon: String? = nil,
        color: String? = nil,
        goalType: GoalType? = nil,
        goalCount: Int? = nil,
        goalPeriod: GoalPeriod? = nil,
        scheduledDays: [Int]? = nil,
        reminderTimes: [Date]? = nil
    ) throws {
        if let name { habit.name = name }
        if notes != nil { habit.notes = notes }
        if let icon { habit.icon = icon }
        if let color { habit.color = color }
        if let goalType { habit.wrappedGoalType = goalType }
        if let goalCount { habit.goalCount = goalCount }
        if let goalPeriod { habit.wrappedGoalPeriod = goalPeriod }
        if let scheduledDays { habit.scheduledDays = scheduledDays }
        if let reminderTimes { habit.reminderTimes = reminderTimes }
        habit.modifiedAt = Date()
        try modelContext.save()
    }

    func archiveHabit(_ habit: Habit) throws {
        habit.isArchived = true
        habit.archivedAt = Date()
        habit.modifiedAt = Date()
        try modelContext.save()
    }

    func restoreHabit(_ habit: Habit) throws {
        habit.isArchived = false
        habit.archivedAt = nil
        habit.modifiedAt = Date()
        try modelContext.save()
    }

    func deleteHabit(_ habit: Habit) throws {
        modelContext.delete(habit)
        try modelContext.save()
    }

    func reorderHabits(_ habits: [Habit]) throws {
        for (index, habit) in habits.enumerated() {
            habit.sortOrder = index
        }
        try modelContext.save()
    }

    // MARK: - Entry (打卡)

    func checkIn(habit: Habit, date: Date = Date(), status: EntryStatus = .done, count: Int = 1, note: String? = nil) throws {
        let targetDate = date.startOfDay

        if let existing = habit.entry(for: targetDate) {
            existing.entryStatus = status
            existing.count = count
            existing.note = note
            existing.modifiedAt = Date()
        } else {
            let entry = Entry(habit: habit, date: targetDate, status: status, count: count, note: note)
            modelContext.insert(entry)
            habit.entries?.append(entry)
        }

        habit.modifiedAt = Date()
        try modelContext.save()
    }

    func skipHabit(_ habit: Habit, date: Date = Date()) throws {
        try checkIn(habit: habit, date: date, status: .skipped)
    }

    func toggleHabit(_ habit: Habit, date: Date = Date()) throws {
        let targetDate = date.startOfDay
        if habit.isCompleted(on: targetDate) {
            try deleteEntry(for: habit, date: targetDate)
        } else {
            try checkIn(habit: habit, date: targetDate, status: .done)
        }
        try modelContext.save()
    }

    func deleteEntry(for habit: Habit, date: Date) throws {
        if let entry = habit.entry(for: date) {
            modelContext.delete(entry)
            habit.entries?.removeAll { $0.id == entry.id }
        }
    }

    func fetchEntries(for habit: Habit, from startDate: Date, to endDate: Date) throws -> [Entry] {
        let habitID = habit.id
        let start = startDate.startOfDay
        let end = endDate.startOfDay
        let descriptor = FetchDescriptor<Entry>(
            predicate: #Predicate { entry in
                entry.habit?.id == habitID &&
                entry.date >= start &&
                entry.date <= end
            },
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        return try modelContext.fetch(descriptor)
    }

    func fetchAllEntries(from startDate: Date, to endDate: Date) throws -> [Entry] {
        let start = startDate.startOfDay
        let end = endDate.startOfDay
        let descriptor = FetchDescriptor<Entry>(
            predicate: #Predicate { $0.date >= start && $0.date <= end },
            sortBy: [SortDescriptor(\.date)]
        )
        return try modelContext.fetch(descriptor)
    }

    func save() throws {
        try modelContext.save()
    }

    // MARK: - Private helpers

    func generateSampleData() throws {
        let meditation = try createHabit(
            name: "冥想",
            notes: "每天早晨冥想 10 分钟",
            icon: "brain.head.profile",
            color: "#7950F2",
            reminderTimes: [Calendar.current.date(bySettingHour: 7, minute: 0, second: 0, of: Date()) ?? Date()]
        )

        let running = try createHabit(
            name: "跑步",
            notes: "户外慢跑 30 分钟",
            icon: "figure.run",
            color: "#F783AC",
            goalCount: 3,
            goalPeriod: .weekly
        )

        let reading = try createHabit(
            name: "阅读",
            notes: "睡前阅读",
            icon: "book.fill",
            color: "#40C057"
        )

        let today = Date.today
        for daysAgo in 0..<7 {
            let date = today.addingDays(-daysAgo)
            if daysAgo != 2 { try checkIn(habit: meditation, date: date) }
            if daysAgo % 2 == 0 { try checkIn(habit: running, date: date) }
            if daysAgo != 4 { try checkIn(habit: reading, date: date) }
        }
    }
}
