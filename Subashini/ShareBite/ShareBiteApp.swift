import SwiftUI

@main
struct ShareBiteApp: App {
    @StateObject private var store = ShareBiteStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
        }
    }
}
