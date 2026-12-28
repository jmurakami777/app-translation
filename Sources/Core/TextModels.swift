import Foundation

/// How sure Vision is about a text.
enum Certainty: Comparable, Sendable {
    /// Hard to read and often nonsense.
    case doubtful
    /// Probably right, but a closer look can still improve it.
    case unsure
    case certain
}

/// One line of text found in a screenshot. Frames are in image pixels, origin top left.
struct TextLine: Equatable, Sendable {
    let text: String
    let frame: CGRect
    var certainty = Certainty.certain
    /// True when two looks at the line saw different amounts.
    var hasUnclearAmount = false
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
    /// True when one of the lines is doubtful.
    var isDoubtful = false
    /// True when two looks at one of the lines saw different amounts.
    var hasUnclearAmount = false
}

/// A block with its translation, ready to draw.
struct TranslatedBlock: Equatable, Sendable {
    let source: TextBlock
    let translation: String
    /// True when the text was hard to read, or a number in it was not found in the translation.
    let needsCheck: Bool
}
