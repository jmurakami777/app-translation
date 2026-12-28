import CoreGraphics
import Foundation

struct RGB: Equatable, Sendable {
    let red: Double
    let green: Double
    let blue: Double

    static let black = RGB(red: 0, green: 0, blue: 0)
    static let white = RGB(red: 1, green: 1, blue: 1)

    /// WCAG relative luminance.
    var luminance: Double {
        func linear(_ value: Double) -> Double {
            value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    func contrast(with other: RGB) -> Double {
        let values = [luminance, other.luminance].sorted()
        return (values[1] + 0.05) / (values[0] + 0.05)
    }
}

/// Raw RGBA pixels, first row at the top.
struct PixelGrid: Sendable {
    let width: Int
    let height: Int
    let bytes: [UInt8]

    init(width: Int, height: Int, bytes: [UInt8]) {
        precondition(bytes.count == width * height * 4)
        self.width = width
        self.height = height
        self.bytes = bytes
    }

    init?(_ image: CGImage) {
        let width = image.width
        let height = image.height
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        let isDrawn = bytes.withUnsafeMutableBytes { buffer in
            guard let space = CGColorSpace(name: CGColorSpace.sRGB),
                  let context = CGContext(
                      data: buffer.baseAddress, width: width, height: height,
                      bitsPerComponent: 8, bytesPerRow: width * 4, space: space,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                  ) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard isDrawn else { return nil }
        self.init(width: width, height: height, bytes: bytes)
    }
}

/// Finds the background and text colour of a label, so the translation blends in.
enum ColorSampler {
    private static let targetSamples = 4_000
    private static let minimumTextShare = 0.02
    private static let readableContrast = 3.0

    private struct Bin {
        var count = 0
        var red = 0
        var green = 0
        var blue = 0

        var color: RGB {
            let scale = Double(max(count, 1)) * 255
            return RGB(red: Double(red) / scale, green: Double(green) / scale, blue: Double(blue) / scale)
        }
    }

    static func colors(in grid: PixelGrid, around rect: CGRect) -> (background: RGB, text: RGB) {
        let bounds = CGRect(x: 0, y: 0, width: grid.width, height: grid.height)
        let area = rect.integral.intersection(bounds)
        guard !area.isNull, area.width >= 1, area.height >= 1 else { return (.white, .black) }

        let bins = histogram(of: grid, in: area)
        guard let background = bins.max(by: { $0.count < $1.count })?.color else { return (.white, .black) }

        let total = bins.map(\.count).reduce(0, +)
        let candidate = bins
            .filter { Double($0.count) >= Double(total) * minimumTextShare }
            .map(\.color)
            .max { $0.contrast(with: background) < $1.contrast(with: background) }

        if let candidate, candidate.contrast(with: background) >= readableContrast {
            return (background, candidate)
        }
        let isDark = RGB.white.contrast(with: background) > RGB.black.contrast(with: background)
        return (background, isDark ? .white : .black)
    }

    private static func histogram(of grid: PixelGrid, in area: CGRect) -> [Bin] {
        let step = max(1, Int((area.width * area.height / CGFloat(targetSamples)).squareRoot()))
        var bins: [Int: Bin] = [:]
        for y in stride(from: Int(area.minY), to: Int(area.maxY), by: step) {
            for x in stride(from: Int(area.minX), to: Int(area.maxX), by: step) {
                let offset = (y * grid.width + x) * 4
                let red = Int(grid.bytes[offset])
                let green = Int(grid.bytes[offset + 1])
                let blue = Int(grid.bytes[offset + 2])
                let key = (red >> 4) << 8 | (green >> 4) << 4 | (blue >> 4)
                var bin = bins[key] ?? Bin()
                bin.count += 1
                bin.red += red
                bin.green += green
                bin.blue += blue
                bins[key] = bin
            }
        }
        return Array(bins.values)
    }
}
