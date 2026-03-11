import SwiftUI

struct LectureListView: View {
    @StateObject private var viewModel: LectureListViewModel
    @EnvironmentObject private var appContainer: AppContainer
    @State private var showRecordingView = false
    @State private var lecturePendingDeletion: Lecture?

    init(viewModel: LectureListViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                AppBackgroundView()

                Group {
                    if viewModel.isLoading {
                        ProgressView("Loading lectures...")
                            .controlSize(.large)
                    } else if viewModel.lectures.isEmpty {
                        emptyState
                    } else {
                        lectureList
                    }
                }

                addLectureButton
            }
            .navigationTitle("LectureMind")
            .navigationBarTitleDisplayMode(.large)
            .sheet(isPresented: $showRecordingView) {
                Task { await viewModel.refreshLectures() }
            } content: {
                RecordingView(viewModel: appContainer.makeRecordingViewModel())
                    .environmentObject(appContainer)
            }
            .task {
                await viewModel.loadLecturesIfNeeded()
            }
            .alert("Error", isPresented: .constant(viewModel.errorMessage != nil)) {
                Button("OK") {
                    viewModel.errorMessage = nil
                }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 20) {
            Spacer()

            VStack(spacing: 18) {
                ZStack {
                    Circle()
                        .fill(AppTheme.heroGradient)
                        .frame(width: 92, height: 92)

                    Image(systemName: "waveform.badge.mic")
                        .font(.system(size: 36, weight: .semibold))
                        .foregroundStyle(.white)
                }

                Text("Build your lecture library")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(AppTheme.ink)

                Text("Record lectures, generate transcripts, and review AI study material from one workspace.")
                    .font(.body)
                    .foregroundStyle(AppTheme.muted)
                    .multilineTextAlignment(.center)
            }
            .appCard(padding: 28)
            .padding(.horizontal, 24)

            Button {
                showRecordingView = true
            } label: {
                Label("Record First Lecture", systemImage: "plus")
            }
            .buttonStyle(AppPrimaryButtonStyle())
            .padding(.horizontal, 24)

            Spacer()
        }
    }

    private var lectureList: some View {
        List {
            Section {
                headerCard
                    .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 16, trailing: 20))
                    .listRowBackground(Color.clear)

                ForEach(viewModel.lectures) { lecture in
                    NavigationLink {
                        LectureDetailView(
                            viewModel: appContainer.makeLectureDetailViewModel(lecture: lecture),
                            onDeleted: { deletedId in
                                viewModel.removeLectureLocally(id: deletedId)
                            }
                        )
                        .environmentObject(appContainer)
                    } label: {
                        LectureCard(lecture: lecture)
                            .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)
                    .listRowInsets(EdgeInsets(top: 6, leading: 20, bottom: 6, trailing: 20))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            lecturePendingDeletion = lecture
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .alert("Delete Lecture?", isPresented: Binding(
            get: { lecturePendingDeletion != nil },
            set: { presented in
                if !presented { lecturePendingDeletion = nil }
            }
        )) {
            Button("Cancel", role: .cancel) {
                lecturePendingDeletion = nil
            }
            Button("Delete", role: .destructive) {
                guard let lecture = lecturePendingDeletion else { return }
                Task {
                    await viewModel.deleteLecture(id: lecture.id)
                    lecturePendingDeletion = nil
                }
            }
        } message: {
            Text("This will permanently remove audio, transcript, and analysis data.")
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Study workspace")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.accent)
                .textCase(.uppercase)

            Text("Your lectures, transcripts, and AI notes stay organized in one place.")
                .font(.title3.weight(.semibold))
                .foregroundStyle(AppTheme.ink)

            Text("Recorded: \(viewModel.lectures.count)")
                .font(.subheadline)
                .foregroundStyle(AppTheme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard()
    }

    private var addLectureButton: some View {
        Button {
            showRecordingView = true
        } label: {
            Label("New Lecture", systemImage: "plus")
                .labelStyle(.iconOnly)
                .font(.title2.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 62, height: 62)
                .background(AppTheme.heroGradient, in: Circle())
                .shadow(color: AppTheme.accent.opacity(0.28), radius: 14, x: 0, y: 10)
        }
        .padding(.trailing, 22)
        .padding(.bottom, 18)
        .accessibilityLabel("New Lecture")
    }
}
