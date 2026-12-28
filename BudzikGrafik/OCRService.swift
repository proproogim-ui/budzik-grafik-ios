import Foundation
import UIKit
import Vision

/// Rozpoznawanie tekstu ze zdjęcia grafiku na urządzeniu (Vision).
/// Zdjęcie nigdzie nie jest wysyłane.
enum OCRService {
    static func recognizeLines(in image: UIImage) async throws -> [String] {
        guard let cgImage = image.cgImage else { return [] }
        let orientation = CGImagePropertyOrientation(image.imageOrientation)

        return try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                let observations = (request.results as? [VNRecognizedTextObservation]) ?? []
                continuation.resume(returning: Self.groupIntoRows(observations))
            }
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["pl-PL", "en-US"]
            request.usesLanguageCorrection = true

            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation)
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    try handler.perform([request])
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    /// Łączy fragmenty tekstu w wiersze tabeli: grupuje po wysokości,
    /// w wierszu sortuje od lewej do prawej.
    private static func groupIntoRows(_ observations: [VNRecognizedTextObservation]) -> [String] {
        struct Fragment {
            var text: String
            var midY: CGFloat
            var minX: CGFloat
        }

        let fragments: [Fragment] = observations.compactMap { observation in
            guard let candidate = observation.topCandidates(1).first else { return nil }
            return Fragment(
                text: candidate.string,
                midY: observation.boundingBox.midY,
                minX: observation.boundingBox.minX
            )
        }
        .sorted { $0.midY > $1.midY }

        var rows: [[Fragment]] = []
        for fragment in fragments {
            if let index = rows.firstIndex(where: { row in
                guard let first = row.first else { return false }
                return abs(first.midY - fragment.midY) < 0.012
            }) {
                rows[index].append(fragment)
            } else {
                rows.append([fragment])
            }
        }

        return rows.map { row in
            row.sorted { $0.minX < $1.minX }
                .map(\.text)
                .joined(separator: " ")
        }
    }
}
