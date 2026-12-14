import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: ShortcutStore
    @EnvironmentObject private var storeManager: StoreManager

    @State private var selection: AppTab = .box

    var body: some View {
        TabView(selection: $selection) {
            HomeView()
                .tabItem { Label("我的盒子", systemImage: "square.grid.2x2.fill") }
                .tag(AppTab.box)

            GuideView()
                .tabItem { Label("桌面图标", systemImage: "plus.app.fill") }
                .tag(AppTab.guide)

            SettingsView()
                .tabItem { Label("设置", systemImage: "gearshape.fill") }
                .tag(AppTab.settings)
        }
        .tint(.orange)
    }
}

enum AppTab: Hashable {
    case box
    case guide
    case settings
}
