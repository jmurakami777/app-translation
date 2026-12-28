import SwiftUI

struct SetupSection: View {
    private static let steps = [
        "Open the Shortcuts app and tap + to make a new shortcut.",
        "Add the action \"Take Screenshot\".",
        "Add the action \"Translate Screen\" from KoLens.",
        "Add the action \"Quick Look\". Name the shortcut \"Translate\".",
        "Open Settings > Accessibility > Touch > Back Tap > Double Tap and choose \"Translate\".",
        "Open any Korean, Japanese or Chinese app and double-tap the back of the iPhone.",
    ]

    var body: some View {
        Section {
            ForEach(Array(Self.steps.enumerated()), id: \.offset) { index, step in
                Label {
                    Text(step)
                } icon: {
                    Image(systemName: "\(index + 1).circle.fill")
                }
            }
            Link(destination: URL(string: "shortcuts://create-shortcut")!) {
                Label("Open Shortcuts", systemImage: "arrow.up.forward.app")
            }
        } header: {
            Text("Double tap to translate")
        } footer: {
            Text("If Quick Look does not suit you, replace steps 3 and 4 with \"Open Screen in KoLens\".")
        }
    }
}
