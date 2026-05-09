import SwiftUI

struct ColorCirclePicker: View {
    @Binding var selectedColor: String

    private let presetColors: [String] = [
        "#5C7CFA", "#40C057", "#F783AC", "#7950F2",
        "#82C91E", "#38D9A9", "#FCC419", "#FF8787",
    ]

    var body: some View {
        HStack(spacing: 12) {
            ForEach(presetColors, id: \.self) { hex in
                Button {
                    let generator = UISelectionFeedbackGenerator()
                    generator.selectionChanged()
                    selectedColor = hex
                } label: {
                    ZStack {
                        Circle()
                            .fill(Color(hex: hex))
                            .frame(width: 32, height: 32)

                        if selectedColor == hex {
                            Circle()
                                .strokeBorder(.white, lineWidth: 3)
                                .frame(width: 32, height: 32)

                            Image(systemName: "checkmark")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.white)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }
}

#Preview {
    @Previewable @State var selected = "#4DABF7"
    return ColorCirclePicker(selectedColor: $selected)
        .padding()
}
