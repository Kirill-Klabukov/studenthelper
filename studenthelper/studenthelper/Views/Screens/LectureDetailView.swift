import SwiftUI

struct LectureDetailView: View {
    @StateObject private var viewModel: LectureDetailViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showEditSheet = false
    @State private var showDeleteConfirmation = false
    @State private var animateProcessingButton = false

    let onDeleted: ((UUID) -> Void)?

    init(viewModel: LectureDetailViewModel, onDeleted: ((UUID) -> Void)? = nil) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.onDeleted = onDeleted
    }

    var body: some View {
        ZStack {
            AppBackgroundView()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    headerSection
                    audioSection

                    if viewModel.lecture.transcriptStatus == .notStarted {
                        startProcessingSection
                    } else if viewModel.lecture.transcriptStatus == .inProgress {
                        processingSection
                    }

                    if viewModel.lecture.transcriptStatus == .completed {
                        transcriptSection
                        summarySection
                        reportsSection
                    }
                }
                .padding(20)
            }
        }
        .navigationTitle("Lecture Details")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await viewModel.prepareAudio()
        }
        .sheet(isPresented: $showEditSheet) {
            EditLectureView(lecture: viewModel.lecture) { title, notes, language in
                await viewModel.saveLectureEdits(
                    title: title.isEmpty ? "Untitled Lecture" : title,
                    notes: notes,
                    language: language
                )
            }
        }
        .alert("Error", isPresented: .constant(viewModel.errorMessage != nil)) {
            Button("OK") {
                viewModel.errorMessage = nil
            }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .alert("Delete Lecture?", isPresented: $showDeleteConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                Task {
                    let deleted = await viewModel.deleteLecture()
                    if deleted {
                        onDeleted?(viewModel.lecture.id)
                        dismiss()
                    }
                }
            }
        } message: {
            Text("This will permanently remove audio, transcript, summary, and report data.")
        }
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(AppTheme.heroGradient)
                    .frame(width: 54, height: 54)
                    .overlay(
                        Image(systemName: "doc.text.fill")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.white)
                    )

                VStack(alignment: .leading) {
                    Text(viewModel.lecture.title.isEmpty ? "Untitled Lecture" : viewModel.lecture.title)
                        .font(.title2)
                        .fontWeight(.semibold)
                        .foregroundStyle(AppTheme.ink)

                    Text(viewModel.lecture.createdAt, style: .date)
                        .font(.caption)
                        .foregroundStyle(AppTheme.muted)
                }

                Spacer()
            }

            HStack {
                Label(TimeFormatting.clockString(from: viewModel.lecture.duration), systemImage: "clock")
                Spacer()
                Label(viewModel.lecture.language.displayName, systemImage: "globe")
            }
            .font(.subheadline)
            .foregroundStyle(AppTheme.muted)

            if !viewModel.lecture.notes.isEmpty {
                Text(viewModel.lecture.notes)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.ink)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.7), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            HStack(spacing: 12) {
                Button {
                    showEditSheet = true
                } label: {
                    Label("Edit", systemImage: "pencil")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(AppSecondaryButtonStyle())

                Button(role: .destructive) {
                    showDeleteConfirmation = true
                } label: {
                    Label("Delete", systemImage: "trash")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(AppSecondaryButtonStyle())
            }

            if shouldShowGenerateTitleButton {
                Button {
                    Task { await viewModel.generateTitleIfNeeded() }
                } label: {
                    HStack {
                        Image(systemName: "text.cursor")
                        Text(viewModel.isGeneratingTitle ? "Generating Title..." : "Generate Title")
                    }
                }
                .disabled(viewModel.isGeneratingTitle)
                .buttonStyle(AppPrimaryButtonStyle())
            }
        }
        .appCard()
    }

    private var audioSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Audio", systemImage: "waveform")
                .font(.headline)

            HStack(spacing: 12) {
                Button {
                    viewModel.togglePlayback()
                } label: {
                    Label(viewModel.isPlayingAudio ? "Pause" : "Play", systemImage: viewModel.isPlayingAudio ? "pause.fill" : "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(AppPrimaryButtonStyle())
            }

            Slider(
                value: Binding(
                    get: { viewModel.audioCurrentTime },
                    set: { viewModel.seek(to: $0) }
                ),
                in: 0...max(viewModel.audioDuration, 1)
            )

            HStack {
                Text(TimeFormatting.clockString(from: viewModel.audioCurrentTime))
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
                Text(TimeFormatting.clockString(from: viewModel.audioDuration))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .appCard()
    }

    private var startProcessingSection: some View {
        VStack(spacing: 16) {
            Text("This lecture hasn't been processed yet.")
                .font(.body)
                .foregroundStyle(AppTheme.muted)

            Button {
                Task {
                    await viewModel.startProcessing()
                }
            } label: {
                HStack(spacing: 10) {
                    if viewModel.isStartingProcessing {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "waveform.and.mic")
                    }

                    Text(viewModel.isStartingProcessing ? "Processing..." : "Start Transcription & Analysis")
                }
                .scaleEffect(animateProcessingButton ? 1.02 : 0.98)
                .opacity(animateProcessingButton ? 1.0 : 0.9)
                .animation(
                    viewModel.isStartingProcessing
                        ? .easeInOut(duration: 0.7).repeatForever(autoreverses: true)
                        : .easeOut(duration: 0.2),
                    value: animateProcessingButton
                )
            }
            .disabled(viewModel.isStartingProcessing)
            .onChange(of: viewModel.isStartingProcessing) { isStarting in
                animateProcessingButton = isStarting
            }
        }
        .appCard()
    }

    private var processingSection: some View {
        VStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Transcription")
                    .font(.headline)
                ProgressView(value: viewModel.transcriptionProgress)
                Text("\(Int(viewModel.transcriptionProgress * 100))%")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            if viewModel.transcriptionProgress >= 1.0 {
                VStack(alignment: .leading, spacing: 8) {
                    Text("AI Analysis")
                        .font(.headline)
                    ProgressView(value: viewModel.analysisProgress)
                    Text("\(Int(viewModel.analysisProgress * 100))%")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .appCard()
    }

    private var transcriptSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Transcript", systemImage: "text.quote")
                .font(.headline)

            ForEach(viewModel.formattedTranscript) { block in
                VStack(alignment: .leading, spacing: 8) {
                    Button {
                        viewModel.jumpToTimestamp(block.startTime)
                    } label: {
                        Text(TimeFormatting.clockString(from: block.startTime))
                            .font(.caption.weight(.bold))
                            .foregroundStyle(AppTheme.accent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(AppTheme.accent.opacity(0.12), in: Capsule())
                    }
                    .buttonStyle(.plain)

                    Text(block.text)
                        .font(.body)
                        .foregroundStyle(AppTheme.ink)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .appCard()
            }
        }
    }

    private var summarySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Lecture Summary", systemImage: "sparkles.rectangle.stack")
                    .font(.headline)
                Spacer()
                Button {
                    Task { await viewModel.generateSummary() }
                } label: {
                    if viewModel.isGeneratingSummary {
                        ProgressView()
                    } else {
                        Text("Generate Summary")
                    }
                }
                .buttonStyle(AppPrimaryButtonStyle())
                .disabled(viewModel.isGeneratingSummary)
            }

            if let summary = viewModel.lecture.summary {
                VStack(alignment: .leading, spacing: 10) {
                    Text(summary.summary)
                        .font(.body)

                    if !summary.keyConcepts.isEmpty {
                        sectionList(title: "Key Concepts", items: summary.keyConcepts)
                    }

                    if !summary.mainIdeas.isEmpty {
                        sectionList(title: "Main Ideas", items: summary.mainIdeas)
                    }

                    if !summary.keywords.isEmpty {
                        keywordWrap(summary.keywords)
                    }
                }
                .appCard()
            }
        }
    }

    private var reportsSection: some View {
        VStack(spacing: 16) {
            NavigationLink {
                TranscriptView(segments: viewModel.lecture.transcriptSegments)
            } label: {
                HStack {
                    Image(systemName: "doc.text")
                    Text("Open Transcript Screen")
                    Spacer()
                    Image(systemName: "chevron.right")
                }
                .appCard()
            }

            if let report = viewModel.lecture.report {
                NavigationLink {
                    ReportView(viewModel: ReportViewModel(report: report))
                } label: {
                    HStack {
                        Image(systemName: "chart.bar.doc.horizontal")
                        Text("View AI Report")
                        Spacer()
                        Image(systemName: "chevron.right")
                    }
                    .appCard()
                }

                NavigationLink {
                    StudyModeView(viewModel: StudyModeViewModel(flashcards: report.flashcards))
                } label: {
                    HStack {
                        Image(systemName: "rectangle.stack.fill")
                        Text("Study Mode")
                        Spacer()
                        Image(systemName: "chevron.right")
                    }
                    .appCard()
                }
            }
        }
    }

    private var shouldShowGenerateTitleButton: Bool {
        let current = viewModel.lecture.title.trimmingCharacters(in: .whitespacesAndNewlines)
        return current.isEmpty || current == "Untitled Lecture"
    }

    private func sectionList(title: String, items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline.weight(.semibold))
            ForEach(items, id: \.self) { item in
                Text("• \(item)")
                    .font(.subheadline)
            }
        }
    }

    private func keywordWrap(_ words: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Keywords")
                .font(.subheadline.weight(.semibold))

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 80), spacing: 8)], spacing: 8) {
                ForEach(words, id: \.self) { word in
                    Text(word)
                        .font(.caption)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(AppTheme.accent.opacity(0.12), in: Capsule())
                }
            }
        }
    }
}
