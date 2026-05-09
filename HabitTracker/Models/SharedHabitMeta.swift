import Foundation
import SwiftData

/// Public DB: Shared habit metadata visible to all members.
@Model
final class SharedHabitMeta {
    var id: UUID = UUID()
    var ownerAppleUserID: String = ""
    var title: String = ""
    var icon: String = "star.fill"
    var color: String = "#5C7CFA"
    var goalType: GoalType.RawValue = GoalType.atLeast.rawValue
    var goalCount: Int = 1
    var goalPeriod: GoalPeriod.RawValue = GoalPeriod.daily.rawValue
    var inviteCode: String = ""
    var isActive: Bool = true
    var createdAt: Date = Date()

    @Relationship(deleteRule: .cascade)
    var memberships: [HabitMembership]? = []

    @Relationship(deleteRule: .cascade)
    var sharedEntries: [SharedEntry]? = []

    init(
        id: UUID = UUID(),
        ownerAppleUserID: String,
        title: String,
        icon: String = "star.fill",
        color: String = "#5C7CFA",
        goalType: GoalType = .atLeast,
        goalCount: Int = 1,
        goalPeriod: GoalPeriod = .daily,
        inviteCode: String
    ) {
        self.id = id
        self.ownerAppleUserID = ownerAppleUserID
        self.title = title
        self.icon = icon
        self.color = color
        self.goalType = goalType.rawValue
        self.goalCount = goalCount
        self.goalPeriod = goalPeriod.rawValue
        self.inviteCode = inviteCode
        self.createdAt = Date()
    }

    static func generateInviteCode() -> String {
        let chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
        return String((0..<6).map { _ in chars.randomElement()! })
    }

    var wrappedGoalType: GoalType {
        get { GoalType(rawValue: goalType) ?? .atLeast }
        set { goalType = newValue.rawValue }
    }

    var wrappedGoalPeriod: GoalPeriod {
        get { GoalPeriod(rawValue: goalPeriod) ?? .daily }
        set { goalPeriod = newValue.rawValue }
    }
}
