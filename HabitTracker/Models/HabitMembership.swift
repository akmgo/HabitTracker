import Foundation
import SwiftData

/// Public DB: membership linking a user to a shared habit.
@Model
final class HabitMembership {
    var id: UUID = UUID()
    var appleUserID: String = ""
    var displayName: String = ""
    var avatarLetter: String = ""
    var avatarColor: String = "#5C7CFA"
    var avatarData: Data? = nil
    var role: MemberRole.RawValue = MemberRole.member.rawValue
    var joinedAt: Date = Date()

    @Relationship(inverse: \SharedHabitMeta.memberships)
    var sharedHabitMeta: SharedHabitMeta? = nil

    init(
        id: UUID = UUID(),
        appleUserID: String,
        displayName: String,
        avatarLetter: String,
        avatarColor: String = "#5C7CFA",
        avatarData: Data? = nil,
        role: MemberRole = .member
    ) {
        self.id = id
        self.appleUserID = appleUserID
        self.displayName = displayName
        self.avatarLetter = avatarLetter
        self.avatarColor = avatarColor
        self.avatarData = avatarData
        self.role = role.rawValue
        self.joinedAt = Date()
    }

    var wrappedRole: MemberRole {
        get { MemberRole(rawValue: role) ?? .member }
        set { role = newValue.rawValue }
    }
}

enum MemberRole: String, Codable, CaseIterable {
    case owner
    case member
}
