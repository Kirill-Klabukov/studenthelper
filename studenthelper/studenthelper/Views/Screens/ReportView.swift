import SwiftUI

struct ReportView: View {
    @StateObject private var viewModel: ReportViewModel

    init(viewModel: ReportViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        ZStack {
            AppBackgroundView()

            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    summarySection
                    keyConceptsSection
                    definitionsSection
                    importantPointsSection
                    examQuestionsSection
                    keywordsSection

                    exportSection
                }
                .padding(20)
            }
        }
        .navigationTitle(viewModel.report.title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $viewModel.showShareSheet) {
            ShareSheet(items: viewModel.shareItems)
        }
        .alert("Error", isPresented: .constant(viewModel.errorMessage != nil)) {
            Button("OK") {
                viewModel.errorMessage = nil
            }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private var summarySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Summary")
                .font(.headline)
                .foregroundStyle(AppTheme.ink)

            Text(viewModel.report.summary)
                .font(.body)
                .foregroundStyle(AppTheme.muted)
        }
        .appCard()
    }

    private var keyConceptsSection: some View {
        sectionView(title: "Key Concepts", items: viewModel.report.keyConcepts)
    }

    private var definitionsSection: some View {
        sectionView(title: "Definitions", items: viewModel.report.definitions)
    }

    private var importantPointsSection: some View {
        sectionView(title: "Important Points", items: viewModel.report.importantPoints)
    }

    private var examQuestionsSection: some View {
        sectionView(title: "Exam Questions", items: viewModel.report.examQuestions)
    }

    private var keywordsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Keywords")
                .font(.headline)

            FlowLayout(spacing: 8) {
                ForEach(viewModel.report.keywords, id: \.self) { keyword in
                    Text(keyword)
                        .font(.caption)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(AppTheme.accent.opacity(0.16), in: Capsule())
                }
            }
        }
        .appCard()
    }

    private var exportSection: some View {
        VStack(spacing: 12) {
            Text("Export Options")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 12) {
                Button {
                    viewModel.exportAsMarkdown()
                } label: {
                    Label("Markdown", systemImage: "doc.text")
                }
                .buttonStyle(AppPrimaryButtonStyle())

                Button {
                    viewModel.exportAsPDF()
                } label: {
                    Label("PDF", systemImage: "doc.fill")
                }
                .buttonStyle(AppPrimaryButtonStyle())
            }

            Button {
                viewModel.copyToClipboard()
            } label: {
                Label("Copy to Clipboard", systemImage: "doc.on.clipboard")
            }
            .buttonStyle(AppSecondaryButtonStyle())
        }
        .padding(.top)
        .appCard()
    }

    private func sectionView(title: String, items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)

            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                HStack(alignment: .top, spacing: 8) {
                    Text("•")
                        .foregroundStyle(AppTheme.accent)
                    Text(item)
                        .font(.body)
                        .foregroundStyle(AppTheme.muted)
                }
            }
        }
        .appCard()
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = computeLayout(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let layout = computeLayout(proposal: proposal, subviews: subviews)
        for (index, position) in layout.positions.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y), proposal: .unspecified)
        }
    }

    private func computeLayout(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, positions: [CGPoint]) {
        let maxWidth = proposal.replacingUnspecifiedDimensions().width
        var positions: [CGPoint] = []
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX + size.width > maxWidth && currentX > 0 {
                currentX = 0
                currentY += rowHeight + spacing
                rowHeight = 0
            }
            positions.append(CGPoint(x: currentX, y: currentY))
            currentX += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }

        return (CGSize(width: maxWidth, height: currentY + rowHeight), positions)
    }
}
