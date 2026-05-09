import SwiftUI
import SwiftData
import Observation

@MainActor
@Observable
final class HabitsViewModel {
    var searchText = ""
    var archivedExpanded = false
    var showingNewHabit = false
    var editingHabit: Habit?
    var showingDeleteAlert = false
    var habitToDelete: Habit?

    private let service: HabitService

    init(modelContext: ModelContext) {
        self.service = HabitService(modelContext: modelContext)
    }

    // MARK: - Data

    func fetchActiveHabits() -> [Habit] {
        (try? service.fetchActiveHabits()) ?? []
    }

    func fetchArchivedHabits() -> [Habit] {
        (try? service.fetchArchivedHabits()) ?? []
    }

    var filteredHabits: [Habit] {
        let habits = fetchActiveHabits().filter { $0.wrappedSharingStatus != .shared }
        if searchText.isEmpty { return habits.sorted { $0.sortOrder < $1.sortOrder } }
        return habits.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
            .sorted { $0.sortOrder < $1.sortOrder }
    }

    var archivedHabits: [Habit] {
        fetchArchivedHabits()
    }

    // MARK: - Selection

    var selectedHabits: Set<UUID> = []

    func toggleSelection(_ habit: Habit) {
        if selectedHabits.contains(habit.id) {
            selectedHabits.remove(habit.id)
        } else {
            selectedHabits.insert(habit.id)
        }
    }

    func clearSelection() {
        selectedHabits.removeAll()
    }

    var hasSelection: Bool { !selectedHabits.isEmpty }

    func batchArchive() {
        for id in selectedHabits {
            if let habit = filteredHabits.first(where: { $0.id == id }) {
                try? service.archiveHabit(habit)
            }
        }
        clearSelection()
    }

    func batchDelete() {
        for id in selectedHabits {
            if let habit = filteredHabits.first(where: { $0.id == id }) {
                try? service.deleteHabit(habit)
            }
        }
        clearSelection()
    }

    // MARK: - Actions

    func archiveHabit(_ habit: Habit) {
        do { try service.archiveHabit(habit) }
        catch { print("[HabitsViewModel] archive failed: \(error)") }
    }

    func restoreHabit(_ habit: Habit) {
        do { try service.restoreHabit(habit) }
        catch { print("[HabitsViewModel] restore failed: \(error)") }
    }

    func requestDeleteHabit(_ habit: Habit) {
        habitToDelete = habit
        showingDeleteAlert = true
    }

    func confirmDeleteHabit() {
        guard let habit = habitToDelete else { return }
        do { try service.deleteHabit(habit) }
        catch { print("[HabitsViewModel] delete failed: \(error)") }
        habitToDelete = nil
    }

    func cancelDelete() {
        habitToDelete = nil
        showingDeleteAlert = false
    }

    func moveHabits(from source: IndexSet, to destination: Int) {
        var habits = filteredHabits
        habits.move(fromOffsets: source, toOffset: destination)
        do { try service.reorderHabits(habits) }
        catch { print("[HabitsViewModel] reorder failed: \(error)") }
    }
}
