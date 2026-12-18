import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: ShortcutStore
    @EnvironmentObject private var storeManager: StoreManager
    @EnvironmentObject private var privacy: PrivacyLockStore

    @State private var selection: AppTab = .box

    var body: some View {
        TabView(selection: $selection) {
            HomeView()
                .tabItem { Label(L10n.t("我的盒子"), systemImage: "square.grid.2x2.fill") }
                .tag(AppTab.box)

            MediaLibraryView()
                .tabItem { Label(L10n.t("离线库"), systemImage: "arrow.down.circle.fill") }
                .tag(AppTab.library)

            GuideView()
                .tabItem { Label(L10n.t("桌面图标"), systemImage: "plus.app.fill") }
                .tag(AppTab.guide)

            SettingsView()
                .tabItem { Label(L10n.t("设置"), systemImage: "gearshape.fill") }
                .tag(AppTab.settings)
        }
        .tint(.orange)
        .overlay {
            if privacy.hasPin && privacy.isShielded {
                PrivacyShieldView()
                    .transition(.opacity)
            } else if privacy.hasPin && privacy.isLocked {
                PrivacyLockView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.15), value: privacy.isShielded)
        .animation(.easeInOut(duration: 0.15), value: privacy.isLocked)
    }
}

enum AppTab: Hashable {
    case box
    case library
    case guide
    case settings
}
