import SwiftUI

struct RecordingView: View {
    @StateObject private var viewModel: RecordingViewModel
    @Environment(\.dismiss) private var dismiss

    init(viewModel: RecordingViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [Color(red: 0.08, green: 0.11, blue: 0.19), Color(red: 0.05, green: 0.21, blue: 0.37)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                VStack(spacing: 28) {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Lecture language")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.7))

                        Picker("Lecture language", selection: $viewModel.selectedLanguage) {
                            ForEach(SupportedLanguage.allCases) { language in
                                Text(language.displayName).tag(language)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(.white)
                        .disabled(viewModel.isRecording)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)
                    .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                    VStack(spacing: 18) {
                        AppStatusBadge(
                            title: viewModel.isRecording ? (viewModel.isPaused ? "Paused" : "Recording") : "Ready",
                            tint: viewModel.isRecording ? AppTheme.danger : AppTheme.accentSecondary
                        )

                        Text(TimeFormatting.clockString(from: viewModel.elapsedTime))
                            .font(.system(size: 58, weight: .thin, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white)

                        if viewModel.isRecording {
                            WaveformView(samples: viewModel.waveformLevels)
                                .frame(height: 84)
                                .padding(.horizontal, 10)
                        } else {
                            Text("Start recording when you're ready. Processing and AI analysis will begin after the session is saved.")
                                .font(.body)
                                .foregroundStyle(.white.opacity(0.72))
                                .multilineTextAlignment(.center)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 30)
                    .padding(.horizontal, 22)
                    .background(Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 30, style: .continuous))

                    if viewModel.isRecording {
                        HStack(spacing: 16) {
                            Button {
                                if viewModel.isPaused {
                                    viewModel.resumeRecording()
                                } else {
                                    viewModel.pauseRecording()
                                }
                            } label: {
                                Label(viewModel.isPaused ? "Resume" : "Pause", systemImage: viewModel.isPaused ? "play.fill" : "pause.fill")
                            }
                            .buttonStyle(AppSecondaryButtonStyle())

                            Button {
                                Task {
                                    _ = await viewModel.stopRecording()
                                    dismiss()
                                }
                            } label: {
                                Label("Stop", systemImage: "stop.fill")
                            }
                            .buttonStyle(AppPrimaryButtonStyle())
                        }
                    } else {
                        Button {
                            Task {
                                await viewModel.checkPermissionsAndStart()
                            }
                        } label: {
                            Label("Start Recording", systemImage: "mic.fill")
                        }
                        .buttonStyle(AppPrimaryButtonStyle())
                    }

                    Spacer()
                }
                .padding(24)
            }
            .navigationTitle("Record Lecture")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        if viewModel.isRecording {
                            Task {
                                _ = await viewModel.stopRecording()
                            }
                        }
                        dismiss()
                    }
                }
            }
            .alert("Permission Denied", isPresented: $viewModel.permissionDenied) {
                Button("OK") {
                    dismiss()
                }
            } message: {
                Text("Microphone access is required to record lectures. Please enable it in Settings.")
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
}
