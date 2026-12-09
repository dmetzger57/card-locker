import PDFKit
import UIKit

enum ImageProcessing {
    /// Longest side kept for a card image: plenty for reading fine print and barcodes.
    static let maxDimension: CGFloat = 2048

    /// Downscales to `maxDimension` and bakes in the EXIF orientation.
    static func prepared(_ image: UIImage) -> UIImage {
        let size = image.size
        let scale = min(1, maxDimension / max(size.width, size.height, 1))
        let target = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: target, format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: target))
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }

    /// Rotates a quarter turn clockwise (for cards scanned or photographed sideways).
    static func rotatedClockwise(_ image: UIImage) -> UIImage {
        let size = image.size
        let target = CGSize(width: size.height, height: size.width)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = image.scale
        format.opaque = true
        return UIGraphicsImageRenderer(size: target, format: format).image { context in
            let cg = context.cgContext
            cg.translateBy(x: target.width / 2, y: target.height / 2)
            cg.rotate(by: .pi / 2)
            image.draw(in: CGRect(x: -size.width / 2, y: -size.height / 2, width: size.width, height: size.height))
        }
    }

    /// Renders the first `limit` pages of a PDF as images, one card side per page, with the
    /// longest side at `maxDimension`. Returns nil for a file that isn't a PDF or is password-protected.
    static func pdfPages(_ data: Data, limit: Int) -> [UIImage]? {
        guard let document = PDFDocument(data: data), !document.isLocked else { return nil }
        return (0..<min(limit, document.pageCount)).compactMap { index in
            guard let page = document.page(at: index) else { return nil }
            // bounds(for:) ignores the page's rotation; thumbnail(of:for:) applies it.
            var size = page.bounds(for: .cropBox).size
            if page.rotation % 180 != 0 { size = CGSize(width: size.height, height: size.width) }
            let scale = maxDimension / max(size.width, size.height, 1)
            let target = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
            return page.thumbnail(of: target, for: .cropBox)
        }
    }

    static func jpegData(_ image: UIImage) -> Data? {
        image.jpegData(compressionQuality: 0.85)
    }
}
