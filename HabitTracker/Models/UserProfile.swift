import Foundation
import SwiftData

@Model
final class UserProfile {
    var id: UUID = UUID()
    var appleUserID: String = ""
    var displayName: String = ""
    var avatarLetter: String = ""
    var avatarColor: String = "#5C7CFA"
    var email: String? = nil
    var createdAt: Date = Date()
    var lastSeenAt: Date = Date()

    @Relationship(deleteRule: .cascade)
    var habits: [Habit]? = []

    init(
        id: UUID = UUID(),
        appleUserID: String,
        displayName: String,
        avatarLetter: String,
        avatarColor: String = "#5C7CFA",
        email: String? = nil
    ) {
        self.id = id
        self.appleUserID = appleUserID
        self.displayName = displayName
        self.avatarLetter = avatarLetter
        self.avatarColor = avatarColor
        self.email = email
        self.createdAt = Date()
        self.lastSeenAt = Date()
    }
}
