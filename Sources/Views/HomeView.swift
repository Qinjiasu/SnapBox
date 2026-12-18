import SwiftUI
import UIKit

struct HomeView: View {
    @EnvironmentObject private var store: ShortcutStore
    @EnvironmentObject private var storeManager: StoreManager
    @Environment(\.openURL) private var openURL

    @State private var selectedCategory: ShortcutCategory? = nil
    @State private var searchText = ""
    @State private var editorTarget: EditorTarget? = nil
    @State private var safariTarget: SafariTarget? = nil
    @State private var webClipItem: ShortcutItem? = nil
    @State private var showPaywall = false
    @State private var pendingDeletion: ShortcutItem? = nil

    private let columns = [GridItem(.adaptive(minimum: 94, maximum: 132), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    summaryCard
                    CategoryChipsView(items: store.items, selection: $selectedCategory)
                    content
                }
                .padding(.bottom, 28)
            }
            .background(Color(UIColor.systemGroupedBackground))
            .navigationTitle("SnapBox")
            .searchable(text: $searchText, prompt: "搜索名称或网址")
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    ThemeToggleButton(size: 30)
                    Button {
                        beginAdding()
                    } label: {
                        Image(systemName: "plus")
                            .fontWeight(.semibold)
                    }
                    .accessibilityLabel("新增轻应用")
                }
            }
            .sheet(item: $editorTarget) { target in
                ShortcutEditorView(target: target)
                    .appAppearance()
            }
            .sheet(item: $safariTarget) { target in
                SafariView(url: target.url)
                    .ignoresSafeArea()
                    .appAppearance()
            }
            .sheet(item: $webClipItem) { item in
                WebClipView(item: item)
                    .appAppearance()
            }
            .sheet(isPresented: $showPaywall) {
                ProPaywallView()
                    .appAppearance()
            }
            .alert("删除这个轻应用？",
                   isPresented: deleteBinding,
                   presenting: pendingDeletion) { item in
                Button("删除", role: .destructive) {
                    store.remove(id: item.id)
                }
                Button("取消", role: .cancel) { }
            } message: { item in
                Text(L10n.f("「%@」会从盒子里移除，之后可以在设置里恢复推荐应用。", item.title))
            }
        }
    }

    // MARK: - Sections

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(
                            LinearGradient(colors: [Color(hex: "#FFB75C"), Color(hex: "#EE7B1B")],
                                           startPoint: .topLeading,
                                           endPoint: .bottomTrailing)
                        )
                        .frame(width: 46, height: 46)
                    Image(systemName: "shippingbox.fill")
                        .font(.system(size: 21, weight: .semibold))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("我的轻应用盒"))
                        .font(.system(size: 16, weight: .bold))
                    Text(L10n.f("%lld 个网站 · 打开即用，不驻后台", store.items.count))
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)
            }

            if storeManager.isPro {
                HStack(spacing: 6) {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.orange)
                    Text("Pro 已解锁 · 自定义数量不限")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    quotaBar

                    Button {
                        showPaywall = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "crown.fill")
                                .font(.system(size: 11))
                            Text(L10n.f("%@ 解锁终身 Pro", storeManager.displayPrice))
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(
                            Capsule(style: .continuous)
                                .fill(Color.orange.opacity(0.14))
                        )
                        .foregroundStyle(.orange)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(UIColor.secondarySystemGroupedBackground))
        )
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private var quotaBar: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(L10n.f("免费自定义 %lld/%lld", store.customCount, SnapBoxLimits.freeCustomLimit))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                Spacer()
                if store.isAtFreeLimit {
                    Text("已满")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.orange)
                }
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.primary.opacity(0.08))
                    Capsule()
                        .fill(store.isAtFreeLimit ? Color.orange : Color.orange.opacity(0.75))
                        .frame(width: proxy.size.width * progress)
                }
            }
            .frame(height: 5)
        }
    }

    private var progress: CGFloat {
        let limit = CGFloat(SnapBoxLimits.freeCustomLimit)
        guard limit > 0 else { return 0 }
        return min(CGFloat(store.customCount) / limit, 1)
    }

    @ViewBuilder
    private var content: some View {
        if filteredItems.isEmpty {
            emptyState
        } else {
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(filteredItems) { item in
                    cardButton(item)
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "shippingbox")
                .font(.system(size: 38, weight: .light))
                .foregroundStyle(.tertiary)
            Text(searchText.isEmpty ? "这个抽屉还是空的" : "没有匹配的轻应用")
                .font(.system(size: 14, weight: .semibold))
            Text("点右上角的 + 放一个网址进来，或者换个分类看看。")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 44)
        .padding(.horizontal, 24)
    }

    // MARK: - Cards

    private func cardButton(_ item: ShortcutItem) -> some View {
        Button {
            open(item)
        } label: {
            ShortcutCardView(item: item)
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button {
                open(item)
            } label: {
                Label("打开", systemImage: "safari")
            }

            Button {
                openInSafari(item)
            } label: {
                Label("在 Safari 中打开", systemImage: "arrow.up.forward.app")
            }

            Button {
                webClipItem = item
            } label: {
                Label("生成桌面图标", systemImage: "plus.app")
            }

            Button {
                editorTarget = EditorTarget(shortcut: item)
            } label: {
                Label("编辑", systemImage: "square.and.pencil")
            }

            Divider()

            Button(role: .destructive) {
                pendingDeletion = item
            } label: {
                Label("删除", systemImage: "trash")
            }
        }
    }

    // MARK: - Actions

    private var filteredItems: [ShortcutItem] {
        let base = store.shortcuts(in: selectedCategory)
        guard !searchText.isEmpty else { return base }
        return base.filter {
            $0.title.localizedCaseInsensitiveContains(searchText)
                || $0.urlString.localizedCaseInsensitiveContains(searchText)
        }
    }

    private var deleteBinding: Binding<Bool> {
        Binding(
            get: { pendingDeletion != nil },
            set: { newValue in
                if !newValue { pendingDeletion = nil }
            }
        )
    }

    private func beginAdding() {
        if store.canAdd(isPro: storeManager.isPro) {
            editorTarget = EditorTarget(shortcut: nil)
        } else {
            showPaywall = true
        }
    }

    private func open(_ item: ShortcutItem) {
        guard let url = item.resolvedURL else {
            editorTarget = EditorTarget(shortcut: item)
            return
        }
        safariTarget = SafariTarget(url: url)
    }

    private func openInSafari(_ item: ShortcutItem) {
        guard let url = item.resolvedURL else { return }
        openURL(url)
    }
}

/// The sheet target for the editor: nil means "create a new shortcut".
struct EditorTarget: Identifiable {
    let id = UUID()
    let shortcut: ShortcutItem?

    var isNew: Bool { shortcut == nil }
}
