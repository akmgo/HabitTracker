import Foundation

struct StreakResult {
    let currentStreak: Int
    let longestStreak: Int
    let totalCompletions: Int
    let totalScheduled: Int
    let completionRate: Double

    var completionRatePercent: String {
        String(format: "%.0f%%", completionRate * 100)
    }
}

struct HeatmapData {
    struct Day {
        let date: Date
        let status: EntryStatus?
        let count: Int
    }

    let days: [Day]
    let startDate: Date
    let endDate: Date
}

enum StreakCalculator {
    static func calculate(
        habit: Habit,
        entries: [Entry],
        from startDate: Date,
        to endDate: Date
    ) -> StreakResult {
        let entryByDate = Dictionary(grouping: entries) { $0.date.startOfDay }
            .compactMapValues { $0.first }

        var currentStreak = 0
        var longestStreak = 0
        var totalCompletions = 0
        var totalScheduled = 0

        let dates = Date.dates(from: startDate, to: endDate)
        let today = Date.today

        // Calculate streaks going backwards from today
        var streak = 0
        var checkDate = today
        while checkDate >= startDate {
            if habit.scheduledDays.isEmpty || habit.scheduledDays.contains(checkDate.dayOfWeek) {
                if let entry = entryByDate[checkDate.startOfDay], entry.entryStatus == .done {
                    streak += 1
                    longestStreak = max(longestStreak, streak)
                } else if checkDate < today {
                    break
                }
            }
            checkDate = checkDate.addingDays(-1)
        }
        currentStreak = streak

        // Count completions
        for date in dates {
            guard habit.scheduledDays.isEmpty || habit.scheduledDays.contains(date.dayOfWeek) else {
                continue
            }
            totalScheduled += 1
            if let entry = entryByDate[date.startOfDay], entry.entryStatus == .done {
                totalCompletions += 1
            }
        }

        let completionRate = totalScheduled > 0
            ? Double(totalCompletions) / Double(totalScheduled)
            : 0

        return StreakResult(
            currentStreak: currentStreak,
            longestStreak: longestStreak,
            totalCompletions: totalCompletions,
            totalScheduled: totalScheduled,
            completionRate: completionRate
        )
    }

    static func generateHeatmap(
        entries: [Entry],
        from startDate: Date,
        to endDate: Date
    ) -> HeatmapData {
        let entryByDate = Dictionary(grouping: entries) { $0.date.startOfDay }
            .compactMapValues { $0.first }

        let dates = Date.dates(from: startDate, to: endDate)
        let days = dates.map { date -> HeatmapData.Day in
            if let entry = entryByDate[date] {
                return HeatmapData.Day(
                    date: date,
                    status: entry.entryStatus,
                    count: entry.count
                )
            }
            return HeatmapData.Day(date: date, status: nil, count: 0)
        }

        return HeatmapData(days: days, startDate: startDate, endDate: endDate)
    }
}
