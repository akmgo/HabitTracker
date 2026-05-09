import SwiftUI

// MARK: - Design System

enum DesignSystem {
    // MARK: Spacing (8pt grid)

    enum Spacing {
        static let screenMargin: CGFloat = 20
        static let cardPadding: CGFloat = 16
        static let cardGap: CGFloat = 12
        static let rowHeight: CGFloat = 64
        static let sectionGap: CGFloat = 24
        static let iconSize: CGFloat = 24
        static let checkboxSize: CGFloat = 28
        static let checkboxHitArea: CGFloat = 32
        static let avatarSize: CGFloat = 36
        static let avatarSmall: CGFloat = 28
    }

    // MARK: HabitRow layout variables — manually adjustable

    /// 习惯卡片高度（pt）。默认 64，范围建议 56-80。增大则卡片更宽松，减小则更紧凑。
    /// 影响：Today 页和 Habits 页的所有习惯行。
    enum HabitRowLayout {
        // ---------- 尺寸（全局统一）----------
        static let height: CGFloat = 64          // 卡片总高度
        static let verticalPadding: CGFloat = 16  // 上下内边距
        static let horizontalPadding: CGFloat = 20 // 左右内边距

        // ---------- 外观 ----------
        static let cornerRadius: CGFloat = 16    // 卡片圆角

        // ---------- 间距 ----------
        static let cardGap: CGFloat = 12         // 卡片间距

        // ---------- 滑动块 ----------
        static var swipeBlockHeight: CGFloat { round(height * 1.1) } // 高出卡片 10%
        static let swipeBlockRadius: CGFloat = 12
        static let swipeThreshold: CGFloat = 60  // 触发阈值
        static let swipeMaxOffset: CGFloat = 120 // 最大偏移

        // ---------- 图标背景 ----------
        static let iconBgSize: CGFloat = 30      // 图标背景框尺寸 (≤32pt content area)
        static let iconBgRadius: CGFloat = 9     // 背景框圆角
        static let iconFontSize: CGFloat = 16    // 图标字号

        // ---------- Checkbox ----------
        static let checkboxSize: CGFloat = 28    // 圆圈视觉尺寸
    }

    // MARK: Corner Radius

    enum CornerRadius {
        static let card: CGFloat = 14
        static let button: CGFloat = 10
        static let small: CGFloat = 8
    }

    // MARK: Typography — SF Pro only, no Rounded

    enum Fonts {
        static let heroTitle    = Font.system(size: 36, weight: .bold, design: .default)
        static let header       = Font.system(size: 22, weight: .semibold, design: .default)
        static let bodyLarge    = Font.system(size: 18, weight: .medium, design: .default) // habit name
        static let callout      = Font.system(size: 16, weight: .regular, design: .default)
        static let caption      = Font.system(size: 13, weight: .medium, design: .default) // section headers UPPERCASE
        static let statNumber   = Font.system(size: 32, weight: .bold, design: .default)
    }

    // MARK: Morandi Accent Colors

    enum AccentColor: String, CaseIterable {
        case mutedBlue   = "#5C7CFA"
        case mutedGreen  = "#40C057"
        case mutedOrange = "#F783AC"
        case mutedPurple = "#7950F2"

        var color: Color { Color(hex: rawValue) }

        var displayName: String {
            switch self {
            case .mutedBlue:   "蓝"
            case .mutedGreen:  "绿"
            case .mutedOrange: "橙"
            case .mutedPurple: "紫"
            }
        }
    }

    // MARK: Page & Card background

    /// Page background: light #F5F6FF / dark #0D0D12
    static var pageBackground: Color {
        Color(uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor(red: 0.05, green: 0.05, blue: 0.07, alpha: 1)
                : UIColor(red: 0.96, green: 0.965, blue: 1.0, alpha: 1)
        })
    }
    }

    // MARK: - Spring Bounce Button Style (global press animation)

struct SpringBounceButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .opacity(configuration.isPressed ? 0.8 : 1.0)
            .animation(.spring(response: 0.2, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Frosted Glass Habit Card Modifier

struct HabitCardModifier: ViewModifier {
    @Environment(\.colorScheme) var colorScheme

    var cornerRadius: CGFloat
    var isArchived: Bool = false

    func body(content: Content) -> some View {
        content
            .background(.regularMaterial)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .opacity(isArchived ? 0.5 : 1.0)
            .saturation(isArchived ? 0.3 : 1.0)
    }

}

// MARK: - Card background (no shadow, used inside lists)

struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(DesignSystem.Spacing.cardPadding)
            .background(Color(uiColor: .secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: DesignSystem.CornerRadius.card, style: .continuous))
    }
}

extension View {
    func cardStyle() -> some View { modifier(CardStyle()) }

    func habitCardStyle(cornerRadius: CGFloat = DesignSystem.HabitRowLayout.cornerRadius, isArchived: Bool = false) -> some View {
        modifier(HabitCardModifier(cornerRadius: cornerRadius, isArchived: isArchived))
    }
}
