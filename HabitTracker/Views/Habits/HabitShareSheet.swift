import SwiftUI
import SwiftData

/// Shown when right-swiping a habit card in Habits page.
/// Displays invite code + copy button + AirDrop share.
struct HabitShareSheet: View {
    let habit: Habit
    @Environment(\.dismiss) private var dismiss

    @State private var sharedMeta: SharedHabitMeta?
    @State private var isLoading = true

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Header
                VStack(spacing: 8) {
                    Image(systemName: "person.2.fill")
                        .font(.system(size: 40))
                        .foregroundColor(DesignSystem.AccentColor.mutedPurple.color)
                        .padding(.top, 32)

                    Text("共享「\(habit.name)」")
                        .font(DesignSystem.Fonts.header)
                }
                .padding(.bottom, 24)

                // Invite code display
                VStack(spacing: 12) {
                    Text("邀请码")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(Color(uiColor: .secondaryLabel))

                    Text(isLoading ? "------" : (sharedMeta?.inviteCode ?? "------"))
                        .font(.system(size: 42, weight: .bold, design: .monospaced))
                        .foregroundColor(DesignSystem.AccentColor.mutedPurple.color)
                        .contentTransition(.numericText())
                        .animation(.spring, value: sharedMeta?.inviteCode)

                    Text("将此邀请码发送给好友，他们输入后即可加入")
                        .font(.system(size: 13))
                        .foregroundColor(Color(uiColor: .tertiaryLabel))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }

                Spacer()

                // Action buttons
                VStack(spacing: 12) {
                    Button {
                        UIPasteboard.general.string = sharedMeta?.inviteCode
                    } label: {
                        Label("复制邀请码", systemImage: "doc.on.doc")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(DesignSystem.AccentColor.mutedPurple.color)
                            )
                    }

                    Button {
                        shareViaAirDrop()
                    } label: {
                        Label("隔空投送 / 分享", systemImage: "square.and.arrow.up")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(DesignSystem.AccentColor.mutedPurple.color)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(DesignSystem.AccentColor.mutedPurple.color.opacity(0.1))
                            )
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
        .task { loadOrCreate() }
    }

    // MARK: - Load/Create

    private func loadOrCreate() {
        guard let ctx = habit.modelContext else { return }
        let descriptor = FetchDescriptor<SharedHabitMeta>()
        if let existing = (try? ctx.fetch(descriptor))?.first(where: { $0.title == habit.name && $0.isActive }) {
            sharedMeta = existing
        } else {
            let meta = SharingManager.shared.createSharedMeta(from: habit, userID: UserIdentity.shared.userID)
            habit.sharingStatus = SharingStatus.shared.rawValue
            try? ctx.save()
            sharedMeta = meta
        }
        isLoading = false
    }

    // MARK: - Share

    private func shareViaAirDrop() {
        guard let code = sharedMeta?.inviteCode else { return }

        let shareText = "加入我的「\(habit.name)」习惯\n邀请码: \(code)\n\n在 HabitTracker 中输入邀请码即可加入"
        let controller = UIActivityViewController(
            activityItems: [shareText],
            applicationActivities: nil
        )
        controller.excludedActivityTypes = [.addToReadingList, .assignToContact, .print, .saveToCameraRoll]

        // Find topmost presented VC to present from (works from inside sheets)
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let root = windowScene.windows.first?.rootViewController else { return }

        var topVC = root
        while let presented = topVC.presentedViewController {
            topVC = presented
        }
        topVC.present(controller, animated: true)
    }
}

#Preview {
    HabitShareSheet(habit: .sampleMeditation)
}
