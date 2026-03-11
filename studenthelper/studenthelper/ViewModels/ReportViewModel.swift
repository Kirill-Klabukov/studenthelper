import Combine
import Foundation
import UIKit

@MainActor
final class ReportViewModel: ObservableObject {
    @Published var report: LectureReport
    @Published var showShareSheet = false
    @Published var shareItems: [Any] = []
    @Published var errorMessage: String?

    private let generator = ReportGenerator()

    init(report: LectureReport) {
        self.report = report
    }

    func exportAsMarkdown() {
        do {
            let url = try generator.writeMarkdownFile(report: report)
            shareItems = [url]
            showShareSheet = true
        } catch {
            errorMessage = "Failed to export Markdown: \(error.localizedDescription)"
        }
    }

    func exportAsPDF() {
        do {
            let url = try generator.generatePDF(report: report)
            shareItems = [url]
            showShareSheet = true
        } catch {
            errorMessage = "Failed to export PDF: \(error.localizedDescription)"
        }
    }

    func copyToClipboard() {
        let markdown = generator.generateMarkdown(from: report)
        UIPasteboard.general.string = markdown
    }

    func shareDirectly() {
        let markdown = generator.generateMarkdown(from: report)
        shareItems = [markdown]
        showShareSheet = true
    }
}
