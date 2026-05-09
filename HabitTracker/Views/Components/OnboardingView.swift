import SwiftUI

struct OnboardingView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompleted = false

    @State private var currentPage = 0
    @State private var appear = false

    private let pages: [OnboardingPage] = [
        OnboardingPage(
            icon: "checkmark.circle.fill",
            color: .green,
            title: "追踪习惯",
            subtitle: "创建你想要坚持的习惯，每天打卡记录，让进步看得见"
        ),
        OnboardingPage(
            icon: "chart.bar.fill",
            color: .blue,
            title: "查看统计",
            subtitle: "热力图、连续天数、完成率——用数据了解你的习惯轨迹"
        ),
        OnboardingPage(
            icon: "person.2.fill",
            color: .orange,
            title: "好友互动",
            subtitle: "分享进度给好友，互相鼓励，发起挑战让坚持更有趣"
        ),
    ]

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            TabView(selection: $currentPage) {
                ForEach(Array(pages.enumerated()), id: \.offset) { index, page in
                    VStack(spacing: 32) {
                        ZStack {
                            Circle()
                                .fill(page.color.opacity(0.12))
                                .frame(width: 140, height: 140)

                            Image(systemName: page.icon)
                                .font(.system(size: 56))
                                .foregroundColor(page.color)
                        }
                        .scaleEffect(appear && currentPage == index ? 1 : 0.3)
                        .animation(.spring(response: 0.6, dampingFraction: 0.5).delay(0.1), value: appear)

                        VStack(spacing: 12) {
                            Text(page.title)
                                .font(DesignSystem.Fonts.header)

                            Text(page.subtitle)
                                .font(DesignSystem.Fonts.callout)
                                .foregroundColor(Color(uiColor: .secondaryLabel))
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 40)
                        }
                        .opacity(appear ? 1 : 0)
                        .animation(.easeOut(duration: 0.3).delay(0.2), value: appear)
                    }
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))

            Spacer()

            Button {
                withAnimation {
                    if currentPage < pages.count - 1 {
                        currentPage += 1
                    } else {
                        hasCompleted = true
                    }
                }
            } label: {
                Text(currentPage < pages.count - 1 ? "下一步" : "开始使用")
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(.blue)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .padding(.horizontal, 40)
            .padding(.bottom, 50)
        }
        .background(Color(uiColor: .systemBackground))
        .onAppear { appear = true }
    }
}

struct OnboardingPage {
    let icon: String
    let color: Color
    let title: String
    let subtitle: String
}

#Preview {
    OnboardingView()
}
