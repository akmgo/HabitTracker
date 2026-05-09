import SwiftUI

struct SharedHabitRow: View {
    let meta: SharedHabitMeta
    let todayEntries: [SharedEntry]
    var isCheckedToday: Bool = false
    var onToggle: (() -> Void)? = nil
    var compact: Bool = false

    @State private var expandedUserID: String?
    @State private var offsetX: CGFloat = 0
    @State private var showStopConfirm = false
    @State private var cardHeight: CGFloat = 64
    var onStopSharing: (() -> Void)? = nil
    private var lay: DesignSystem.HabitRowLayout.Type { DesignSystem.HabitRowLayout.self }
    private var swipeBlockHeight: CGFloat { round(cardHeight * 1.1) }

    var body: some View {
        if compact { compactCard } else { fullCard }
    }

    // MARK: - Compact (Today)

    private var compactCard: some View {
        ZStack {
            if offsetX < 0 {
                HStack {
                    Spacer()
                    RoundedRectangle(cornerRadius: lay.swipeBlockRadius, style: .continuous)
                        .fill(DesignSystem.AccentColor.mutedGreen.color)
                        .overlay {
                            Image(systemName: "checkmark").font(.system(size: 18, weight: .bold))
                                .foregroundColor(.white).padding(.trailing, 20)
                                .frame(maxWidth: .infinity, alignment: .trailing)
                        }
                        .frame(width: max(-offsetX, 0), height: lay.swipeBlockHeight)
                }
            }

            HStack(spacing: 14) {
                Image(systemName: meta.icon)
                    .font(.system(size: lay.iconFontSize)).foregroundColor(.white)
                    .frame(width: lay.iconBgSize, height: lay.iconBgSize)
                    .background(RoundedRectangle(cornerRadius: lay.iconBgRadius, style: .continuous).fill(Color(hex: meta.color)))
                Text(meta.title)
                    .font(DesignSystem.Fonts.bodyLarge)
                    .foregroundColor(isCheckedToday ? Color(uiColor: .tertiaryLabel) : Color(uiColor: .label))
                Spacer()
                CheckboxToggle(state: isCheckedToday ? .checked : .unchecked, color: Color(hex: meta.color), action: { onToggle?() })
            }
            .overlay {
                Image(systemName: "person.2.fill").font(.system(size: 13))
                    .foregroundColor(DesignSystem.AccentColor.mutedPurple.color.opacity(0.5))
            }
            .padding(.horizontal, lay.horizontalPadding).padding(.vertical, lay.verticalPadding)
            .frame(minHeight: lay.height).habitCardStyle(cornerRadius: lay.cornerRadius)
            .contentShape(Rectangle()).offset(x: offsetX).gesture(todaySwipe)
        }
    }

    private var todaySwipe: some Gesture {
        DragGesture(minimumDistance: 20)
            .onChanged { v in
                if v.translation.width < 0 && !isCheckedToday { offsetX = dampedOffset(-v.translation.width) }
            }
            .onEnded { _ in
                if offsetX < -lay.swipeThreshold {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred(); snapBack(); onToggle?()
                } else { dismissSwipe() }
            }
    }

    private func dampedOffset(_ linear: CGFloat) -> CGFloat {
        if linear <= lay.swipeThreshold { return -linear }
        return -(lay.swipeThreshold + (linear - lay.swipeThreshold) * 0.2)
    }
    private func snapBack() { withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) { offsetX = 0 } }
    private func dismissSwipe() { withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { offsetX = 0 } }

    // MARK: - Full (Habits page, dynamic height)

    private var fullCard: some View {
        ZStack {
            // Left-swipe: stop sharing
            if offsetX < 0 {
                HStack {
                    Spacer()
                    RoundedRectangle(cornerRadius: lay.swipeBlockRadius, style: .continuous)
                        .fill(.red)
                        .overlay {
                            Text("停止共享").font(.system(size: 14, weight: .medium)).foregroundColor(.white)
                                .padding(.trailing, 16).frame(maxWidth: .infinity, alignment: .trailing)
                        }
                        .frame(width: max(-offsetX, 0), height: swipeBlockHeight)
                }
            }

            VStack(spacing: 0) {
            // Top: normal card content
            HStack(spacing: 14) {
                Image(systemName: meta.icon)
                    .font(.system(size: lay.iconFontSize)).foregroundColor(.white)
                    .frame(width: lay.iconBgSize, height: lay.iconBgSize)
                    .background(RoundedRectangle(cornerRadius: lay.iconBgRadius, style: .continuous).fill(Color(hex: meta.color)))
                Text(meta.title)
                    .font(DesignSystem.Fonts.bodyLarge).foregroundColor(Color(uiColor: .label))
                Spacer()
                Text("\(meta.wrappedGoalType.displayName) \(meta.goalCount)次/\(meta.wrappedGoalPeriod.displayName)")
                    .font(.system(size: 12, weight: .medium)).foregroundColor(Color(uiColor: .tertiaryLabel))
            }
            .padding(.horizontal, lay.horizontalPadding)
            .padding(.vertical, lay.verticalPadding)
            .frame(minHeight: lay.height)

            // Avatar strip — hidden when no check-ins
            if !todayEntries.isEmpty {
                Rectangle().fill(Color(uiColor: .separator).opacity(0.3)).frame(height: 0.5)
                    .padding(.horizontal, lay.horizontalPadding)

                HStack(spacing: 8) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(todayEntries.prefix(6)) { entry in
                                let color = avatarColor(for: entry)
                                Button {
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                                        expandedUserID = expandedUserID == entry.appleUserID ? nil : entry.appleUserID
                                    }
                                } label: {
                                    avatarView(for: entry, size: 32, fallbackColor: color)
                                }.buttonStyle(SpringBounceButtonStyle())
                            }
                        }
                    }
                    Spacer()
                    Text("\(todayEntries.count)人").font(.system(size: 13, weight: .medium)).foregroundColor(Color(uiColor: .tertiaryLabel))
                }
                .padding(.horizontal, lay.horizontalPadding).padding(.vertical, 10)
            }

            // Detail — slides down from avatar row, card body stays fixed
            if let uid = expandedUserID, let entry = todayEntries.first(where: { $0.appleUserID == uid }) {
                HStack(spacing: 12) {
                    let color = avatarColor(for: entry)
                    avatarView(for: entry, size: 40, fallbackColor: color)
                    Text(entry.displayName).font(.system(size: 15, weight: .medium))
                    Spacer()
                    Text(entry.completedAt.formatted(date: .omitted, time: .shortened))
                        .font(.system(size: 13)).foregroundColor(Color(uiColor: .tertiaryLabel))
                }
                .padding(12).background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .padding(.horizontal, lay.horizontalPadding).padding(.vertical, 10)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .habitCardStyle(cornerRadius: lay.cornerRadius)
        .animation(.spring(response: 0.35, dampingFraction: 0.7), value: todayEntries.count)
            .background(GeometryReader { geo in
                Color.clear.onAppear { cardHeight = geo.size.height }
                    .onChange(of: geo.size.height) { _, h in cardHeight = h }
            })
            .contentShape(Rectangle())
            .offset(x: offsetX)
            .gesture(stopShareSwipe)
            .confirmationDialog("确定停止共享「\(meta.title)」吗？所有成员将被移除。", isPresented: $showStopConfirm, titleVisibility: .visible) {
                Button("停止共享", role: .destructive) { onStopSharing?() }
                Button("取消", role: .cancel) { }
            }
        }
        // End ZStack
    }

    private var stopShareSwipe: some Gesture {
        DragGesture(minimumDistance: 20)
            .onChanged { v in
                // If detail is expanded, collapse it first; don't start swiping yet
                if expandedUserID != nil && v.translation.width < 0 {
                    // detail collapsed, ignore this swipe
                    return
                }
                if v.translation.width < 0 { offsetX = -dampedFull(-v.translation.width) }
            }
            .onEnded { v in
                // Collapse detail on any swipe when expanded
                if expandedUserID != nil {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { expandedUserID = nil }
                    return
                }
                if offsetX < -lay.swipeThreshold {
                    UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                    snapBackFull(); showStopConfirm = true
                } else { dismissSwipeFull() }
            }
    }

    private func dampedFull(_ linear: CGFloat) -> CGFloat {
        linear <= lay.swipeThreshold ? linear : lay.swipeThreshold + (linear - lay.swipeThreshold) * 0.2
    }
    private func snapBackFull() { withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) { offsetX = 0 } }
    private func dismissSwipeFull() { withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { offsetX = 0 } }

    @ViewBuilder
    private func avatarView(for entry: SharedEntry, size: CGFloat, fallbackColor: Color) -> some View {
        if let data = entry.avatarData, let uiImage = UIImage(data: data) {
            Image(uiImage: uiImage).resizable().scaledToFill()
                .frame(width: size, height: size).clipShape(Circle())
        } else {
            Circle().fill(fallbackColor.opacity(0.2)).frame(width: size, height: size)
                .overlay { Text(entry.avatarLetter).font(.system(size: size * 0.45, weight: .medium)).foregroundColor(fallbackColor) }
        }
    }

    private func avatarColor(for entry: SharedEntry) -> Color {
        let colors: [Color] = [.blue, .orange, .green, .purple, .pink, .teal, .indigo]
        return colors[abs(entry.appleUserID.hashValue) % colors.count]
    }
}
