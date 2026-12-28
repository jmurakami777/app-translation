import CoreGraphics

/// One line of text found in a screenshot. Frames are in image pixels, origin top left.
struct TextLine: Equatable, Sendable {
    let text: String
    let frame: CGRect
}

/// One or more lines that are translated together.
struct TextBlock: Equatable, Sendable {
    let text: String
    let frame: CGRect
    let lineHeight: CGFloat
}

/// A block with its translation, ready to draw.
struct TranslatedBlock: Equatable, Sendable {
    let source: TextBlock
    let translation: String
    /// True when a number in the Korean text was not found in the translation.
    let needsNumberCheck: Bool
}
