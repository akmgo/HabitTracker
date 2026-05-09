import Foundation
import SwiftData

/// Public DB: shared check-in record visible to all members.
@Model
final class SharedEntry {
    var id: UUID = UUID()
    var appleUserID: String = ""
    var displayName: String = ""
    var avatarLetter: String = ""
    var avatarColor: String = "#5C7CFA"
    var avatarData: Data? = nil
    var date: Date = Date.today
    var status: EntryStatus.RawValue = EntryStatus.done.rawValue
    var count: Int = 1
    var note: String? = nil
    var completedAt: Date = Date()

    @Relationship(inverse: \SharedHabitMeta.sharedEntries)
    var sharedHabitMeta: SharedHabitMeta? = nil

    init(
        id: UUID = UUID(),
        appleUserID: String,
        displayName: String,
        avatarLetter: String,
        avatarColor: String = "#5C7CFA",
        avatarData: Data? = nil,
        date: Date,
        status: EntryStatus = .done,
        count: Int = 1,
        note: String? = nil,
        completedAt: Date = Date()
    ) {
        self.id = id
        self.appleUserID = appleUserID
        self.displayName = displayName
        self.avatarLetter = avatarLetter
        self.avatarColor = avatarColor
        self.avatarData = avatarData
        self.date = date.startOfDay
        self.status = status.rawValue
        self.count = count
        self.note = note
        self.completedAt = completedAt
    }

    var entryStatus: EntryStatus {
        get { EntryStatus(rawValue: status) ?? .done }
        set { status = newValue.rawValue }
    }
}
