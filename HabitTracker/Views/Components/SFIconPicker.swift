import SwiftUI

struct SFIconPicker: View {
    @Binding var selectedIcon: String
    @Environment(\.dismiss) private var dismiss

    private let icons: [[String]] = [
        // Health & Fitness
        ["heart.fill", "figure.run", "figure.walk", "figure.hiking", "figure.yoga",
         "figure.strengthtraining.traditional", "figure.mind.and.body", "lungs.fill",
         "pill.fill", "cross.fill", "brain.head.profile", "ear.fill"],
        // Daily Life
        ["book.fill", "pencil", "star.fill", "moon.fill", "sun.max.fill",
         "alarm.fill", "bed.double.fill", "house.fill", "leaf.fill",
         "flame.fill", "drop.fill", "cup.and.saucer.fill"],
        // Work & Productivity
        ["briefcase.fill", "laptopcomputer", "desktopcomputer", "keyboard.fill",
         "printer.fill", "phone.fill", "envelope.fill", "paperplane.fill",
         "doc.fill", "folder.fill", "calendar", "clock.fill"],
        // Creative
        ["paintbrush.fill", "music.note", "guitars.fill", "camera.fill",
         "video.fill", "film.fill", "theatermasks.fill", "puzzlepiece.fill",
         "gamecontroller.fill", "dice.fill", "sportscourt.fill", "basketball.fill"],
        // Social & Others
        ["person.2.fill", "bubble.left.fill", "phone.arrow.up.right.fill",
         "cart.fill", "creditcard.fill", "banknote.fill", "gift.fill",
         "hammer.fill", "wrench.fill", "key.fill", "lock.fill", "wifi"],
    ]

    private let sectionTitles = [
        "健康与运动", "日常生活", "工作与效率", "创意与爱好", "社交与其他",
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    ForEach(Array(icons.enumerated()), id: \.offset) { sectionIndex, iconRow in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(sectionTitles[sectionIndex])
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(Color(uiColor: .secondaryLabel))
                                .padding(.leading, 4)

                            LazyVGrid(
                                columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 6),
                                spacing: 12
                            ) {
                                ForEach(iconRow, id: \.self) { icon in
                                    Button {
                                        selectedIcon = icon
                                        dismiss()
                                    } label: {
                                        Image(systemName: icon)
                                            .font(.system(size: 22))
                                            .foregroundColor(icon == selectedIcon ? .white : Color(uiColor: .label))
                                            .frame(width: 44, height: 44)
                                            .background(
                                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                    .fill(icon == selectedIcon ? Color.blue : Color.clear)
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("选择图标")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    @Previewable @State var icon = "star.fill"
    return SFIconPicker(selectedIcon: $icon)
}
