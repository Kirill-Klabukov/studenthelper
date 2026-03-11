import SwiftUI

struct StudyModeView: View {
    @StateObject private var viewModel: StudyModeViewModel

    init(viewModel: StudyModeViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        ZStack {
            AppBackgroundView()

            VStack(spacing: 20) {
                if let card = viewModel.currentCard {
                    progressIndicator

                    flashcardView(card: card)

                    controlButtons
                } else {
                    emptyState
                }
            }
        }
        .padding()
        .navigationTitle("Study Mode")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    viewModel.shuffleCards()
                } label: {
                    Image(systemName: "shuffle")
                }
            }
        }
    }

    private var progressIndicator: some View {
        VStack(spacing: 4) {
            Text("\(viewModel.currentCardIndex + 1) / \(viewModel.flashcards.count)")
                .font(.caption)
                .foregroundStyle(AppTheme.muted)

            ProgressView(value: Double(viewModel.currentCardIndex + 1), total: Double(viewModel.flashcards.count))
                .tint(AppTheme.accent)
        }
    }

    private func flashcardView(card: Flashcard) -> some View {
        VStack(spacing: 24) {
            VStack(spacing: 16) {
                Text("Question")
                    .font(.caption)
                    .foregroundStyle(AppTheme.accent)
                    .textCase(.uppercase)

                Text(card.question)
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundStyle(AppTheme.ink)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .appCard()

            if viewModel.showAnswer {
                VStack(spacing: 16) {
                    Text("Answer")
                        .font(.caption)
                        .foregroundStyle(AppTheme.success)
                        .textCase(.uppercase)

                    Text(card.answer)
                        .font(.body)
                        .foregroundStyle(AppTheme.ink)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .appCard()
                .transition(.scale.combined(with: .opacity))
            }

            Button {
                withAnimation {
                    viewModel.toggleAnswer()
                }
            } label: {
                Text(viewModel.showAnswer ? "Hide Answer" : "Show Answer")
            }
            .buttonStyle(AppPrimaryButtonStyle())

            Button {
                viewModel.toggleImportant()
            } label: {
                Label(
                    card.isMarkedImportant ? "Marked Important" : "Mark Important",
                    systemImage: card.isMarkedImportant ? "star.fill" : "star"
                )
                .foregroundStyle(card.isMarkedImportant ? Color.yellow : AppTheme.muted)
            }
        }
    }

    private var controlButtons: some View {
        HStack(spacing: 40) {
            Button {
                viewModel.previousCard()
            } label: {
                Image(systemName: "chevron.left.circle.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(viewModel.currentCardIndex > 0 ? AppTheme.accent : AppTheme.muted)
            }
            .disabled(viewModel.currentCardIndex == 0)

            Button {
                viewModel.nextCard()
            } label: {
                Image(systemName: "chevron.right.circle.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(viewModel.currentCardIndex < viewModel.flashcards.count - 1 ? AppTheme.accent : AppTheme.muted)
            }
            .disabled(viewModel.currentCardIndex >= viewModel.flashcards.count - 1)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "rectangle.stack")
                .font(.system(size: 60))
                .foregroundStyle(AppTheme.muted)

            Text("No flashcards available")
                .font(.headline)
                .foregroundStyle(AppTheme.muted)
        }
        .appCard()
    }
}
