import CoreTransferable
import UIKit
import Vision

/// A piece of text in the screenshot that can be hidden or shown.
struct Region: Identifiable {
    let id = UUID()
    /// Shared by the parts of one detail that wraps over two lines.
    let detail: String
    let text: String
    /// Set when it was recognised as a personal detail.
    let kind: SensitiveKind?
    /// Position as a fraction of the image, measured from the top left.
    let frame: CGRect
    var isHidden: Bool
}

/// A screenshot, the text found in it, and what is hidden. Lives in memory
/// only; nothing is saved or uploaded.
struct Shot {
    let image: UIImage
    var lines: [[Region]]

    var regions: [Region] { lines.flatMap { $0 } }
    var hiddenCount: Int { Set(regions.filter(\.isHidden).map(\.detail)).count }

    /// Hides or shows a whole detail, including any part on the next line.
    mutating func toggle(_ region: Region) {
        for line in lines.indices {
            for index in lines[line].indices where lines[line][index].detail == region.detail {
                lines[line][index].isHidden = !region.isHidden
            }
        }
    }

    // MARK: - Output

    /// The text with each hidden part replaced by what it was, such as "[name]".
    var safeText: String {
        lines.map { line in
            line.map { $0.isHidden ? $0.kind?.token ?? "[hidden]" : $0.text }.joined(separator: " ")
        }.joined(separator: "\n")
    }

    /// A new image with the hidden parts painted over. The covered pixels and
    /// the original's metadata aren't in the result, so neither can be recovered.
    func safePNG() -> Data {
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: image.size, format: format).pngData { context in
            image.draw(at: .zero)
            UIColor.black.setFill()
            for region in regions where region.isHidden {
                context.fill(CGRect(x: region.frame.minX * image.size.width,
                                    y: region.frame.minY * image.size.height,
                                    width: region.frame.width * image.size.width,
                                    height: region.frame.height * image.size.height))
            }
        }
    }
}

// MARK: - Reading

extension Shot {
    enum ReadError: LocalizedError {
        case unreadable

        var errorDescription: String? { "Couldn't open that image. Try another one." }
    }

    static func read(_ original: UIImage) async throws -> Shot {
        try await Task.detached(priority: .userInitiated) {
            let image = upright(original)
            guard let cgImage = image.cgImage else { throw ReadError.unreadable }
            let request = VNRecognizeTextRequest()
            // Correction would "fix" unusual names and numbers.
            request.usesLanguageCorrection = false
            try VNImageRequestHandler(cgImage: cgImage).perform([request])
            let lines = (request.results ?? [])
                .sorted { $0.boundingBox.maxY > $1.boundingBox.maxY }
                .compactMap { $0.topCandidates(1).first }
            return Shot(image: image, lines: regions(in: lines))
        }.value
    }

    /// Searches the whole text at once, so a detail that wraps onto the next
    /// line is still found, then maps each match back to words on the image.
    private static func regions(in lines: [VNRecognizedText]) -> [[Region]] {
        let text = lines.map(\.string).joined(separator: "\n")
        let matches = SensitiveFinder.find(in: text)
        var lineStart = 0

        return lines.map { line in
            defer { lineStart += line.string.count + 1 }
            var pieces: [(range: Range<String.Index>, match: Int?)] = []

            for word in line.string.split(separator: " ") {
                let from = lineStart + line.string.distance(from: line.string.startIndex, to: word.startIndex)
                let start = text.index(text.startIndex, offsetBy: from)
                let end = text.index(start, offsetBy: word.count)
                let match = matches.firstIndex { $0.range.overlaps(start..<end) }
                if let match, let last = pieces.last, last.match == match {
                    pieces[pieces.count - 1].range = last.range.lowerBound..<word.endIndex
                } else {
                    pieces.append((word.startIndex..<word.endIndex, match))
                }
            }

            return pieces.compactMap { piece in
                guard let box = try? line.boundingBox(for: piece.range)?.boundingBox else { return nil }
                let flipped = CGRect(x: box.minX, y: 1 - box.maxY, width: box.width, height: box.height)
                return Region(detail: piece.match.map { "match \($0)" } ?? UUID().uuidString,
                              text: String(line.string[piece.range]),
                              kind: piece.match.map { matches[$0].kind },
                              frame: flipped.insetBy(dx: -0.006, dy: -box.height * 0.12),
                              isHidden: piece.match != nil)
            }
        }
    }

    /// Photos can carry a rotation flag; drawing applies it to the pixels.
    private static func upright(_ image: UIImage) -> UIImage {
        guard image.imageOrientation != .up || image.scale != 1 else { return image }
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let size = CGSize(width: image.size.width * image.scale, height: image.size.height * image.scale)
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }
}

/// Renders the safe image only when it is actually shared.
struct SafeImage: Transferable {
    let shot: Shot

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { $0.shot.safePNG() }
            .suggestedFileName("ScrubShot.png")
    }
}
