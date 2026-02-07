import Foundation
import PDFKit
import Vision
import AppKit

func render(page: PDFPage, scale: CGFloat) -> CGImage? {
    let rect = page.bounds(for: .mediaBox)
    let width = Int(rect.width * scale)
    let height = Int(rect.height * scale)

    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: max(1, width),
        pixelsHigh: max(1, height),
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else {
        return nil
    }

    rep.size = NSSize(width: rect.width, height: rect.height)

    let ctx = NSGraphicsContext(bitmapImageRep: rep)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = ctx

    guard let cg = ctx?.cgContext else {
        NSGraphicsContext.restoreGraphicsState()
        return nil
    }

    cg.setFillColor(NSColor.white.cgColor)
    cg.fill(CGRect(x: 0, y: 0, width: CGFloat(width), height: CGFloat(height)))

    cg.saveGState()
    cg.interpolationQuality = .high
    cg.translateBy(x: 0, y: CGFloat(height))
    cg.scaleBy(x: scale, y: -scale)
    page.draw(with: .mediaBox, to: cg)
    cg.restoreGState()

    NSGraphicsContext.restoreGraphicsState()
    return rep.cgImage
}

func ocr(cgImage: CGImage, languages: [String]) throws -> String {
    let request = VNRecognizeTextRequest()
    request.recognitionLevel = .accurate
    request.usesLanguageCorrection = true
    request.recognitionLanguages = languages

    let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
    try handler.perform([request])

    guard let results = request.results else { return "" }

    var lines: [String] = []
    lines.reserveCapacity(results.count)

    for obs in results {
        if let best = obs.topCandidates(1).first {
            let s = best.string.trimmingCharacters(in: .whitespacesAndNewlines)
            if !s.isEmpty { lines.append(s) }
        }
    }

    return lines.joined(separator: "\n")
}

let args = CommandLine.arguments
if args.count < 2 {
    fputs("Usage: ocr <pdf-path>\n", stderr)
    exit(2)
}

let pdfPath = args[1]
let url = URL(fileURLWithPath: pdfPath)

guard let doc = PDFDocument(url: url) else {
    fputs("Failed to open PDF: \(pdfPath)\n", stderr)
    exit(1)
}

let languages = ["ru-RU", "en-US"]

for i in 0..<doc.pageCount {
    guard let page = doc.page(at: i) else { continue }

    let rect = page.bounds(for: .mediaBox)
    let maxDim = max(rect.width, rect.height)
    let targetMax: CGFloat = 2000
    let scale = max(1.0, min(3.0, targetMax / maxDim))

    guard let cg = render(page: page, scale: scale) else { continue }

    let text = (try? ocr(cgImage: cg, languages: languages)) ?? ""
    print("\n===== PAGE \(i + 1) / \(doc.pageCount) =====\n")
    print(text)
}
