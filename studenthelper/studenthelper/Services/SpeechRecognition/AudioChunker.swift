import AVFoundation
import Foundation

struct AudioChunker {
    let chunkDuration: TimeInterval = 12 * 60

    func createChunks(from sourceURL: URL) async throws -> [AudioChunk] {
        let asset = AVURLAsset(url: sourceURL)
        let duration = try await asset.load(.duration).seconds
        guard duration > 0 else { return [] }

        if duration <= chunkDuration {
            return [AudioChunk(url: sourceURL, startOffset: 0)]
        }

        var chunks: [AudioChunk] = []
        var offset: TimeInterval = 0
        let docs = sourceURL.deletingLastPathComponent()

        while offset < duration {
            let thisDuration = min(chunkDuration, duration - offset)
            let outputURL = docs.appendingPathComponent("chunk_\(Int(offset))_\(UUID().uuidString).m4a")
            try await exportChunk(
                sourceURL: sourceURL,
                outputURL: outputURL,
                start: offset,
                duration: thisDuration
            )
            chunks.append(AudioChunk(url: outputURL, startOffset: offset))
            offset += thisDuration
        }

        return chunks
    }

    private func exportChunk(
        sourceURL: URL,
        outputURL: URL,
        start: TimeInterval,
        duration: TimeInterval
    ) async throws {
        let asset = AVAsset(url: sourceURL)
        guard let exporter = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetAppleM4A) else {
            throw NSError(domain: "AudioChunker", code: 1, userInfo: [NSLocalizedDescriptionKey: "Cannot create AVAssetExportSession"])
        }

        exporter.outputURL = outputURL
        exporter.outputFileType = .m4a
        exporter.timeRange = CMTimeRange(
            start: CMTime(seconds: start, preferredTimescale: 600),
            duration: CMTime(seconds: duration, preferredTimescale: 600)
        )

        try await withCheckedThrowingContinuation { continuation in
            exporter.exportAsynchronously {
                switch exporter.status {
                case .completed:
                    continuation.resume()
                case .failed:
                    continuation.resume(throwing: exporter.error ?? NSError(domain: "AudioChunker", code: 2))
                case .cancelled:
                    continuation.resume(throwing: NSError(domain: "AudioChunker", code: 3, userInfo: [NSLocalizedDescriptionKey: "Export cancelled"]))
                default:
                    continuation.resume(throwing: NSError(domain: "AudioChunker", code: 4, userInfo: [NSLocalizedDescriptionKey: "Unknown export status"]))
                }
            }
        }
    }
}
