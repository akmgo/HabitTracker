import SwiftUI
import SwiftData

struct HistoryView: View {
    var body: some View {
        NavigationStack {
            HistoryListView()
        }
    }
}

#Preview {
    HistoryView()
        .modelContainer(PreviewHelper.sampleContainer)
}
