import SwiftUI
import SwiftData

struct HabitsView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: HabitsViewModel?
    @State private var sharingHabit: Habit?
    @State private var showLoginRequired = false
    @State private var sharedRefreshID = UUID()

    var body: some View {
        NavigationStack {
            if let vm = viewModel {
                contentView(vm)
                    .navigationBarTitleDisplayMode(.inline)
                    .searchable(
                        text: Binding(get: { vm.searchText }, set: { vm.searchText = $0 }),
                        placement: .navigationBarDrawer, prompt: "搜索习惯"
                    )
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button { vm.showingNewHabit = true } label: {
                                Image(systemName: "plus").fontWeight(.semibold)
                                    .foregroundColor(DesignSystem.AccentColor.mutedBlue.color)
                            }
                        }
                    }
                    .safeAreaInset(edge: .bottom) {
                        if vm.hasSelection { bottomToolbar(vm) }
                    }
                    .sheet(isPresented: Binding(get: { vm.showingNewHabit }, set: { vm.showingNewHabit = $0 })) {
                        HabitEditSheet()
                    }
                    .sheet(item: Binding(get: { vm.editingHabit }, set: { vm.editingHabit = $0 })) { habit in
                        HabitEditSheet(habit: habit)
                    }
                    .sheet(item: $sharingHabit) { habit in
                        HabitShareSheet(habit: habit)
                    }
                    .alert("需要登录", isPresented: $showLoginRequired) {
                        Button("好") {}
                    } message: {
                        Text("共享习惯需要登录 Apple 账户。请点击今日页面右上角头像进行登录。")
                    }
                    .alert("删除习惯", isPresented: Binding(get: { vm.showingDeleteAlert }, set: { vm.showingDeleteAlert = $0 })) {
                        Button("取消", role: .cancel) { vm.cancelDelete() }
                        Button("删除", role: .destructive) { vm.confirmDeleteHabit() }
                    } message: {
                        Text("「\(vm.habitToDelete?.name ?? "")」将被永久删除。")
                    }
            } else {
                ProgressView()
                    .onAppear { viewModel = HabitsViewModel(modelContext: modelContext) }
            }
        }
    }

    // MARK: - Content

    @ViewBuilder
    private func contentView(_ vm: HabitsViewModel) -> some View {
        let habits = vm.filteredHabits
        let archived = vm.archivedHabits

        ScrollView {
            VStack(spacing: DesignSystem.HabitRowLayout.cardGap) {
                // Shared habits section
                sharedHabitsSection()

                // "我的习惯" divider

                // "我的习惯" divider
                HStack(spacing: 6) {
                    Rectangle().fill(Color(uiColor: .separator).opacity(0.4)).frame(height: 1)
                    Label("我的习惯", systemImage: "person.fill")
                        .font(.system(size: 13, weight: .medium)).foregroundColor(DesignSystem.AccentColor.mutedBlue.color)
                    Rectangle().fill(Color(uiColor: .separator).opacity(0.4)).frame(height: 1)
                }
                .padding(.vertical, 8)

                if habits.isEmpty && archived.isEmpty {
                    EmptyStateView(icon: "sparkles", title: "还没有习惯",
                        subtitle: "点击右上角 + 创建你的第一个习惯")
                        .padding(.top, 100)
                } else {
                    ForEach(habits) { habit in
                        HabitRow(
                            habit: habit,
                            checkboxState: .unchecked,
                            mode: .habits,
                            isSelected: vm.selectedHabits.contains(habit.id),
                            onToggle: {},
                            onEdit: { vm.editingHabit = habit },
                            onSelect: { vm.toggleSelection(habit) },
                            onShare: {
                                if UserIdentity.shared.isSignedIn {
                                    sharingHabit = habit
                                } else {
                                    showLoginRequired = true
                                }
                            }
                        )
                        .staggeredEntrance(delay: 0.03 * Double(habits.firstIndex(where: { $0.id == habit.id }) ?? 0))
                    }
                }

                if !archived.isEmpty {
                    archivedHeader(count: archived.count).padding(.top, 8)
                    if vm.archivedExpanded {
                        ForEach(archived) { habit in
                            HabitRow(
                                habit: habit,
                                checkboxState: .unchecked,
                                mode: .habits,
                                isSelected: false,
                                onToggle: {},
                                onEdit: {},
                                onSelect: {},
                                isArchived: true
                            )
                        }
                    }
                }

                Spacer().frame(height: 100)
            }
            .padding(.horizontal, DesignSystem.Spacing.screenMargin)
            .padding(.top, 8)
            .onAppear { sharedRefreshID = UUID() }
        }
        .background(DesignSystem.pageBackground)
    }

    // MARK: - Shared habits section

    @ViewBuilder
    private func sharedHabitsSection() -> some View {
        // Force re-render by binding to refresh token
        let metas = SharingManager.shared.fetchActiveMetas()
        let _ = SharingManager.shared.refreshToken

        Group {
            if !metas.isEmpty {
                HStack(spacing: 6) {
                    Rectangle().fill(Color(uiColor: .separator).opacity(0.4)).frame(height: 1)
                    Label("共享习惯", systemImage: "person.2.fill")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(DesignSystem.AccentColor.mutedPurple.color)
                    Rectangle().fill(Color(uiColor: .separator).opacity(0.4)).frame(height: 1)
                }
                .padding(.vertical, 4)

                ForEach(metas) { meta in
                    let entries = SharingManager.shared.fetchSharedEntries(for: meta.id, on: Date.today)
                    SharedHabitRow(meta: meta, todayEntries: entries, compact: false, onStopSharing: {
                        SharingManager.shared.stopSharing(metaID: meta.id)
                        sharedRefreshID = UUID()
                    })
                }
                .id(sharedRefreshID)
            }
        }
    }

    // MARK: - Bottom toolbar

    @ViewBuilder
    private func bottomToolbar(_ vm: HabitsViewModel) -> some View {
        let count = vm.selectedHabits.count
        let single = count == 1

        HStack(spacing: 0) {
            Button("编辑") {
                if single, let id = vm.selectedHabits.first,
                   let habit = vm.filteredHabits.first(where: { $0.id == id }) {
                    vm.editingHabit = habit
                }
            }
            .disabled(!single)
            .opacity(single ? 1 : 0.3)
            .frame(maxWidth: .infinity)

            Divider().frame(height: 20)

            Button("归档") { vm.batchArchive() }
                .frame(maxWidth: .infinity)

            Divider().frame(height: 20)

            Button("删除") {
                for id in vm.selectedHabits {
                    if let habit = vm.filteredHabits.first(where: { $0.id == id }) {
                        vm.requestDeleteHabit(habit)
                    }
                }
                vm.clearSelection()
            }
            .foregroundColor(.red)
            .frame(maxWidth: .infinity)
        }
        .font(.system(size: 15, weight: .medium))
        .foregroundColor(Color(uiColor: .label))
        .padding(.horizontal, 20).padding(.vertical, 8)
        .background(
            Capsule(style: .continuous)
                .fill(.regularMaterial)
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(Color.white.opacity(0.2), lineWidth: 0.5)
                )
        )
        .shadow(color: .black.opacity(0.1), radius: 8, y: 2)
        .padding(.horizontal, 48).padding(.bottom, 24)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    // MARK: - Archived header

    private func archivedHeader(count: Int) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.25)) { viewModel?.archivedExpanded.toggle() }
        } label: {
            HStack(spacing: 6) {
                Rectangle().fill(Color(uiColor: .separator).opacity(0.5)).frame(height: 1)
                Label("归档 · \(count)", systemImage: "archivebox.fill")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Color(uiColor: .secondaryLabel).opacity(0.6))
                Rectangle().fill(Color(uiColor: .separator).opacity(0.5)).frame(height: 1)
            }
        }
        .buttonStyle(.plain).padding(.horizontal, 4)
    }
}

#Preview {
    HabitsView()
        .modelContainer(PreviewHelper.sampleContainer)
}
