import SwiftUI
import SwiftData

struct HabitEditSheet: View {
    var habit: Habit?

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var name: String = ""
    @State private var notes: String = ""
    @State private var icon: String = "star.fill"
    @State private var color: String = "#4DABF7"
    @State private var goalType: GoalType = .atLeast
    @State private var goalCount: Int = 1
    @State private var goalPeriod: GoalPeriod = .daily
    @State private var scheduledDays: [Int] = [1, 2, 3, 4, 5, 6, 7]
    @State private var showingIconPicker = false
    @State private var reminderEnabled = false
    @State private var reminderTime = Calendar.current.date(bySettingHour: 8, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var inviteCode = ""
    @State private var isJoining = false
    @State private var joinError: String?
    @State private var joinedSharedMeta: SharedHabitMeta?

    private let weekdays = ["一", "二", "三", "四", "五", "六", "日"]
    private let weekdayValues: [Int] = [2, 3, 4, 5, 6, 7, 1] // Mon=2..Sun=1

    var body: some View {
        NavigationStack {
            Form {
                // MARK: - Basic info
                Section {
                    HStack(spacing: 12) {
                        Button {
                            showingIconPicker = true
                        } label: {
                            Image(systemName: icon)
                                .font(.system(size: 24))
                                .foregroundColor(.white)
                                .frame(width: 48, height: 48)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(Color(hex: color))
                                )
                        }
                        .buttonStyle(.plain)

                        TextField("习惯名称", text: $name)
                            .font(DesignSystem.Fonts.header)
                    }
                    .padding(.vertical, 4)

                    TextField("备注（可选）", text: $notes, axis: .vertical)
                        .font(DesignSystem.Fonts.callout)
                        .lineLimit(2...4)
                }

                // MARK: - Color
                Section("颜色") {
                    ColorCirclePicker(selectedColor: $color)
                        .padding(.vertical, 4)
                }

                // MARK: - Goal
                Section("目标") {
                    Picker("类型", selection: $goalType) {
                        ForEach(GoalType.allCases, id: \.self) { type in
                            Text(type.displayName).tag(type)
                        }
                    }

                    Stepper("\(goalCount) 次", value: $goalCount, in: 1...99)

                    Picker("周期", selection: $goalPeriod) {
                        ForEach(GoalPeriod.allCases, id: \.self) { period in
                            Text(period.displayName).tag(period)
                        }
                    }
                }

                // MARK: - Schedule
                Section("排期") {
                    HStack(spacing: 0) {
                        ForEach(0..<7, id: \.self) { index in
                            let weekday = weekdayValues[index]
                            Button {
                                if scheduledDays.contains(weekday) {
                                    scheduledDays.removeAll { $0 == weekday }
                                } else {
                                    scheduledDays.append(weekday)
                                }
                            } label: {
                                Text(weekdays[index])
                                    .font(.system(size: 17, weight: .medium))
                                    .foregroundColor(scheduledDays.contains(weekday) ? .white : Color(uiColor: .label))
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 40)
                                    .background(
                                        Circle()
                                            .fill(scheduledDays.contains(weekday) ? Color.blue : Color.clear)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)

                    if scheduledDays.isEmpty {
                        Text("未选择则默认每天")
                            .font(.caption)
                            .foregroundColor(Color(uiColor: .tertiaryLabel))
                    }
                }

                // MARK: - Join shared habit
                if habit == nil {
                    Section {
                        HStack {
                            Image(systemName: "person.2.fill")
                                .foregroundColor(DesignSystem.AccentColor.mutedPurple.color)
                            TextField("输入邀请码加入共享习惯", text: $inviteCode)
                                .font(.system(size: 16, weight: .medium, design: .monospaced))
                                .autocapitalization(.allCharacters)
                                .disableAutocorrection(true)
                                .onChange(of: inviteCode) { _, newValue in
                                    // Auto-filter to valid chars
                                    inviteCode = String(newValue.uppercased().filter { "ABCDEFGHJKLMNPQRSTUVWXYZ23456789".contains($0) }.prefix(6))
                                    if inviteCode.count == 6 { searchAndJoin() }
                                }
                            if isJoining {
                                ProgressView()
                            }
                        }
                    } header: {
                        Text("加入共享")
                    } footer: {
                        if let joinError = joinError {
                            Text(joinError).foregroundColor(.red)
                        } else if !inviteCode.isEmpty && inviteCode.count < 6 {
                            Text("邀请码为 6 位字符")
                        }
                    }
                }

                // MARK: - Reminder
                Section("提醒") {
                    Toggle("开启提醒", isOn: $reminderEnabled)

                    if reminderEnabled {
                        DatePicker("提醒时间", selection: $reminderTime, displayedComponents: .hourAndMinute)
                    }
                }
            }
            .navigationTitle(habit == nil ? "新建习惯" : "编辑习惯")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .sheet(isPresented: $showingIconPicker) {
                SFIconPicker(selectedIcon: $icon)
            }
            .onAppear {
                if let habit {
                    name = habit.name
                    notes = habit.notes ?? ""
                    icon = habit.icon
                    color = habit.color
                    goalType = habit.wrappedGoalType
                    goalCount = habit.goalCount
                    goalPeriod = habit.wrappedGoalPeriod
                    scheduledDays = habit.scheduledDays
                    if let firstReminder = habit.reminderTimes.first {
                        reminderEnabled = true
                        reminderTime = firstReminder
                    }
                }
            }
        }
    }

    private func searchAndJoin() {
        guard inviteCode.count == 6 else { return }
        isJoining = true
        joinError = nil

        let descriptor = FetchDescriptor<SharedHabitMeta>(
            predicate: #Predicate { $0.inviteCode == inviteCode && $0.isActive }
        )
        if let found = (try? modelContext.fetch(descriptor))?.first {
            name = found.title
            icon = found.icon
            color = found.color
            goalType = found.wrappedGoalType
            goalCount = found.goalCount
            goalPeriod = found.wrappedGoalPeriod
            joinedSharedMeta = found
        } else {
            joinError = "未找到此邀请码对应的习惯"
        }
        isJoining = false
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        guard !trimmedName.isEmpty else { return }

        let times: [Date] = reminderEnabled ? [reminderTime] : []
        var savedHabit: Habit?

        if let habit {
            habit.name = trimmedName
            habit.notes = notes.isEmpty ? nil : notes
            habit.icon = icon
            habit.color = color
            habit.wrappedGoalType = goalType
            habit.goalCount = goalCount
            habit.wrappedGoalPeriod = goalPeriod
            habit.scheduledDays = scheduledDays
            habit.reminderTimes = times
            habit.modifiedAt = Date()
            savedHabit = habit
        } else {
            let newHabit = Habit(
                name: trimmedName,
                notes: notes.isEmpty ? nil : notes,
                icon: icon,
                color: color,
                goalType: goalType,
                goalCount: goalCount,
                goalPeriod: goalPeriod,
                scheduledDays: scheduledDays,
                reminderTimes: times
            )
            modelContext.insert(newHabit)
            savedHabit = newHabit
        }

        try? modelContext.save()

        // Schedule/cancel notifications for this habit
        if let habit = savedHabit {
            Task {
                if reminderEnabled {
                    await NotificationService.shared.scheduleReminder(for: habit)
                } else {
                    await NotificationService.shared.removeReminders(for: habit)
                }
            }
        }

        dismiss()
    }
}

#Preview("新建习惯") {
    HabitEditSheet()
        .modelContainer(PreviewHelper.sampleContainer)
}

#Preview("编辑习惯") {
    let habit = Habit(name: "跑步", notes: "户外慢跑 30 分钟", icon: "figure.run", color: "#FF6B6B", goalCount: 3, goalPeriod: .weekly)
    HabitEditSheet(habit: habit)
        .modelContainer(PreviewHelper.sampleContainer)
}
