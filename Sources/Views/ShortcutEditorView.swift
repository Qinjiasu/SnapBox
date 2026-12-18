import SwiftUI
import UIKit

struct ShortcutEditorView: View {
    let target: EditorTarget

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: ShortcutStore
    @EnvironmentObject private var storeManager: StoreManager

    @State private var title: String
    @State private var urlText: String
    @State private var category: ShortcutCategory
    @State private var symbolName: String
    @State private var colorHex: String
    @State private var errorText: String? = nil
    @State private var showSymbolPicker = false
    @State private var showPaywall = false

    init(target: EditorTarget) {
        self.target = target
        let item = target.shortcut
        _title = State(initialValue: item?.title ?? "")
        _urlText = State(initialValue: item?.urlString ?? "")
        _category = State(initialValue: item?.category ?? .custom)
        _symbolName = State(initialValue: item?.symbolName ?? "globe")
        _colorHex = State(initialValue: item?.colorHex ?? BrandPalette.fallbackHex)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("基本信息") {
                    TextField("名称，例如：我的看板", text: $title)

                    TextField("网址，例如：example.com", text: $urlText)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                    Button {
                        if let clipboard = UIPasteboard.general.string {
                            urlText = clipboard.trimmingCharacters(in: .whitespacesAndNewlines)
                        }
                    } label: {
                        Label("从剪贴板粘贴链接", systemImage: "doc.on.clipboard")
                            .font(.system(size: 14))
                    }
                }

                Section("分类") {
                    Picker("分类", selection: $category) {
                        ForEach(ShortcutCategory.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }
                    .pickerStyle(.menu)
                }

                Section("外观") {
                    previewRow

                    Button {
                        showSymbolPicker = true
                    } label: {
                        HStack {
                            Text("选择图标")
                                .foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: symbolName)
                                .foregroundStyle(Color(hex: colorHex))
                        }
                    }

                    colorRow

                    if !storeManager.isPro {
                        Text(L10n.f("免费版含 %lld 组配色与 %lld 个图标，其余属于 Pro。", BrandPalette.freeCount, SymbolCatalog.freeCount))
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                }

                if let errorText {
                    Section {
                        Text(errorText)
                            .font(.system(size: 12))
                            .foregroundStyle(.red)
                    }
                }

                if storeManager.isPro == false && target.isNew {
                    Section {
                        Text(L10n.f("免费版可保存 %lld 个自定义轻应用，当前已用 %lld 个。", SnapBoxLimits.freeCustomLimit, store.customCount))
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle(target.isNew ? "新增轻应用" : "编辑轻应用")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .fontWeight(.semibold)
                }
            }
            .sheet(isPresented: $showSymbolPicker) {
                SymbolPickerGrid(selection: $symbolName)
                    .appAppearance()
            }
            .sheet(isPresented: $showPaywall) {
                ProPaywallView()
                    .appAppearance()
            }
        }
    }

    private var previewRow: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(
                        LinearGradient(colors: [Color(hex: colorHex), Color(hex: colorHex, opacity: 0.74)],
                                       startPoint: .topLeading,
                                       endPoint: .bottomTrailing)
                    )
                    .frame(width: 46, height: 46)
                Image(systemName: symbolName)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title.isEmpty ? L10n.t("未命名轻应用") : title)
                    .font(.system(size: 14, weight: .semibold))
                Text(ShortcutItem.normalizedURL(from: urlText)?.host ?? L10n.t("网址还没填好"))
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 2)
    }

    private var colorRow: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 38), spacing: 10)], spacing: 10) {
            ForEach(BrandPalette.all) { color in
                let locked = !storeManager.isPro && !BrandPalette.isFree(color)

                Circle()
                    .fill(Color(hex: color.hex))
                    .frame(width: 30, height: 30)
                    .overlay(
                        Circle()
                            .strokeBorder(Color.primary.opacity(0.75), lineWidth: colorHex == color.hex ? 2 : 0)
                    )
                    .overlay {
                        if locked {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.white)
                                .shadow(color: .black.opacity(0.45), radius: 1)
                        }
                    }
                    .padding(3)
                    .contentShape(Circle())
                    .onTapGesture {
                        if locked {
                            showPaywall = true
                        } else {
                            colorHex = color.hex
                        }
                    }
                    .accessibilityLabel(L10n.t(color.name))
            }
        }
        .padding(.vertical, 2)
    }

    private func save() {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty else {
            errorText = L10n.t("请先填写名称")
            return
        }
        guard let url = ShortcutItem.normalizedURL(from: urlText) else {
            errorText = L10n.t("网址看起来不对，试试 example.com 或 https://example.com")
            return
        }

        if var existing = target.shortcut {
            existing.title = cleanTitle
            existing.urlString = url.absoluteString
            existing.category = category
            existing.symbolName = symbolName
            existing.colorHex = colorHex
            store.update(existing)
        } else {
            if !store.canAdd(isPro: storeManager.isPro) {
                errorText = L10n.f("免费版最多保存 %lld 个自定义轻应用，解锁 Pro 后不限数量。", SnapBoxLimits.freeCustomLimit)
                return
            }
            let item = ShortcutItem(title: cleanTitle,
                                    urlString: url.absoluteString,
                                    category: category,
                                    symbolName: symbolName,
                                    colorHex: colorHex,
                                    isBuiltIn: false)
            store.add(item)
        }

        dismiss()
    }
}
