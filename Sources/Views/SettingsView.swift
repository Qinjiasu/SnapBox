import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: ShortcutStore
    @EnvironmentObject private var storeManager: StoreManager
    @Environment(\.openURL) private var openURL

    @State private var showPaywall = false
    @State private var showRestoreDialog = false

    private static let supportEmail = "gegesuiyuan@gmail.com"
    private static let xURL = "https://x.com/Qgg1688"
    private static let siteBase = "https://qinjiasu.github.io/SnapBox"

    var body: some View {
        NavigationStack {
            List {
                proSection
                quotaSection
                supportSection
                dataSection
                aboutSection
            }
            .navigationTitle("设置")
            .sheet(isPresented: $showPaywall) {
                ProPaywallView()
            }
            .confirmationDialog("恢复推荐应用？",
                                isPresented: $showRestoreDialog,
                                titleVisibility: .visible) {
                Button("补回被删掉的预置卡片") {
                    store.restoreRecommended()
                }
                Button("全部重置为初始盒子", role: .destructive) {
                    store.resetToRecommended()
                }
                Button("取消", role: .cancel) { }
            } message: {
                Text("「补回」只加回预置卡片，你自己加的不动；「全部重置」会清掉你添加的所有轻应用。")
            }
        }
    }

    // MARK: - Sections

    private var proSection: some View {
        Section {
            if storeManager.isPro {
                HStack(spacing: 10) {
                    Image(systemName: "crown.fill")
                        .foregroundStyle(.orange)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SnapBox Pro 已解锁")
                            .font(.system(size: 14, weight: .semibold))
                        Text("无限自定义 · 全套配色 · 桌面图标导出")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 2)
            } else {
                Button {
                    showPaywall = true
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "crown.fill")
                            .foregroundStyle(.orange)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("解锁 Pro 终身版")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.primary)
                            Text("一次买断 \(storeManager.displayPrice)，不订阅")
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    private var quotaSection: some View {
        Section("盒子") {
            HStack {
                Text("轻应用总数")
                Spacer()
                Text("\(store.items.count)")
                    .foregroundStyle(.secondary)
            }

            HStack {
                Text("自定义轻应用")
                Spacer()
                Text(storeManager.isPro
                     ? "\(store.customCount) · 不限"
                     : "\(store.customCount) / \(ShortcutStore.freeCustomLimit)")
                    .foregroundStyle(.secondary)
            }

            Button {
                showRestoreDialog = true
            } label: {
                Text("恢复推荐应用")
                    .foregroundStyle(.orange)
            }
        }
    }

    private var supportSection: some View {
        Section("支持与关注") {
            Button {
                if let url = URL(string: Self.xURL) {
                    openURL(url)
                }
            } label: {
                Label("在 X 关注 @Qgg1688", systemImage: "at")
                    .foregroundStyle(.primary)
            }

            Button {
                if let url = URL(string: "mailto:\(Self.supportEmail)?subject=SnapBox%20%E6%94%AF%E6%8C%81") {
                    openURL(url)
                }
            } label: {
                Label(Self.supportEmail, systemImage: "envelope")
                    .foregroundStyle(.primary)
            }

            if let privacy = URL(string: "\(Self.siteBase)/privacy-policy.html") {
                Link(destination: privacy) {
                    Label("隐私政策", systemImage: "hand.raised")
                }
            }

            if let support = URL(string: "\(Self.siteBase)/support.html") {
                Link(destination: support) {
                    Label("技术支持与常见问题", systemImage: "questionmark.circle")
                }
            }
        }
    }

    private var dataSection: some View {
        Section("购买") {
            Button {
                Task {
                    await storeManager.restorePurchases()
                }
            } label: {
                Text("恢复购买")
                    .foregroundStyle(.primary)
            }

            if let error = storeManager.errorMessage {
                Text(error)
                    .font(.system(size: 11))
                    .foregroundStyle(.red)
            }
        }
    }

    private var aboutSection: some View {
        Section("关于") {
            HStack {
                Text("版本")
                Spacer()
                Text(appVersion)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("SnapBox 轻应用盒")
                    .font(.system(size: 13, weight: .semibold))
                Text("把每天只打开一次的原生 App 换成网页快捷方式：不占存储、不驻后台、不收集任何数据。所有网址与设置都保存在这台手机上。")
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 4)
        }
    }

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }
}
