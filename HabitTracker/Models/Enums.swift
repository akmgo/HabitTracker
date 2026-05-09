import Foundation

enum GoalType: String, Codable, CaseIterable {
    case atLeast
    case atMost
    case exactly

    var displayName: String {
        switch self {
        case .atLeast: "至少"
        case .atMost: "最多"
        case .exactly: "恰好"
        }
    }
}

enum GoalPeriod: String, Codable, CaseIterable {
    case daily
    case weekly
    case monthly

    var displayName: String {
        switch self {
        case .daily: "每天"
        case .weekly: "每周"
        case .monthly: "每月"
        }
    }

    var calendarComponent: Calendar.Component {
        switch self {
        case .daily: .day
        case .weekly: .weekOfYear
        case .monthly: .month
        }
    }
}

enum EntryStatus: String, Codable, CaseIterable {
    case done
    case skipped
}

enum SharingStatus: String, Codable, CaseIterable {
    case `private`
    case shared
}
