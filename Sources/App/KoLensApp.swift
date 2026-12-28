import SwiftUI

@main
struct KoLensApp: App {
    var body: some Scene {
        WindowGroup {
            HomeView(model: .shared)
        }
    }
}
