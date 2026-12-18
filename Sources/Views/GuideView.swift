import SwiftUI
import UIKit

struct GuideView: View {
    @EnvironmentObject private var store: ShortcutStore
    @EnvironmentObject private var storeManager: StoreManager

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    steps
                    webClipCard
                    tipsCard
                }
                .padding(16)
                .padding(.bottom, 28)
            }
            .background(Color(UIColor.systemGroupedBackground))
            .navigationTitle("桌面图标")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    ThemeToggleButton(size: 30)
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: "plus.app.fill")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(.orange)

            Text("把网站放到主屏幕")
                .font(.system(size: 20, weight: .bold))

            Text("两种方式：手动用 Safari 的「加入主屏幕」，或者让 SnapBox 直接生成一份描述文件。前者零门槛，后者图标和名称都由你定。")
                .font(.system(size: 12.5))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(UIColor.secondarySystemGroupedBackground))
        )
    }

    private var steps: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("方式一 · Safari 手动添加")
                .font(.system(size: 13, weight: .bold))

            stepRow(number: 1,
                    title: "在盒子里打开网站",
                    detail: "点任意卡片，网址会在 Safari 视图里打开，登录状态和 Safari 是同一份。")

            stepRow(number: 2,
                    title: "点底部的分享按钮",
                    detail: "就是方框带向上箭头的那个，往下滑找到「加入主屏幕」。")

            stepRow(number: 3,
                    title: "改名字，点添加",
                    detail: "主屏幕立刻多一颗图标；想删掉时长按图标选「移除书签」，不会卸载 SnapBox。")

            Text("如果分享面板里没有「加入主屏幕」，长按卡片选「在 Safari 中打开」，在 Safari 里再添加一次。")
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(UIColor.secondarySystemGroupedBackground))
        )
    }

    private var webClipCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "doc.text")
                    .font(.system(size: 12))
                Text("方式二 · 生成 .mobileconfig 图标")
                    .font(.system(size: 13, weight: .bold))
            }
            .foregroundStyle(.primary)

            Text("SnapBox 在本机写出一个 Apple 配置描述文件，带着你选的颜色、图标和全屏开关。装一次，主屏幕就多一颗干净的图标。")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            NavigationLink {
                WebClipPickerView()
            } label: {
                HStack(spacing: 6) {
                    Text("选一个轻应用试试")
                        .font(.system(size: 13, weight: .semibold))
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .bold))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(Capsule().fill(Color.orange.opacity(0.14)))
                .foregroundStyle(.orange)
            }
            .buttonStyle(.plain)

            if !storeManager.isPro {
                Text(L10n.f("该导出功能属于 Pro（一次买断 %@）；免费版仍可用方式一。", storeManager.displayPrice))
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(UIColor.secondarySystemGroupedBackground))
        )
    }

    private var tipsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("用得舒服的几件事")
                .font(.system(size: 13, weight: .bold))

            tip("同一个网站只要装一次，装在主屏幕的图标和盒子里的卡片共用 Safari 的登录状态。")
            tip("把最常点开的四个放在第一行，SnapBox 会按你添加的顺序排。")
            tip("描述文件随时可以在 设置 › 通用 › VPN与设备管理 里删掉，删掉图标就消失了。")
            tip("网页版没有推送通知；需要推送的 App（比如微信）还是留着原生版更省心。")
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(UIColor.secondarySystemGroupedBackground))
        )
    }

    private func stepRow(number: Int, title: LocalizedStringKey, detail: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: 11) {
            Text("\(number)")
                .font(.system(size: 11, weight: .bold))
                .frame(width: 22, height: 22)
                .background(Circle().fill(Color.orange.opacity(0.16)))
                .foregroundStyle(.orange)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                Text(detail)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func tip(_ text: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Circle()
                .fill(Color.orange.opacity(0.5))
                .frame(width: 4, height: 4)
                .padding(.top, 6)
            Text(text)
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct WebClipPickerView: View {
    @EnvironmentObject private var store: ShortcutStore

    var body: some View {
        List {
            Section {
                ForEach(store.items) { item in
                    NavigationLink {
                        WebClipView(item: item)
                    } label: {
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [Color(hex: item.colorHex), Color(hex: item.colorHex, opacity: 0.74)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .frame(width: 34, height: 34)
                                Image(systemName: item.symbolName)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(.white)
                            }

                            VStack(alignment: .leading, spacing: 1) {
                                Text(item.title)
                                    .font(.system(size: 14, weight: .medium))
                                Text(item.displayHost)
                                    .font(.system(size: 10.5))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            } footer: {
                Text("选中后会进入图标生成页，可以改名称、开关全屏，再导出 .mobileconfig。")
            }
        }
        .navigationTitle("选择轻应用")
        .navigationBarTitleDisplayMode(.inline)
    }
}
