import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            TodayView()
                .tabItem { Label("今天", systemImage: "sun.max.fill") }
                .tag(0)

            HabitsView()
                .tabItem { Label("习惯", systemImage: "list.bullet") }
                .tag(1)

            HistoryView()
                .tabItem { Label("回顾", systemImage: "calendar") }
                .tag(2)
        }
        .tint(DesignSystem.AccentColor.mutedBlue.color)
        .task {
            SharingManager.shared.configure(
                modelContext: modelContext,
                userID: UserIdentity.shared.userID,
                displayName: UserIdentity.shared.displayName
            )
        }
        .onOpenURL { url in
            if url.scheme == "habittracker" {
                selectedTab = 0 // Switch to Today tab
            }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(PreviewHelper.sampleContainer)
}
