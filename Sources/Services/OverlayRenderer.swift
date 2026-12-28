import UIKit

/// Draws the English text over the original text in the screenshot.
struct OverlayRenderer {
    private static let startSizeRatio: CGFloat = 0.8
    private static let smallestSizeRatio: CGFloat = 0.42
    private static let sizeSteps = 12
    /// In widths of the font. Two translations side by side must not look like one.
    private static let gapBetweenLabels: CGFloat = 0.35

    private struct Label {
        let text: NSAttributedString
        let textFrame: CGRect
        let patch: CGRect
        let background: UIColor
        let isShortened: Bool
        let needsCheck: Bool
    }

    struct Output {
        let image: UIImage
        /// Translations that did not fit and end with "...".
        let shortenedCount: Int
    }

    /// Orange frames mark everything the user has to compare with the original screen:
    /// doubtful numbers, shortened translations and text without a translation.
    /// `allLines` holds every text on screen, so labels do not grow over each other.
    func render(
        _ blocks: [TranslatedBlock], untranslated: [CGRect], on image: CGImage, allLines: [CGRect]
    ) throws -> Output {
        guard let grid = PixelGrid(image) else { throw KoLensError.unreadableImage }
        let canvas = CGSize(width: image.width, height: image.height)
        let growing = blocks.map(\.source.frame)
        let fixed = allLines.filter { line in !growing.contains { Self.contains($0, line) } }
        let labels = blocks.map { makeLabel($0, fixed: fixed, growing: growing, canvas: canvas, grid: grid) }

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let result = UIGraphicsImageRenderer(size: canvas, format: format).image { _ in
            UIImage(cgImage: image).draw(in: CGRect(origin: .zero, size: canvas))
            // All patches first, so no patch can cover a finished translation.
            labels.forEach(drawPatch)
            labels.forEach { label in
                label.text.draw(
                    with: label.textFrame,
                    options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine], context: nil
                )
            }
            untranslated.forEach { frame in
                Self.strokeWarning(UIBezierPath(rect: frame.insetBy(dx: -4, dy: -4)), height: frame.height)
            }
        }
        return Output(image: result, shortenedCount: labels.filter(\.isShortened).count)
    }

    private static func contains(_ block: CGRect, _ line: CGRect) -> Bool {
        block.contains(CGPoint(x: line.midX, y: line.midY))
    }

    private static func strokeWarning(_ path: UIBezierPath, height: CGFloat) {
        UIColor.systemOrange.setStroke()
        path.lineWidth = max(2, height * 0.05)
        path.stroke()
    }

    private func drawPatch(_ label: Label) {
        let path = UIBezierPath(roundedRect: label.patch, cornerRadius: label.patch.height * 0.12)
        label.background.setFill()
        path.fill()
        if label.needsCheck {
            Self.strokeWarning(path, height: label.patch.height)
        }
    }

    private func makeLabel(
        _ block: TranslatedBlock, fixed: [CGRect], growing: [CGRect], canvas: CGSize, grid: PixelGrid
    ) -> Label {
        let source = block.source
        let others = growing.filter { $0 != source.frame }
        let colors = ColorSampler.colors(in: grid, around: source.frame)
        let plainArea = PlainArea.span(
            beside: source.frame, lineHeight: source.lineHeight, background: colors.background, in: grid
        )
        func fitted(within area: ClosedRange<CGFloat>?) -> Label {
            let slot = OverlayLayout.slot(
                for: source, avoiding: fixed, sharingWith: others, within: area, in: canvas
            )
            return makeLabel(block, in: slot, background: colors.background, textColor: colors.text)
        }
        let label = fitted(within: plainArea)
        guard label.isShortened, plainArea != nil else { return label }
        // The whole text over the edge of a button is better than a shortened one inside.
        let wider = fitted(within: nil)
        return wider.isShortened ? label : wider
    }

    private func makeLabel(
        _ block: TranslatedBlock, in slot: OverlayLayout.Slot, background: RGB, textColor: RGB
    ) -> Label {
        let source = block.source
        let largest = source.lineHeight * Self.startSizeRatio
        let smallest = source.lineHeight * Self.smallestSizeRatio
        let step = (largest - smallest) / CGFloat(Self.sizeSteps)
        let sizes = (0...Self.sizeSteps).map { smallest + step * CGFloat($0) }
        let color = UIColor(textColor)

        func styled(_ size: CGFloat) -> NSAttributedString {
            Self.attributed(block.translation, size: size, color: color, isCentred: slot.isCentred)
        }
        let size = OverlayLayout.largestFitting(sizes) { size in
            let width = slot.frame.width - size * Self.gapBetweenLabels
            return Self.height(of: styled(size), width: width) <= slot.frame.height
                && Self.longestWordWidth(block.translation, size: size) <= width
        } ?? smallest

        let text = styled(size)
        let measured = text.boundingRect(
            with: CGSize(width: slot.frame.width, height: .greatestFiniteMagnitude),
            options: .usesLineFragmentOrigin, context: nil
        )
        let isShortened = ceil(measured.height) > slot.frame.height
        let height = min(ceil(measured.height), slot.frame.height)
        // Short text stays centred on the original line; long text uses the extra room below.
        let top = max(slot.frame.minY, min(source.frame.midY - height / 2, slot.frame.maxY - height))
        let textFrame = CGRect(x: slot.frame.minX, y: top, width: slot.frame.width, height: height)

        let inkWidth = min(ceil(measured.width), slot.frame.width)
        let inkX = slot.isCentred ? textFrame.midX - inkWidth / 2 : textFrame.minX
        let ink = CGRect(x: inkX, y: top, width: inkWidth, height: height)
        let padding = source.lineHeight * 0.1
        return Label(
            text: text, textFrame: textFrame,
            patch: ink.union(source.frame).insetBy(dx: -padding, dy: -padding),
            background: UIColor(background), isShortened: isShortened,
            needsCheck: block.needsCheck || isShortened
        )
    }

    private static func attributed(
        _ text: String, size: CGFloat, color: UIColor, isCentred: Bool
    ) -> NSAttributedString {
        let style = NSMutableParagraphStyle()
        style.alignment = isCentred ? .center : .left
        style.lineBreakMode = .byWordWrapping
        style.lineHeightMultiple = 0.92
        return NSAttributedString(string: text, attributes: [
            .font: UIFont.systemFont(ofSize: size, weight: .medium),
            .foregroundColor: color,
            .paragraphStyle: style,
        ])
    }

    private static func height(of text: NSAttributedString, width: CGFloat) -> CGFloat {
        ceil(text.boundingRect(
            with: CGSize(width: width, height: .greatestFiniteMagnitude),
            options: .usesLineFragmentOrigin, context: nil
        ).height)
    }

    private static func longestWordWidth(_ text: String, size: CGFloat) -> CGFloat {
        let font = UIFont.systemFont(ofSize: size, weight: .medium)
        return text.split(separator: " ")
            .map { ceil((String($0) as NSString).size(withAttributes: [.font: font]).width) }
            .max() ?? 0
    }
}

private extension UIColor {
    convenience init(_ color: RGB) {
        self.init(red: color.red, green: color.green, blue: color.blue, alpha: 1)
    }
}
