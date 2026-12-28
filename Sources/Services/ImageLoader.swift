import UIKit

enum ImageLoader {
    private static let maxPixelSide: CGFloat = 4_096

    /// Decodes a picture, turns it upright and limits very large photos.
    static func cgImage(from data: Data) throws -> CGImage {
        guard let image = UIImage(data: data), let source = image.cgImage else {
            throw KoLensError.unreadableImage
        }
        let width = image.size.width * image.scale
        let height = image.size.height * image.scale
        let ratio = min(1, maxPixelSide / max(width, height))
        guard image.imageOrientation != .up || ratio < 1 else { return source }

        let size = CGSize(width: (width * ratio).rounded(), height: (height * ratio).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let upright = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        guard let result = upright.cgImage else { throw KoLensError.unreadableImage }
        return result
    }
}
