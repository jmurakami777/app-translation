import Foundation

/// One line of text found in a screenshot. Frames are in image pixels, origin top left.
struct TextLine: Equatable, Sendable {
    let text: String
    let frame: CGRect
}

/// One or more lines that are translated together.
struct TextBlock: Equatable, Sendable {
    enum Alignment: Sendable {
        case leading
        case centred
    }

    let text: String
    let frame: CGRect
    let lineHeight: CGFloat
    /// Known only when the block has several lines of different width.
    var alignment: Alignment?
}

/// A block with its translation, ready to draw.
struct TranslatedBlock: Equatable, Sendable {
    let source: TextBlock
    let translation: String
    /// True when a number in the Korean text was not found in the translation.
    let needsNumberCheck: Bool
}
