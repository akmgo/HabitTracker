import Foundation
import SwiftData

@Model
final class Entry {
    var id: UUID = UUID()
    var date: Date = Date.today
    var status: EntryStatus.RawValue = EntryStatus.done.rawValue
    var count: Int = 1
    var note: String? = nil
    var sharedEntryID: UUID? = nil
    var createdAt: Date = Date()
    var modifiedAt: Date = Date()

    @Relationship
    var habit: Habit? = nil

    init(
        id: UUID = UUID(),
        habit: Habit? = nil,
        date: Date,
        status: EntryStatus = .done,
        count: Int = 1,
        note: String? = nil,
        createdAt: Date = Date(),
        modifiedAt: Date = Date()
    ) {
        self.id = id
        self.habit = habit
        self.date = date.startOfDay
        self.status = status.rawValue
        self.count = count
        self.note = note
        self.createdAt = createdAt
        self.modifiedAt = modifiedAt
    }

    var entryStatus: EntryStatus {
        get { EntryStatus(rawValue: status) ?? .done }
        set { status = newValue.rawValue }
    }
}
