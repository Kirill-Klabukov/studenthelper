import Foundation
import UIKit

struct ReportGenerator {
    func generateMarkdown(from report: LectureReport) -> String {
        var lines: [String] = []
        lines.append("# \(report.title)")
        lines.append("")
        lines.append("## Summary")
        lines.append(report.summary)
        lines.append("")
        lines.append("## Key Concepts")
        report.keyConcepts.forEach { lines.append("- \($0)") }
        lines.append("")
        lines.append("## Definitions")
        report.definitions.forEach { lines.append("- \($0)") }
        lines.append("")
        lines.append("## Important Points")
        report.importantPoints.forEach { lines.append("- \($0)") }
        lines.append("")
        lines.append("## Exam Questions")
        report.examQuestions.forEach { lines.append("- \($0)") }
        lines.append("")
        lines.append("## Flashcards")
        report.flashcards.forEach { card in
            lines.append("- Q: \(card.question)")
            lines.append("  A: \(card.answer)")
        }
        return lines.joined(separator: "\n")
    }

    func writeMarkdownFile(report: LectureReport) throws -> URL {
        let markdown = generateMarkdown(from: report)
        let url = documentsDirectory().appendingPathComponent("\(safeFileName(report.title)).md")
        try markdown.data(using: .utf8)?.write(to: url)
        return url
    }

    func generatePDF(report: LectureReport) throws -> URL {
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 595, height: 842))
        let url = documentsDirectory().appendingPathComponent("\(safeFileName(report.title)).pdf")

        try renderer.writePDF(to: url) { context in
            context.beginPage()
            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 13)
            ]

            let content = generateMarkdown(from: report)
            content.draw(in: CGRect(x: 24, y: 24, width: 547, height: 794), withAttributes: attributes)
        }

        return url
    }

    private func documentsDirectory() -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
    }

    private func safeFileName(_ title: String) -> String {
        let cleaned = title.replacingOccurrences(of: "[^A-Za-z0-9_-]", with: "_", options: .regularExpression)
        return cleaned.isEmpty ? "LectureReport" : cleaned
    }
}
