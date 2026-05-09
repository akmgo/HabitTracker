import SwiftUI

enum HabitRowMode {
    case today   // left-swipe = complete, checkbox on right, no edit
    case habits  // left-swipe = toggle selection, drag handle on right
}

struct HabitRow: View {
    let habit: Habit
    let checkboxState: CheckboxState
    var mode: HabitRowMode = .today
    var isSelected: Bool = false
    var onToggle: () -> Void
    var onEdit: () -> Void = {}
    var onSelect: (() -> Void)? = nil
    var onShare: (() -> Void)? = nil
    var isArchived: Bool = false

    @State private var offsetX: CGFloat = 0

    private var habitColor: Color { Color(hex: habit.color) }
    private var lay: DesignSystem.HabitRowLayout.Type { DesignSystem.HabitRowLayout.self }

    var body: some View {
        ZStack {
            // Right-swipe action bg (habits: share)
            if mode == .habits, offsetX > 0 { rightActionBg }
            // Left-swipe action bg
            if offsetX < 0 { leftActionBg }

            // Card
            HStack(spacing: 14) {
                Image(systemName: habit.icon)
                    .font(.system(size: lay.iconFontSize))
                    .foregroundColor(.white)
                    .frame(width: lay.iconBgSize, height: lay.iconBgSize)
                    .background(
                        RoundedRectangle(cornerRadius: lay.iconBgRadius, style: .continuous)
                            .fill(habitColor)
                    )

                Text(habit.name)
                    .font(DesignSystem.Fonts.bodyLarge)
                    .foregroundColor(
                        checkboxState != .unchecked
                            ? Color(uiColor: .tertiaryLabel)
                            : Color(uiColor: .label)
                    )

                Spacer()

                if mode == .today {
                    CheckboxToggle(state: checkboxState, color: habitColor, action: onToggle)
                } else {
                    Text("\(habit.wrappedGoalType.displayName) \(habit.goalCount)次/\(habit.wrappedGoalPeriod.displayName)")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Color(uiColor: .tertiaryLabel))
                }
            }
            .padding(.horizontal, lay.horizontalPadding)
            .padding(.vertical, lay.verticalPadding)
            .frame(minHeight: lay.height)
            .habitCardStyle(cornerRadius: lay.cornerRadius, isArchived: isArchived)
            .overlay(selectionBorder)
            .contentShape(Rectangle())
            .offset(x: offsetX)
            .gesture(swipeGesture)
        }
    }

    private var selectionBorder: some View {
        RoundedRectangle(cornerRadius: lay.cornerRadius, style: .continuous)
            .strokeBorder(
                isSelected ? DesignSystem.AccentColor.mutedBlue.color : Color.clear,
                lineWidth: 2
            )
    }

    // MARK: - Swipe background

    private var leftActionBg: some View {
        HStack {
            Spacer()
            RoundedRectangle(cornerRadius: lay.swipeBlockRadius, style: .continuous)
                .fill(mode == .today
                    ? DesignSystem.AccentColor.mutedGreen.color
                    : (isSelected ? Color(uiColor: .systemGray3) : DesignSystem.AccentColor.mutedBlue.color))
                .overlay {
                    HStack {
                        Spacer()
                        if mode == .today {
                            Image(systemName: "checkmark").font(.system(size: 18, weight: .bold)).foregroundColor(.white)
                        } else {
                            Text(isSelected ? "取消" : "选择")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.white)
                        }
                    }
                    .padding(.trailing, 16)
                }
                .frame(width: max(-offsetX, 0), height: lay.swipeBlockHeight)
        }
    }

    private var rightActionBg: some View {
        HStack {
            RoundedRectangle(cornerRadius: lay.swipeBlockRadius, style: .continuous)
                .fill(DesignSystem.AccentColor.mutedPurple.color)
                .overlay {
                    HStack {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(.white)
                            .padding(.leading, 20)
                        Spacer()
                    }
                }
                .frame(width: max(offsetX, 0), height: lay.swipeBlockHeight)
            Spacer()
        }
    }

    // MARK: - Unified swipe gesture

    /// Only activates when horizontal drag dominates (avoids conflict with vertical scroll)
    @State private var dragIsHorizontal: Bool?

    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: 20)
            .onChanged { v in
                let dx = v.translation.width
                let dy = abs(v.translation.height)

                // First movement: decide if this is a horizontal swipe
                if dragIsHorizontal == nil {
                    dragIsHorizontal = abs(dx) > dy && abs(dx) > 10
                }

                guard dragIsHorizontal == true else { return }

                if mode == .today {
                    if dx < 0 && checkboxState == .unchecked {
                        offsetX = -damped(-dx)
                    }
                } else {
                    if dx < 0 {
                        offsetX = -damped(-dx)
                    } else if dx > 0 {
                        offsetX = damped(dx)
                    }
                }
            }
            .onEnded { _ in
                defer { dragIsHorizontal = nil }

                guard dragIsHorizontal == true else { return }

                if offsetX < -lay.swipeThreshold {
                    if mode == .today {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        snapBack()
                        onToggle()
                    } else {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        snapBack()
                        onSelect?()
                    }
                } else if offsetX > lay.swipeThreshold && mode == .habits {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    snapBack()
                    onShare?()
                } else {
                    dismissSwipe()
                }
            }
    }

    // MARK: - Damping

    private func damped(_ linear: CGFloat) -> CGFloat {
        if linear <= lay.swipeThreshold { return linear }
        let extra = linear - lay.swipeThreshold
        return min(lay.swipeThreshold + extra * 0.2, lay.swipeMaxOffset)
    }

    private func snapBack() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) { offsetX = 0 }
    }

    private func dismissSwipe() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { offsetX = 0 }
    }
}

#Preview("Today - unchecked") {
    HabitRow(habit: .sampleMeditation, checkboxState: .unchecked, mode: .today, onToggle: {})
        .padding(.horizontal, 20)
}

#Preview("Today - checked") {
    HabitRow(habit: .sampleRunning, checkboxState: .checked, mode: .today, onToggle: {})
        .padding(.horizontal, 20)
}

#Preview("Habits") {
    HabitRow(habit: .sampleReading, checkboxState: .unchecked, mode: .habits,
             onToggle: {}, onEdit: {}, onSelect: {})
        .padding(.horizontal, 20)
}
