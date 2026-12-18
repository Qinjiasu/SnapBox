import SwiftUI
import UIKit

struct WebClipView: View {
    let item: ShortcutItem

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var storeManager: StoreManager

    @State private var label: String
    @State private var fullScreen = true
    @State private var sharePayload: SharePayload? = nil
    @State private var errorText: String? = nil
    @State private var didPrepare = false
    @State private var showPaywall = false

    init(item: ShortcutItem) {
        self.item = item
        _label = State(initialValue: item.title)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    hero
                    formCard
                    if storeManager.isPro {
                        generateButton
                    } else {
                        proGate
                    }
                    stepsCard
                    if didPrepare {
                        preparedNote
                    }
                }
                .padding(16)
                .padding(.bottom, 24)
            }
            .background(Color(UIColor.systemGroupedBackground))
            .navigationTitle("桌面图标")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
            .sheet(item: $sharePayload) { payload in
                ShareSheet(url: payload.url)
                    .presentationDetents([.medium, .large])
                    .appAppearance()
            }
            .sheet(isPresented: $showPaywall) {
                ProPaywallView()
                    .appAppearance()
            }
            .alert("生成失败", isPresented: errorBinding) {
                Button("好", role: .cancel) { }
            } message: {
                Text(errorText ?? "")
            }
        }
    }

    // MARK: - Preview

    private var hero: some View {
        VStack(alignment: .leading, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(
                        LinearGradient(colors: [Color(hex: "#33415A"), Color(hex: "#151C27")],
                                       startPoint: .topLeading,
                                       endPoint: .bottomTrailing)
                    )
                    .frame(height: 148)

                HStack(spacing: 14) {
                    homeIcon

                    VStack(alignment: .leading, spacing: 3) {
                        Text(displayLabel)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(item.displayHost)
                            .font(.system(size: 10.5))
                            .foregroundStyle(.white.opacity(0.6))
                            .lineLimit(1)
                    }

                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 22)
            }

            Text("安装后主屏幕会出现这颗图标，点开直接进入网站，不经过 SnapBox。")
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
        }
    }

    private var homeIcon: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(
                    LinearGradient(colors: [Color(hex: item.colorHex), Color(hex: item.colorHex, opacity: 0.74)],
                                   startPoint: .topLeading,
                                   endPoint: .bottomTrailing)
                )
                .frame(width: 58, height: 58)
            Image(systemName: item.symbolName)
                .font(.system(size: 25, weight: .semibold))
                .foregroundStyle(.white)
        }
        .shadow(color: .black.opacity(0.35), radius: 8, x: 0, y: 4)
    }

    private var displayLabel: String {
        let trimmed = label.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? item.title : trimmed
    }

    // MARK: - Form

    private var formCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text("显示名称")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                TextField("图标名称", text: $label)
                    .font(.system(size: 15))
                    .padding(11)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color(UIColor.tertiarySystemFill))
                    )
            }

            Toggle(isOn: $fullScreen) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("全屏打开")
                        .font(.system(size: 14, weight: .medium))
                    Text("隐藏 Safari 地址栏，更像原生 App")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
            }
            .tint(.orange)

            VStack(alignment: .leading, spacing: 3) {
                Text("网址")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                Text(item.urlString)
                    .font(.system(size: 11.5, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(UIColor.secondarySystemGroupedBackground))
        )
    }

    // MARK: - Action

    private var generateButton: some View {
        Button {
            prepare()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "square.and.arrow.up")
                Text("生成并分享 .mobileconfig")
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.orange)
            )
            .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
    }

    private var proGate: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "crown.fill")
                    .font(.system(size: 11))
                Text("Pro 功能")
                    .font(.system(size: 11, weight: .bold))
            }
            .foregroundStyle(.orange)

            Text(L10n.f("本地生成 .mobileconfig 桌面图标是 Pro 功能，一次买断 %@。", storeManager.displayPrice))
                .font(.system(size: 12))
                .foregroundStyle(.secondary)

            Button {
                showPaywall = true
            } label: {
                Text("查看 Pro")
                    .font(.system(size: 13, weight: .semibold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(Color.orange.opacity(0.14)))
                    .foregroundStyle(.orange)
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(UIColor.secondarySystemGroupedBackground))
        )
    }

    private var stepsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("安装步骤")
                .font(.system(size: 13, weight: .bold))

            step(number: 1, text: "点上面的按钮，生成后选择「存储到文件」。")
            step(number: 2, text: "打开「文件」找到 SnapBox-….mobileconfig，点一下。")
            step(number: 3, text: "在 设置 › 已下载描述文件 里点「安装」，输入锁屏密码。")

            Text("这是本机生成的未签名描述文件，iOS 会提示一次「未签名」，属于正常，继续安装即可。它只包含名称、网址和图标，随时可在 设置 › 通用 › VPN与设备管理 里删除。")            
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .padding(.top, 2)

            Text("部分 iOS 版本在本地安装时会忽略「全屏」这一项，图标依旧会正常添加、正常打开网站。")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(UIColor.secondarySystemGroupedBackground))
        )
    }

    private func step(number: Int, text: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(number)")
                .font(.system(size: 10, weight: .bold))
                .frame(width: 20, height: 20)
                .background(Circle().fill(Color.orange.opacity(0.16)))
                .foregroundStyle(.orange)

            Text(text)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var preparedNote: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
            Text(L10n.f("已生成 SnapBox-%@.mobileconfig，可从分享面板再次发送。", label))
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { errorText != nil },
            set: { newValue in
                if !newValue { errorText = nil }
            }
        )
    }

    private func prepare() {
        guard let url = item.resolvedURL else {
            errorText = L10n.t("这个轻应用的链接打不开，请先回到盒子编辑网址。")
            return
        }
        do {
            let fileURL = try WebClipBuilder.writeProfileFile(
                label: displayLabel,
                url: url,
                fullScreen: fullScreen,
                colorHex: item.colorHex,
                symbolName: item.symbolName
            )
            didPrepare = true
            sharePayload = SharePayload(url: fileURL)
        } catch {
            errorText = error.localizedDescription
        }
    }
}
