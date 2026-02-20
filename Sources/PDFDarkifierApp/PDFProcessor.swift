import Foundation
import PDFKit
import CoreImage
import CoreGraphics

enum PDFDarkifierError: LocalizedError {
    case failedToOpenPDF(URL)
    case failedToCreateBitmap
    case failedToCreateImage
    case failedToCreatePDFContext(URL)

    var errorDescription: String? {
        switch self {
        case let .failedToOpenPDF(url):
            return "Could not open PDF: \(url.path)"
        case .failedToCreateBitmap:
            return "Could not render page into bitmap."
        case .failedToCreateImage:
            return "Could not create processed image."
        case let .failedToCreatePDFContext(url):
            return "Could not create output PDF at: \(url.path)"
        }
    }
}

final class PDFProcessor {
    private let ciContext = CIContext(options: [
        .cacheIntermediates: false,
        .priorityRequestLow: false
    ])

    func makeDarkModePDF(
        inputURL: URL,
        outputURL: URL,
        contrast: Float,
        renderDPI: CGFloat,
        progress: @escaping (_ pageIndex: Int, _ totalPages: Int) -> Void
    ) throws {
        guard let document = PDFDocument(url: inputURL) else {
            throw PDFDarkifierError.failedToOpenPDF(inputURL)
        }

        var firstPageBounds = CGRect(x: 0, y: 0, width: 612, height: 792)
        if let firstPage = document.page(at: 0) {
            firstPageBounds = firstPage.bounds(for: .mediaBox)
        }

        var mediaBox = firstPageBounds
        guard let pdfContext = CGContext(outputURL as CFURL, mediaBox: &mediaBox, nil) else {
            throw PDFDarkifierError.failedToCreatePDFContext(outputURL)
        }

        let totalPages = document.pageCount
        let scale = max(1.0, renderDPI / 72.0)

        for pageNumber in 0..<totalPages {
            guard let page = document.page(at: pageNumber) else { continue }
            let pageBounds = page.bounds(for: .mediaBox)
            let pixelWidth = max(1, Int((pageBounds.width * scale).rounded()))
            let pixelHeight = max(1, Int((pageBounds.height * scale).rounded()))

            guard let bitmapContext = CGContext(
                data: nil,
                width: pixelWidth,
                height: pixelHeight,
                bitsPerComponent: 8,
                bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else {
                throw PDFDarkifierError.failedToCreateBitmap
            }

            bitmapContext.interpolationQuality = .high
            bitmapContext.setFillColor(CGColor(gray: 1.0, alpha: 1.0))
            bitmapContext.fill(CGRect(x: 0, y: 0, width: pixelWidth, height: pixelHeight))

            bitmapContext.scaleBy(x: scale, y: scale)
            page.draw(with: .mediaBox, to: bitmapContext)

            guard let renderedImage = bitmapContext.makeImage() else {
                throw PDFDarkifierError.failedToCreateImage
            }

            let processed = try processImage(renderedImage, contrast: contrast)

            let outputBox = pageBounds
            pdfContext.beginPDFPage([kCGPDFContextMediaBox as String: outputBox] as CFDictionary)
            pdfContext.draw(processed, in: pageBounds)
            pdfContext.endPDFPage()

            progress(pageNumber + 1, totalPages)
        }

        pdfContext.closePDF()
    }

    private func processImage(_ image: CGImage, contrast: Float) throws -> CGImage {
        let source = CIImage(cgImage: image)

        guard let grayscale = CIFilter(
            name: "CIColorControls",
            parameters: [
                kCIInputImageKey: source,
                kCIInputSaturationKey: 0.0,
                kCIInputContrastKey: contrast,
                kCIInputBrightnessKey: 0.0
            ]
        )?.outputImage else {
            throw PDFDarkifierError.failedToCreateImage
        }

        guard let inverted = CIFilter(
            name: "CIColorInvert",
            parameters: [kCIInputImageKey: grayscale]
        )?.outputImage else {
            throw PDFDarkifierError.failedToCreateImage
        }

        let extent = CGRect(origin: .zero, size: CGSize(width: image.width, height: image.height))
        guard let outputImage = ciContext.createCGImage(inverted, from: extent) else {
            throw PDFDarkifierError.failedToCreateImage
        }

        return outputImage
    }
}
