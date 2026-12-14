import SwiftUI

@main
struct SnapBoxApp: App {
    @StateObject private var store = ShortcutStore()
    @StateObject private var storeManager = StoreManager.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(storeManager)
                .tint(.orange)
        }
    }
}
