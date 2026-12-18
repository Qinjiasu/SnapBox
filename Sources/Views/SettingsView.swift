import StoreKit
import SwiftUI
import UIKit

struct SettingsView: View {
    @EnvironmentObject private var store: ShortcutStore
    @EnvironmentObject private var storeManager: StoreManager
    @EnvironmentObject private var library: OfflineLibraryStore
    @EnvironmentObject private var privacy: PrivacyLockStore
    @Environment(\.openURL) private var openURL
    @Environment(\.requestReview) private var requestReview

    @State private var showPaywall = false
    @State private var showRestoreDialog = false
    @State private var sharePayload: TextSharePayload?

    var body: some View {
        NavigationStack {
            List {
                proSection
                privacySection
                appearanceSection
                languageSection
                quotaSection
                supportSection
                dataSection
                aboutSection
            }
            .navigationTitle(L10n.t("设置"))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    ThemeToggleButton(size: 30)
                }
            }
            .sheet(isPresented: $showPaywall) {
                ProPaywallView()
                    .appAppearance()
            }
            .sheet(item: $sharePayload) { payload in
                ShareItemsSheet(items: [payload.text])
                    .appAppearance()
            }
            .confirmationDialog(L10n.t("恢复推荐应用？"),
                                isPresented: $showRestoreDialog,
                                titleVisibility: .visible) {
                Button(L10n.t("补回被删掉的预置卡片")) {
                    store.restoreRecommended()
                }
                Button(L10n.t("全部重置为初始盒子"), role: .destructive) {
                    store.resetToRecommended()
                }
                Button(L10n.t("取消"), role: .cancel) { }
            } message: {
                Text(L10n.t("「补回」只加回预置卡片，你自己加的不动；「全部重置」会清掉你添加的所有轻应用。"))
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
                        Text(L10n.t("SnapBox Pro 已解锁"))
                            .font(.system(size: 14, weight: .semibold))
                        Text(L10n.t("无限自定义 · 隐私空间锁 · 离线媒体保存 · 离线库不限"))
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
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
                            Text(L10n.t("解锁 Pro 终身版"))
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.primary)
                            Text(L10n.f("一次买断 %@，不订阅", storeManager.displayPrice))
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

    private var privacySection: some View {
        Section {
            NavigationLink {
                PrivacyLockSettingsView()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "lock.shield.fill")
                        .foregroundStyle(.orange)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.t("隐私空间锁"))
                            .font(.system(size: 14, weight: .semibold))
                        Text(privacySubtitle)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.vertical, 2)
            }
        } header: {
            Text(L10n.t("隐私空间"))
        } footer: {
            Text(L10n.t("用 PIN 码 + Face ID 锁住整个盒子与离线文件库，切到后台自动遮住内容。"))
        }
    }

    private var privacySubtitle: String {
        if !storeManager.isPro {
            return L10n.t("Pro 功能 · PIN + Face ID + 后台模糊")
        }
        if privacy.hasPin {
            return L10n.f("已开启 · %@ PIN", privacy.pinLength.label)
        }
        return L10n.t("未设置 PIN")
    }

    private var appearanceSection: some View {
        Section {
            AppearancePicker()
                .listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16))
        } header: {
            Text(L10n.t("外观"))
        } footer: {
            Text(L10n.t("跟随系统，或固定白天 / 晚上；顶栏的 ☀️ / 🌙 一键切换。"))
        }
    }

    private var languageSection: some View {
        Section {
            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    openURL(url)
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "globe")
                        .foregroundStyle(.orange)
                    Text(L10n.t("语言"))
                        .font(.system(size: 14))
                        .foregroundStyle(.primary)
                    Spacer()
                    Text(L10n.languageLabel)
                        .font(.system(size: 12.5))
                        .foregroundStyle(.secondary)
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.tertiary)
                }
            }
        } header: {
            Text(L10n.t("语言"))
        } footer: {
            Text(L10n.t("跟随系统语言；也可以在 设置 › SnapBox › 语言 里单独切换中文 / English。"))
        }
    }

    private var quotaSection: some View {
        Section {
            HStack {
                Text(L10n.t("轻应用总数"))
                Spacer()
                Text("\(store.items.count)")
                    .foregroundStyle(.secondary)
            }

            HStack {
                Text(L10n.t("自定义轻应用"))
                Spacer()
                Text(storeManager.isPro
                     ? L10n.f("%lld · 不限", store.customCount)
                     : L10n.f("%lld / %lld", store.customCount, SnapBoxLimits.freeCustomLimit))
                    .foregroundStyle(.secondary)
            }

            HStack {
                Text(L10n.t("离线文件"))
                Spacer()
                Text(storeManager.isPro
                     ? L10n.f("%lld · 不限", library.items.count)
                     : L10n.f("%lld / %lld", library.items.count, SnapBoxLimits.freeOfflineLimit))
                    .foregroundStyle(.secondary)
            }

            Button {
                showRestoreDialog = true
            } label: {
                Text(L10n.t("恢复推荐应用"))
                    .foregroundStyle(.orange)
            }
        } header: {
            Text(L10n.t("盒子"))
        }
    }

    private var supportSection: some View {
        Section {
            Button {
                if let url = AppLinks.xURL {
                    openURL(url)
                }
            } label: {
                Label(L10n.t("在 X 关注 @Qgg1688"), systemImage: "at")
                    .foregroundStyle(.primary)
            }

            Button {
                if let url = AppLinks.mailto {
                    openURL(url)
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "envelope")
                        .foregroundStyle(.orange)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.t("反馈邮箱"))
                            .font(.system(size: 14))
                            .foregroundStyle(.primary)
                        Text(AppLinks.mail)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Button {
                Haptics.tap()
                requestReview()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "star.fill")
                        .foregroundStyle(.orange)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.t("去评分"))
                            .font(.system(size: 14))
                            .foregroundStyle(.primary)
                        Text(L10n.t("给 SnapBox 打个分，帮更多人发现这个轻应用盒。"))
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            Button {
                Haptics.tap()
                sharePayload = TextSharePayload(text: Invite.message)
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "square.and.arrow.up")
                        .foregroundStyle(.orange)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.t("推荐给朋友"))
                            .font(.system(size: 14))
                            .foregroundStyle(.primary)
                        Text(L10n.t("纯自愿分享，不分享也照常使用全部功能。"))
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            if let privacyURL = AppLinks.privacyURL {
                Link(destination: privacyURL) {
                    Label(L10n.t("隐私政策"), systemImage: "hand.raised")
                }
            }

            if let supportURL = AppLinks.supportURL {
                Link(destination: supportURL) {
                    Label(L10n.t("技术支持与常见问题"), systemImage: "questionmark.circle")
                }
            }
        } header: {
            Text(L10n.t("支持与关注"))
        }
    }

    private var dataSection: some View {
        Section {
            Button {
                Task {
                    await storeManager.restorePurchases()
                }
            } label: {
                Text(L10n.t("恢复购买"))
                    .foregroundStyle(.primary)
            }

            if let error = storeManager.errorMessage {
                Text(error)
                    .font(.system(size: 11))
                    .foregroundStyle(.red)
            }
        } header: {
            Text(L10n.t("购买"))
        }
    }

    private var aboutSection: some View {
        Section {
            HStack {
                Text(L10n.t("版本"))
                Spacer()
                Text(appVersion)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.t("SnapBox 轻应用盒"))
                    .font(.system(size: 13, weight: .semibold))
                Text(L10n.t("把每天只打开一次的原生 App 换成网页快捷方式：不占存储、不驻后台、不收集任何数据。所有网址、设置与离线文件都保存在这台手机上。"))
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 4)
        } header: {
            Text(L10n.t("关于"))
        }
    }

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }
}
