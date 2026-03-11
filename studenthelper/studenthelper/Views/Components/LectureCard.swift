import SwiftUI

struct LectureCard: View {
    let lecture: Lecture

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(AppTheme.heroGradient)
                        .frame(width: 52, height: 52)

                    Image(systemName: statusIcon)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(lecture.title.isEmpty ? "Untitled Lecture" : lecture.title)
                        .font(.headline)
                        .foregroundStyle(AppTheme.ink)
                        .lineLimit(2)

                    Text(lecture.createdAt.formatted(date: .abbreviated, time: .omitted))
                        .font(.caption)
                        .foregroundStyle(AppTheme.muted)
                }

                Spacer()

                AppStatusBadge(title: statusText, tint: statusColor)
            }

            HStack(spacing: 10) {
                metaChip(title: TimeFormatting.clockString(from: lecture.duration), systemImage: "clock")
                metaChip(title: lecture.language.displayName, systemImage: "globe")
            }
        }
        .appCard()
    }

    private func metaChip(title: String, systemImage: String) -> some View {
        Label(title, systemImage: systemImage)
            .font(.caption.weight(.medium))
            .foregroundStyle(AppTheme.muted)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(Color.white.opacity(0.8), in: Capsule())
    }

    private var statusIcon: String {
        if lecture.analysisStatus == .completed {
            return "checkmark.circle.fill"
        } else if lecture.transcriptStatus == .completed {
            return "doc.text.fill"
        } else if lecture.transcriptStatus == .inProgress {
            return "arrow.triangle.2.circlepath"
        }
        return "waveform"
    }

    private var statusColor: Color {
        if lecture.analysisStatus == .completed {
            return AppTheme.success
        } else if lecture.transcriptStatus == .completed {
            return AppTheme.accent
        } else if lecture.transcriptStatus == .inProgress {
            return AppTheme.warning
        }
        return AppTheme.muted
    }

    private var statusText: String {
        if lecture.analysisStatus == .completed {
            return "Ready"
        }
        if lecture.transcriptStatus == .completed {
            return "Transcript"
        }
        if lecture.transcriptStatus == .inProgress {
            return "Processing"
        }
        return "Draft"
    }
}
