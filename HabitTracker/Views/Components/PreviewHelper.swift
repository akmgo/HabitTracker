import SwiftUI
import SwiftData

/// Shared helper to create an in-memory ModelContainer with sample data for SwiftUI Previews.
enum PreviewHelper {
    @MainActor
    static var sampleContainer: ModelContainer = {
        let schema = Schema([UserProfile.self, Habit.self, Entry.self, SharedHabitMeta.self, HabitMembership.self, SharedEntry.self])
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try! ModelContainer(for: schema, configurations: config)
        let service = HabitService(modelContainer: container)
        try? service.generateSampleData()
        return container
    }()
}
