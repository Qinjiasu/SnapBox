import SwiftUI

@main
struct SnapBoxApp: App {
    @StateObject private var store = ShortcutStore()
    @StateObject private var storeManager = StoreManager.shared
    @StateObject private var appearance = AppearanceStore.shared
    @StateObject private var privacy = PrivacyLockStore.shared
    @StateObject private var library: OfflineLibraryStore
    @StateObject private var downloads: DownloadManager

    @Environment(\.scenePhase) private var scenePhase

    init() {
        let libraryStore = OfflineLibraryStore()
        _library = StateObject(wrappedValue: libraryStore)
        _downloads = StateObject(wrappedValue: DownloadManager(library: libraryStore))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(storeManager)
                .environmentObject(appearance)
                .environmentObject(privacy)
                .environmentObject(library)
                .environmentObject(downloads)
                .preferredColorScheme(appearance.colorScheme)
                .tint(.orange)
                .onChange(of: scenePhase) { _, newPhase in
                    privacy.handleScenePhase(newPhase)
                }
        }
    }
}
