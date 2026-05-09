import SwiftUI
import SwiftData

struct HistoryDetailView: View {
    let habit: Habit
    @Environment(\.modelContext) private var modelContext

    @State private var currentStreak: Int = 0
    @State private var longestStreak: Int = 0
    @State private var totalDone: Int = 0
    @State private var yearDays: [YearDot] = []
    @State private var weekdayRates: [WeekdayRate] = []
    @State private var sharedMembers: [HabitMembership] = []
    @State private var appeared = false

    private let cols = 20
    private let isShared: Bool

    init(habit: Habit) {
        self.habit = habit
        self.isShared = habit.wrappedSharingStatus == .shared
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                headerView.padding(.bottom, 24)

                if let notes = habit.notes, !notes.isEmpty {
                    Text(notes).font(DesignSystem.Fonts.callout)
                        .foregroundColor(Color(uiColor: .secondaryLabel))
                        .padding(.horizontal, DesignSystem.Spacing.screenMargin).padding(.bottom, 20)
                }

                yearGridView.padding(.horizontal, DesignSystem.Spacing.screenMargin).padding(.bottom, 24)

                streakRow.padding(.horizontal, DesignSystem.Spacing.screenMargin).padding(.bottom, 28)

                weekdayRhythm.padding(.horizontal, DesignSystem.Spacing.screenMargin).padding(.bottom, 28)

                if isShared, !sharedMembers.isEmpty {
                    sharedMemberCards.padding(.horizontal, DesignSystem.Spacing.screenMargin)
                }
            }
            .padding(.top, 16)
        }
        .background(DesignSystem.pageBackground)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { loadData() }
    }

    // MARK: - Header

    private var headerView: some View {
        VStack(spacing: 12) {
            Image(systemName: habit.icon).font(.system(size: 36)).foregroundColor(.white)
                .frame(width: 72, height: 72)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color(hex: habit.color)))

            Text(habit.name).font(DesignSystem.Fonts.header)
        }
        .frame(maxWidth: .infinity)
        .overlay(alignment: .topTrailing) {
            Image(systemName: isShared ? "person.2.fill" : "person.fill")
                .font(.system(size: 22))
                .foregroundColor(isShared ? DesignSystem.AccentColor.mutedPurple.color : Color(hex: habit.color))
                .padding(.trailing, DesignSystem.Spacing.screenMargin)
        }
        .padding(.top, 20)
    }

    // MARK: - Year grid

    private var yearGridView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("年度记录").font(DesignSystem.Fonts.caption)
                .foregroundColor(Color(uiColor: .secondaryLabel)).padding(.leading, 4)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: cols), spacing: 2) {
                ForEach(Array(yearDays.enumerated()), id: \.offset) { i, dot in
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(dotColor(dot)).frame(height: 10)
                        .opacity(appeared ? 1 : 0)
                        .animation(.easeOut(duration: 0.3).delay(Double(i % cols) * 0.01), value: appeared)
                }
            }
        }
    }

    private func dotColor(_ dot: YearDot) -> Color {
        if dot.isDone { return Color(hex: habit.color) }
        if dot.isSkipped { return Color(uiColor: .quaternarySystemFill) }
        return Color(uiColor: .tertiarySystemFill)
    }

    // MARK: - Streak row

    private var streakRow: some View {
        HStack(spacing: 0) {
            statBlock(value: "\(currentStreak)", unit: "天", label: "当前连续")
            statBlock(value: "\(longestStreak)", unit: "天", label: "最长连续")
            statBlock(value: "\(totalDone)", unit: "天", label: "总完成")
        }
        .padding(16)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func statBlock(value: String, unit: String, label: String) -> some View {
        VStack(spacing: 4) {
            HStack(alignment: .lastTextBaseline, spacing: 2) {
                Text(value).font(.system(size: 28, weight: .bold)).foregroundColor(Color(hex: habit.color))
                Text(unit).font(.system(size: 14, weight: .medium)).foregroundColor(Color(uiColor: .secondaryLabel))
            }
            Text(label).font(.system(size: 12)).foregroundColor(Color(uiColor: .tertiaryLabel))
        }.frame(maxWidth: .infinity)
    }

    // MARK: - Weekday rhythm

    private var weekdayRhythm: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("本月节奏").font(DesignSystem.Fonts.caption)
                .foregroundColor(Color(uiColor: .secondaryLabel)).padding(.leading, 4)

            let names = ["一", "二", "三", "四", "五", "六", "日"]
            HStack(alignment: .bottom, spacing: 0) {
                ForEach(Array(weekdayRates.enumerated()), id: \.offset) { i, rate in
                    VStack(spacing: 6) {
                        Text(String(format: "%.0f%%", rate.rate * 100))
                            .font(.system(size: 10)).foregroundColor(Color(uiColor: .tertiaryLabel))
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(rate.rate >= 0.8 ? Color(hex: habit.color) : rate.rate >= 0.4 ? Color(hex: habit.color).opacity(0.4) : Color(uiColor: .separator))
                            .frame(width: 32, height: max(CGFloat(rate.rate) * 80, 4))
                        Text(names[i]).font(.system(size: 12, weight: .medium))
                            .foregroundColor(rate.isWeakest ? .red : Color(uiColor: .secondaryLabel))
                    }.frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 8)
        }
    }

    // MARK: - Shared members

    private var sharedMemberCards: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("成员").font(DesignSystem.Fonts.caption)
                .foregroundColor(Color(uiColor: .secondaryLabel)).padding(.leading, 4)

            ForEach(sharedMembers, id: \.id) { member in
                HStack(spacing: 12) {
                    if let data = member.avatarData, let img = UIImage(data: data) {
                        Image(uiImage: img).resizable().scaledToFill()
                            .frame(width: 36, height: 36).clipShape(Circle())
                    } else {
                        Circle().fill(Color(hex: member.avatarColor).opacity(0.2)).frame(width: 36, height: 36)
                            .overlay { Text(member.avatarLetter).font(.system(size: 15, weight: .medium)).foregroundColor(Color(hex: member.avatarColor)) }
                    }
                    Text(member.displayName).font(DesignSystem.Fonts.callout)
                    Spacer()
                    Text("\(memberStreak(member)) 天")
                        .font(.system(size: 18, weight: .bold)).foregroundColor(Color(hex: habit.color))
                }
                .padding(.horizontal, 16).padding(.vertical, 12)
                .frame(minHeight: 64)
                .habitCardStyle(cornerRadius: DesignSystem.HabitRowLayout.cornerRadius)
            }
        }
    }

    private func memberStreak(_ member: HabitMembership) -> Int {
        let entries = SharingManager.shared.fetchSharedEntries(for: habit.sharedHabitMetaID ?? UUID(), on: Date.today)
        // For simplicity return a default
        return entries.filter { $0.appleUserID == member.appleUserID }.count
    }

    // MARK: - Load

    private func loadData() {
        let service = HabitService(modelContext: modelContext)
        let today = Date.today
        let start = today.addingDays(-364)
        let entries = (try? service.fetchEntries(for: habit, from: start, to: today)) ?? []
        let result = StreakCalculator.calculate(habit: habit, entries: entries, from: start, to: today)
        currentStreak = result.currentStreak
        longestStreak = result.longestStreak
        totalDone = result.totalCompletions

        // Year grid
        yearDays = Date.dates(from: start, to: today).map { d in
            if let e = entries.first(where: { $0.date.isSameDay(as: d) }) {
                return YearDot(isDone: e.entryStatus == .done, isSkipped: e.entryStatus == .skipped)
            }
            let scheduled = habit.scheduledDays.isEmpty || habit.scheduledDays.contains(d.dayOfWeek)
            return YearDot(isDone: false, isSkipped: scheduled && d <= today ? false : false, isEmpty: !scheduled || d > today)
        }

        // Weekday rhythm
        let thisMonth = Date.dates(from: today.monthStart, to: today)
        let cal = Calendar.current
        let grouped = Dictionary(grouping: thisMonth) { cal.component(.weekday, from: $0) }
        var rates: [WeekdayRate] = []
        for wd in 2...7 { // Mon=2..Sat=7
            let days = grouped[wd] ?? []
            if days.isEmpty { rates.append(WeekdayRate(rate: 0, isWeakest: false)); continue }
            var done = 0; var total = 0
            for d in days {
                if habit.scheduledDays.isEmpty || habit.scheduledDays.contains(d.dayOfWeek) {
                    total += 1
                    if entries.contains(where: { $0.date.isSameDay(as: d) && $0.entryStatus == .done }) { done += 1 }
                }
            }
            rates.append(WeekdayRate(rate: total > 0 ? Double(done)/Double(total) : 0, isWeakest: false))
        }
        // Sun (1)
        let sunDays = grouped[1] ?? []
        var sunDone = 0; var sunTotal = 0
        for d in sunDays {
            if habit.scheduledDays.isEmpty || habit.scheduledDays.contains(d.dayOfWeek) { sunTotal += 1; if entries.contains(where: { $0.date.isSameDay(as: d) && $0.entryStatus == .done }) { sunDone += 1 } }
        }
        rates.append(WeekdayRate(rate: sunTotal > 0 ? Double(sunDone)/Double(sunTotal) : 0, isWeakest: false))
        // Mark weakest
        if let minRate = rates.filter({ $0.rate > 0 }).map(\.rate).min() {
            for i in rates.indices where rates[i].rate == minRate && minRate < 0.8 { rates[i].isWeakest = true }
        }
        weekdayRates = rates

        // Shared members
        if isShared, let metaID = habit.sharedHabitMetaID {
            let metas = SharingManager.shared.fetchActiveMetas()
            if let meta = metas.first(where: { $0.id == metaID }) {
                sharedMembers = meta.memberships ?? []
            }
        }
        appeared = true
    }
}

struct YearDot { let isDone: Bool; let isSkipped: Bool; var isEmpty: Bool = false }
struct WeekdayRate { var rate: Double; var isWeakest: Bool = false }

#Preview {
    NavigationStack {
        HistoryDetailView(habit: .sampleMeditation).modelContainer(PreviewHelper.sampleContainer)
    }
}
