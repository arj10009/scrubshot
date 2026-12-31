import SwiftUI

@main
struct ScrubShotApp: App {
    var body: some Scene {
        WindowGroup {
            HomeView().tint(Theme.accent)
        }
    }
}

enum Theme {
    static let accent = Color(red: 0.80, green: 0.36, blue: 0.10)
}
