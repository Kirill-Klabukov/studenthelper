import SwiftUI

struct WaveformView: View {
    let samples: [Float]

    var body: some View {
        HStack(alignment: .center, spacing: 2) {
            ForEach(Array(samples.enumerated()), id: \.offset) { _, sample in
                RoundedRectangle(cornerRadius: 2)
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.92), AppTheme.accentSecondary.opacity(0.9)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 3, height: normalizedHeight(for: sample))
            }
        }
        .frame(maxHeight: 60)
    }

    private func normalizedHeight(for sample: Float) -> CGFloat {
        let clamped = max(-60, min(0, sample))
        let normalized = (clamped + 60) / 60.0
        return CGFloat(normalized) * 60
    }
}
