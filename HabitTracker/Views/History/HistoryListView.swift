import SwiftUI
import SwiftData

struct HistoryListView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var habits: [Habit] = []

    private let dotGap: CGFloat = 6
    private let totalCols = 15
    private let weekRows = 7

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                pastWeeksStrip
                    .padding(.bottom, 24)

                VStack(spacing: DesignSystem.HabitRowLayout.cardGap) {
                    ForEach(habits) { habit in
                        NavigationLink {
                            HistoryDetailView(habit: habit)
                        } label: {
                            historyCard(habit)
                        }
                        .buttonStyle(SpringBounceButtonStyle())
                    }
                }
                .padding(.horizontal, DesignSystem.Spacing.screenMargin)

                Spacer().frame(height: 40)
            }
            .padding(.top, 8)
        }
        .background(DesignSystem.pageBackground)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { loadData() }
    }

    // MARK: - 3-month strip

    // 15 weeks × 7 rows, today at bottom-right
    private var pastWeeksStrip: some View {
        let screenW = UIScreen.main.bounds.width - 40
        let cellW = (screenW - CGFloat(totalCols - 1) * dotGap) / CGFloat(totalCols)

        return HStack(spacing: dotGap) {
            ForEach(0..<totalCols, id: \.self) { col in
                VStack(spacing: dotGap) {
                    ForEach(0..<weekRows, id: \.self) { row in
                        let dayOffset = (totalCols - 1 - col) * weekRows + (weekRows - 1 - row)
                        let date = Date.today.addingDays(-dayOffset)
                        if date >= Date.today.addingDays(-totalCols * weekRows) {
                            dotCell(date: date)
                        } else {
                            Color.clear.frame(width: cellW, height: cellW)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, DesignSystem.Spacing.screenMargin)
    }

    private func dotCell(date: Date) -> some View {
        let screenW = UIScreen.main.bounds.width - 40
        let cellW = (screenW - CGFloat(totalCols - 1) * dotGap) / CGFloat(totalCols)
        let allScheduled = habits.filter { h in h.scheduledDays.isEmpty || h.scheduledDays.contains(date.dayOfWeek) }
        if allScheduled.isEmpty { return AnyView(Color.clear.frame(width: cellW, height: cellW)) }
        let doneCount = allScheduled.filter { $0.isCompleted(on: date) }.count
        let ratio = Double(doneCount) / Double(allScheduled.count)
        let fill: Color = ratio >= 1.0 ? Color(hex: habits.first?.color ?? "#5C7CFA")
            : ratio > 0 ? Color(hex: habits.first?.color ?? "#5C7CFA").opacity(0.35)
            : Color(uiColor: .separator)
        return AnyView(
            RoundedRectangle(cornerRadius: max(cellW / 5, 1), style: .continuous)
                .fill(fill).frame(width: cellW, height: cellW)
        )
    }

    // MARK: - Habit card

    private func historyCard(_ habit: Habit) -> some View {
        let total = totalCompletions(habit)
        let week = thisWeekStatus(habit)
        let isShared = habit.wrappedSharingStatus == .shared
        let sharedEntries = isShared ? todaySharedEntries(for: habit) : []

        return VStack(spacing: 0) {
            HStack(spacing: 14) {
                Image(systemName: habit.icon)
                    .font(.system(size: DesignSystem.HabitRowLayout.iconFontSize)).foregroundColor(.white)
                    .frame(width: DesignSystem.HabitRowLayout.iconBgSize, height: DesignSystem.HabitRowLayout.iconBgSize)
                    .background(RoundedRectangle(cornerRadius: DesignSystem.HabitRowLayout.iconBgRadius, style: .continuous).fill(Color(hex: habit.color)))

                Text(habit.name).font(DesignSystem.Fonts.bodyLarge).foregroundColor(Color(uiColor: .label))

                Spacer()

                if isShared {
                    // Larger avatars
                    HStack(spacing: -8) {
                        ForEach(sharedEntries.prefix(5)) { entry in
                            if let data = entry.avatarData, let img = UIImage(data: data) {
                                Image(uiImage: img).resizable().scaledToFill()
                                    .frame(width: 38, height: 38).clipShape(Circle())
                                    .overlay(Circle().strokeBorder(Color(uiColor: .systemBackground), lineWidth: 2))
                            } else {
                                Circle().fill(avatarColor(entry).opacity(0.2)).frame(width: 30, height: 30)
                                    .overlay { Text(entry.avatarLetter).font(.system(size: 12, weight: .medium)).foregroundColor(avatarColor(entry)) }
                                    .overlay(Circle().strokeBorder(Color(uiColor: .systemBackground), lineWidth: 2))
                            }
                        }
                    }
                    if sharedEntries.count > 5 {
                        Text("+\(sharedEntries.count - 5)").font(.system(size: 11)).foregroundColor(.secondary)
                    }
                } else {
                    // Weekly heatmap aligned
                    HStack(spacing: 3) {
                        ForEach(0..<7, id: \.self) { i in
                            RoundedRectangle(cornerRadius: 2, style: .continuous)
                                .fill(week[i] ? Color(hex: habit.color) : Color(uiColor: .separator))
                                .frame(width: 10, height: 10)
                        }
                    }

                    // Total count
                    Text("\(total)")
                        .font(.system(size: 32, weight: .bold, design: .monospaced))
                        .foregroundColor(Color(hex: habit.color))
                        .frame(minWidth: 56, alignment: .trailing)
                }
            }
            .padding(.horizontal, DesignSystem.HabitRowLayout.horizontalPadding)
            .padding(.vertical, DesignSystem.HabitRowLayout.verticalPadding)
        }
        .frame(minHeight: DesignSystem.HabitRowLayout.height)
        .habitCardStyle(cornerRadius: DesignSystem.HabitRowLayout.cornerRadius)
    }

    private func avatarColor(_ entry: SharedEntry) -> Color {
        let colors: [Color] = [.blue, .orange, .green, .purple, .pink, .teal, .indigo]
        return colors[abs(entry.appleUserID.hashValue) % colors.count]
    }

    // MARK: - Data

    private func loadData() {
        let service = HabitService(modelContext: modelContext)
        habits = (try? service.fetchActiveHabits()) ?? []
        let metas = SharingManager.shared.fetchActiveMetas()
        for meta in metas {
            if habits.contains(where: { $0.sharedHabitMetaID == meta.id }) { continue }
            let h = Habit(name: meta.title); h.icon = meta.icon; h.color = meta.color
            h.goalType = meta.goalType; h.goalCount = meta.goalCount; h.goalPeriod = meta.goalPeriod
            h.sharingStatus = SharingStatus.shared.rawValue; h.sharedHabitMetaID = meta.id
            habits.append(h)
        }
    }

    private func totalCompletions(_ habit: Habit) -> Int {
        let entries = (try? HabitService(modelContext: modelContext).fetchEntries(for: habit, from: Date.today.addingDays(-3650), to: Date.today)) ?? []
        return entries.filter { $0.entryStatus == .done }.count
    }

    private func thisWeekStatus(_ habit: Habit) -> [Bool] {
        let weekStart = Date.today.startOfWeek(weekStartsOn: 2)
        let entries = (try? HabitService(modelContext: modelContext).fetchEntries(for: habit, from: weekStart, to: Date.today)) ?? []
        return (0..<7).map { offset in
            let d = weekStart.addingDays(offset)
            return d <= Date.today && entries.contains { $0.date.isSameDay(as: d) && $0.entryStatus == .done }
        }
    }

    private func todaySharedEntries(for habit: Habit) -> [SharedEntry] {
        guard let metaID = habit.sharedHabitMetaID else { return [] }
        return SharingManager.shared.fetchSharedEntries(for: metaID, on: Date.today)
    }
}

#Preview {
    NavigationStack { HistoryListView().modelContainer(PreviewHelper.sampleContainer) }
}
