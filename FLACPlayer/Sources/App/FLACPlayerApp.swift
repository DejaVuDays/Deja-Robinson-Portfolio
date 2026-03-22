import SwiftUI

@main
struct FLACPlayerApp: App {
    @StateObject private var library   = Library.shared
    @StateObject private var engine    = AudioEngine.shared
    @StateObject private var navState  = NavigationState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(library)
                .environmentObject(engine)
                .environmentObject(navState)
                .preferredColorScheme(.dark)
        }
    }
}
