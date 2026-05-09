import SwiftUI
import SwiftData

struct ShareSettingsSheet: View {
    let habit: Habit
    @Environment(\.dismiss) private var dismiss

    @State private var sharedMeta: SharedHabitMeta?
    @State private var isSharing = false
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("共享此习惯", isOn: $isSharing)
                        .onChange(of: isSharing) { _, newValue in
                            if newValue { startSharing() }
                            else { stopSharing() }
                        }

                    if isSharing {
                        HStack {
                            Text("邀请码")
                                .foregroundColor(Color(uiColor: .secondaryLabel))
                            Spacer()
                            Text(sharedMeta?.inviteCode ?? "------")
                                .font(.system(size: 20, weight: .bold, design: .monospaced))
                                .foregroundColor(DesignSystem.AccentColor.mutedBlue.color)
                        }
                        .padding(.vertical, 4)
                    }
                } header: {
                    Text("共享状态")
                } footer: {
                    Text(isSharing
                        ? "将邀请码发给好友，他们输入后即可加入共享习惯"
                        : "开启后生成邀请码，好友输入即可加入")
                }

                if isSharing {
                    Section("分享方式") {
                        Button {
                            UIPasteboard.general.string = sharedMeta?.inviteCode
                        } label: {
                            Label("复制邀请码", systemImage: "doc.on.doc")
                        }
                    }
                }

                if let error = errorMessage {
                    Section {
                        Text(error).font(.caption).foregroundColor(.red)
                    }
                }
            }
            .navigationTitle("分享设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
            .onAppear { loadState() }
        }
    }

    // MARK: - Actions

    private func loadState() {
        let descriptor = FetchDescriptor<SharedHabitMeta>()
        if let existing = (try? habit.modelContext?.fetch(descriptor))?.first(where: { $0.title == habit.name }) {
            sharedMeta = existing
            isSharing = existing.isActive
        }
    }

    private func startSharing() {
        guard let ctx = habit.modelContext else { return }
        SharingManager.shared.configure(modelContext: ctx, userID: UserIdentity.shared.userID, displayName: UserIdentity.shared.displayName)
        let meta = SharingManager.shared.createSharedMeta(from: habit, userID: UserIdentity.shared.userID)
        habit.sharingStatus = SharingStatus.shared.rawValue
        try? ctx.save()
        sharedMeta = meta
        isSharing = true
    }

    private func stopSharing() {
        guard let shared = sharedMeta else { return }
        shared.isActive = false
        // Unmark source habit
        habit.sharingStatus = SharingStatus.private.rawValue
        try? habit.modelContext?.save()
        isSharing = false
    }

}

#Preview {
    ShareSettingsSheet(habit: .sampleMeditation)
}
