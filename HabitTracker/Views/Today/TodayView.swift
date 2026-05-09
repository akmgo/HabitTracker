import SwiftUI
import SwiftData
import AuthenticationServices

// MARK: - Today View

struct TodayView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: TodayViewModel?
    @State private var showingNewHabit = false
    @State private var showingProfile = false
    @State private var refreshToggle = false   // triggers view refresh after shared check-in

    var body: some View {
        NavigationStack {
            if let vm = viewModel {
                contentView(vm)
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                showingProfile = true
                            } label: {
                                if let img = UserIdentity.shared.avatarImage {
                                    Image(uiImage: img).resizable().scaledToFill()
                                        .frame(width: 32, height: 32).clipShape(Circle())
                                } else {
                                    Circle()
                                        .fill(DesignSystem.AccentColor.mutedBlue.color.opacity(0.15))
                                        .frame(width: 32, height: 32)
                                        .overlay {
                                            Image(systemName: "person.fill")
                                                .font(.system(size: 14))
                                                .foregroundColor(DesignSystem.AccentColor.mutedBlue.color)
                                        }
                                }
                            }
                            .buttonStyle(SpringBounceButtonStyle())
                        }
                    }
                    .sheet(isPresented: $showingProfile) { ProfileSheetView() }
                    .sheet(isPresented: $showingNewHabit) { HabitEditSheet() }
            } else {
                skeletonView
                    .onAppear { viewModel = TodayViewModel(modelContext: modelContext) }
            }
        }
    }

    // MARK: - Content

    @ViewBuilder
    private func contentView(_ vm: TodayViewModel) -> some View {
        let all = vm.fetchActiveHabits()
            .filter { $0.isScheduledForToday && $0.wrappedSharingStatus != .shared }
            .sorted { ($0.sortOrder) < ($1.sortOrder) }

        let active = all.filter { !$0.isCompleted(on: vm.selectedDate) && !$0.isSkipped(on: vm.selectedDate) }
        let completed = all.filter { $0.isCompleted(on: vm.selectedDate) || $0.isSkipped(on: vm.selectedDate) }

        let userID = UserIdentity.shared.userID
        let activeSharedMetas = sharedMetas.filter { !SharingManager.shared.isCheckedToday(metaID: $0.id, userID: userID) }
        let completedSharedMetas = sharedMetas.filter { SharingManager.shared.isCheckedToday(metaID: $0.id, userID: userID) }
        let totalCompleted = completed.count + completedSharedMetas.count

        let hasAnyHabits = !all.isEmpty || !sharedMetas.isEmpty

        ScrollView {
            VStack(spacing: DesignSystem.HabitRowLayout.cardGap) {
                let _ = refreshToggle

                if !hasAnyHabits {
                    emptyState.padding(.top, 80)
                } else {
                    // Active personal habits
                    ForEach(Array(active.enumerated()), id: \.element.id) { index, habit in
                        HabitRow(habit: habit, checkboxState: .unchecked, mode: .today, onToggle: { vm.toggleHabit(habit) })
                            .staggeredEntrance(delay: 0.05 * Double(index))
                    }

                    // Active shared habits
                    ForEach(activeSharedMetas) { meta in
                        SharedHabitRow(
                            meta: meta, todayEntries: todayEntries(for: meta.id), isCheckedToday: false,
                            onToggle: {
                                Task { try? await SharingManager.shared.checkIn(metaID: meta.id, userID: userID); refreshToggle.toggle() }
                            }, compact: true
                        )
                    }

                    // Completed section (personal + shared together)
                    if totalCompleted > 0 {
                        completedHeader(count: totalCompleted).padding(.top, 8)

                        // Completed personal
                        ForEach(completed) { habit in
                            let state: CheckboxState = habit.isSkipped(on: vm.selectedDate) ? .skipped : .checked
                            HabitRow(habit: habit, checkboxState: state, mode: .today, onToggle: { vm.toggleHabit(habit) })
                        }

                        // Completed shared
                        ForEach(completedSharedMetas) { meta in
                            SharedHabitRow(
                                meta: meta, todayEntries: todayEntries(for: meta.id), isCheckedToday: true,
                                onToggle: {
                                    SharingManager.shared.undoCheckIn(metaID: meta.id, userID: userID)
                                    refreshToggle.toggle()
                                }, compact: true
                            )
                        }
                    }
                }

                Spacer().frame(height: 80)
            }
            .padding(.horizontal, DesignSystem.Spacing.screenMargin).padding(.top, 8)
            .animation(.spring(response: 0.5, dampingFraction: 0.8), value: active.map(\.id))
            .animation(.spring(response: 0.5, dampingFraction: 0.8), value: completed.map(\.id))
        }
        .background(DesignSystem.pageBackground)
    }

    // MARK: - Completed header

    private func completedHeader(count: Int) -> some View {
        HStack(spacing: 8) {
            Rectangle()
                .fill(Color(uiColor: .separator).opacity(0.5))
                .frame(height: 1)

            Text("已完成 · \(count)")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(Color(uiColor: .tertiaryLabel))

            Rectangle()
                .fill(Color(uiColor: .separator).opacity(0.5))
                .frame(height: 1)
        }
        .padding(.horizontal, 4)
    }

    // MARK: - Shared habits (compact, today only)

    private var sharedMetas: [SharedHabitMeta] {
        SharingManager.shared.fetchActiveMetas()
    }

    private func todayEntries(for metaID: UUID) -> [SharedEntry] {
        SharingManager.shared.fetchSharedEntries(for: metaID, on: Date.today)
    }

    // MARK: - Empty state

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "sparkles")
                .font(.system(size: 48, weight: .light))
                .foregroundColor(Color(uiColor: .quaternaryLabel))
            VStack(spacing: 8) {
                Text("新的一天").font(.system(size: 18, weight: .semibold))
                Text("请在习惯页面添加习惯").font(DesignSystem.Fonts.callout).foregroundColor(Color(uiColor: .tertiaryLabel))
            }
        }
    }

    // MARK: - Skeleton

    private var skeletonView: some View {
        ScrollView {
            VStack(spacing: 12) {
                Spacer().frame(height: 20)
                ForEach(0..<4, id: \.self) { _ in
                    SkeletonRow().padding(.horizontal, DesignSystem.Spacing.screenMargin)
                }
            }
        }
        .background(DesignSystem.pageBackground)
    }
}

// MARK: - Profile Sheet

struct ProfileSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var identity = UserIdentity.shared
    @State private var showEditProfile = false

    // Notification settings
    @AppStorage("notificationsEnabled") private var notifEnabled = false
    @AppStorage("notifyHour") private var notifyHour = 21
    @AppStorage("notifyScope") private var notifyScope = 0  // 0=all, 1=personal, 2=shared

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if identity.isSignedIn {
                        HStack(spacing: 14) {
                            if let img = identity.avatarImage {
                                Image(uiImage: img).resizable().scaledToFill()
                                    .frame(width: 44, height: 44).clipShape(Circle())
                            } else {
                                Circle()
                                    .fill(DesignSystem.AccentColor.mutedBlue.color.opacity(0.15))
                                    .frame(width: 44, height: 44)
                                    .overlay {
                                        Text(String(identity.displayName.prefix(1)))
                                            .font(.title3).foregroundColor(DesignSystem.AccentColor.mutedBlue.color)
                                    }
                            }
                            Text(identity.displayName).font(.callout).fontWeight(.medium)

                            Spacer()

                            Button { showEditProfile = true } label: {
                                Image(systemName: "pencil.circle.fill")
                                    .font(.system(size: 24))
                                    .foregroundColor(DesignSystem.AccentColor.mutedBlue.color)
                            }
                        }
                    } else {
                        SignInWithAppleButton(.signIn) { r in r.requestedScopes = [.fullName]
                        } onCompletion: { identity.handleSignIn(result: $0) }
                            .frame(height: 44)
                    }
                } header: { Text("账户") }

                Section("偏好") {
                    notificationSettings

                    Button { UserDefaults.standard.set(false, forKey: "hasCompletedOnboarding") } label: {
                        Label("重新查看引导", systemImage: "book.pages.fill")
                    }
                }
                Section("关于") { Label("版本", systemImage: "info.circle").badge("1.0.0") }

                if identity.isSignedIn {
                    Section {
                        Button(role: .destructive) { identity.signOut() } label: {
                            Text("退出登录").font(.system(size: 15, weight: .medium)).frame(maxWidth: .infinity)
                        }
                    }
                }
            }
            .navigationTitle("我的").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("完成") { dismiss() } } }
            .sheet(isPresented: $showEditProfile) { EditProfileSheet(identity: identity) }
        }
    }

    // MARK: - Notification settings

    private var notificationSettings: some View {
        Group {
            Toggle(isOn: $notifEnabled) {
                Label("通知", systemImage: "bell.fill")
            }
            .tint(DesignSystem.AccentColor.mutedBlue.color)
            .onChange(of: notifEnabled) { _, _ in
                Task { await NotificationService.shared.requestPermission() }
            }
            .onChange(of: notifyHour) { _, _ in
                Task { await rescheduleNotification() }
            }
            .onChange(of: notifyScope) { _, _ in
                Task { await rescheduleNotification() }
            }

            if notifEnabled {
                // Hour picker
                HStack {
                    Text("每日提醒时间").font(.system(size: 15))
                    Spacer()
                    Picker("", selection: $notifyHour) {
                        ForEach(6..<23) { hour in
                            Text("\(hour):00").tag(hour).font(.system(size: 15))
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(DesignSystem.AccentColor.mutedBlue.color)
                }

                // Scope picker
                VStack(spacing: 0) {
                    HStack {
                        Text("通知内容").font(.system(size: 15))
                        Spacer()
                    }
                    Picker("", selection: $notifyScope) {
                        Text("全部习惯").tag(0)
                        Text("仅个人习惯").tag(1)
                        Text("仅共享习惯").tag(2)
                    }
                    .pickerStyle(.segmented)
                    .padding(.top, 8)
                }
                .padding(.top, 4)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.7), value: notifEnabled)
    }

    private func rescheduleNotification() async {
        let hour = UserDefaults.standard.integer(forKey: "notifyHour")
        UserDefaults.standard.set(hour > 0 ? hour : 21, forKey: "notifyHour")
        // Re-run the daily summary scheduling from the app
        let content = UNMutableNotificationContent()
        content.title = "今日习惯提醒"
        content.body = "还有习惯未完成，打开看看吧"
        content.sound = .default
        var comps = DateComponents()
        comps.hour = notifyHour
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["daily-summary"])
        let req = UNNotificationRequest(identifier: "daily-summary", content: content, trigger: trigger)
        try? await UNUserNotificationCenter.current().add(req)
    }

}

// MARK: - Edit Profile Sheet

struct EditProfileSheet: View {
    @ObservedObject var identity: UserIdentity
    @Environment(\.dismiss) private var dismiss
    @State private var editName: String = ""
    @State private var selectedImage: UIImage?
    @State private var showPhotoPicker = false

    var body: some View {
        NavigationStack {
            Form {
                Section("头像") {
                    HStack {
                        Spacer()
                        Button { showPhotoPicker = true } label: {
                            if let img = selectedImage ?? identity.avatarImage {
                                Image(uiImage: img).resizable().scaledToFill()
                                    .frame(width: 80, height: 80).clipShape(Circle())
                            } else {
                                Circle()
                                    .fill(DesignSystem.AccentColor.mutedBlue.color.opacity(0.15))
                                    .frame(width: 80, height: 80)
                                    .overlay {
                                        Text(String(identity.displayName.prefix(1)))
                                            .font(.largeTitle).foregroundColor(DesignSystem.AccentColor.mutedBlue.color)
                                    }
                            }
                        }
                        Spacer()
                    }
                    .padding(.vertical, 8)
                }
                Section("名称") {
                    TextField("输入名称", text: $editName)
                        .font(.system(size: 17))
                }
            }
            .navigationTitle("编辑资料").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        if !editName.isEmpty { identity.updateDisplayName(editName) }
                        if let img = selectedImage {
                            identity.saveAvatar(img)
                            SharingManager.shared.updateMyAvatar(userID: identity.userID)
                        }
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showPhotoPicker) {
                PhotoPicker(selectedImage: $selectedImage)
            }
            .onAppear { editName = identity.displayName }
        }
    }
}

// MARK: - Photo Picker

struct PhotoPicker: UIViewControllerRepresentable {
    @Binding var selectedImage: UIImage?
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.allowsEditing = true
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: PhotoPicker
        init(_ parent: PhotoPicker) { self.parent = parent }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let edited = info[.editedImage] as? UIImage {
                parent.selectedImage = edited
            }
            parent.dismiss()
        }
    }
}

// MARK: - Skeleton

struct SkeletonRow: View {
    @State private var isAnimating = false
    var body: some View {
        HStack(spacing: 14) {
            Circle().fill(Color(uiColor: .quaternarySystemFill)).frame(width: 28, height: 28)
            RoundedRectangle(cornerRadius: 6).fill(Color(uiColor: .quaternarySystemFill)).frame(width: 120, height: 18)
            Spacer()
        }
        .padding(.vertical, 16)
        .opacity(isAnimating ? 0.7 : 0.3)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) { isAnimating = true }
        }
    }
}

// MARK: - Staggered

struct StaggeredEntranceModifier: ViewModifier {
    let delay: Double
    @State private var appeared = false
    func body(content: Content) -> some View {
        content
            .offset(y: appeared ? 0 : 16)
            .opacity(appeared ? 1 : 0)
            .animation(.spring(response: 0.5, dampingFraction: 0.8).delay(delay), value: appeared)
            .onAppear { appeared = true }
    }
}

extension View {
    func staggeredEntrance(delay: Double = 0) -> some View {
        modifier(StaggeredEntranceModifier(delay: delay))
    }
}

#Preview { TodayView().modelContainer(PreviewHelper.sampleContainer) }
