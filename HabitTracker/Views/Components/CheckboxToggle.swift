import SwiftUI

enum CheckboxState {
    case unchecked
    case checked
    case skipped
}

struct CheckboxToggle: View {
    let state: CheckboxState
    let color: Color
    var size: CGFloat = DesignSystem.HabitRowLayout.checkboxSize
    var action: () -> Void

    @State private var isAnimating = false

    private var hitSize: CGFloat { DesignSystem.Spacing.checkboxHitArea }

    var body: some View {
        Button {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()

            withAnimation(.easeInOut(duration: 0.15)) {
                isAnimating = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.5)) {
                    isAnimating = false
                }
                action()
            }
        } label: {
            ZStack {
                switch state {
                case .unchecked:
                    Circle()
                        .strokeBorder(Color(uiColor: .tertiaryLabel), lineWidth: 2)
                        .frame(width: size, height: size)

                case .checked:
                    Circle()
                        .fill(color)
                        .frame(width: size, height: size)

                    Image(systemName: "checkmark")
                        .font(.system(size: size * 0.5, weight: .bold))
                        .foregroundColor(.white)

                case .skipped:
                    Circle()
                        .fill(Color(uiColor: .quaternarySystemFill))
                        .frame(width: size, height: size)

                    Image(systemName: "minus")
                        .font(.system(size: size * 0.5, weight: .heavy))
                        .foregroundColor(Color(uiColor: .secondaryLabel))
                }
            }
            .scaleEffect(isAnimating ? 1.2 : 1.0)
        }
        .buttonStyle(SpringBounceButtonStyle())
        .frame(width: hitSize, height: hitSize)
    }
}

#Preview("Unchecked") {
    CheckboxToggle(state: .unchecked, color: DesignSystem.AccentColor.mutedBlue.color, action: {})
}

#Preview("Checked") {
    CheckboxToggle(state: .checked, color: DesignSystem.AccentColor.mutedGreen.color, action: {})
}

#Preview("Skipped") {
    CheckboxToggle(state: .skipped, color: DesignSystem.AccentColor.mutedPurple.color, action: {})
}
