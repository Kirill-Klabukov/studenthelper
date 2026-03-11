import SwiftUI

struct TranscriptView: View {
    let segments: [TranscriptSegment]
    private let formatter = TranscriptFormatter()

    var body: some View {
        ZStack {
            AppBackgroundView()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(formatter.format(segments)) { block in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(TimeFormatting.clockString(from: block.startTime))
                                .font(.caption.weight(.bold))
                                .foregroundStyle(AppTheme.accent)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(AppTheme.accent.opacity(0.12), in: Capsule())

                            Text(block.text)
                                .font(.body)
                                .foregroundStyle(AppTheme.ink)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .appCard()
                    }
                }
                .padding(20)
            }
        }
        .navigationTitle("Transcript")
        .navigationBarTitleDisplayMode(.inline)
    }
}
