import SwiftUI

struct EmptyStateView: View {
    let icon: String
    let title: String
    let subtitle: String
    var actionLabel: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: 16) {
            Spacer()

            Image(systemName: icon)
                .font(.system(size: 48, weight: .light))
                .foregroundColor(Color(uiColor: .tertiaryLabel))
                .padding(.bottom, 8)

            Text(title)
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundColor(Color(uiColor: .secondaryLabel))

            Text(subtitle)
                .font(.callout)
                .foregroundColor(Color(uiColor: .tertiaryLabel))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            if let actionLabel, let action {
                Button(action: action) {
                    Text(actionLabel)
                        .font(.callout)
                        .fontWeight(.medium)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.borderedProminent)
                .padding(.top, 8)
            }

            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    EmptyStateView(
        icon: "tray",
        title: "还没有习惯",
        subtitle: "点击上方 + 创建你的第一个习惯，开始追踪吧",
        actionLabel: "创建习惯",
        action: {}
    )
}
