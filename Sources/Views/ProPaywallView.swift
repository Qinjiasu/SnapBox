import SwiftUI
import UIKit

struct ProPaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var storeManager: StoreManager

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    VStack(spacing: 10) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(
                                    LinearGradient(colors: [Color(hex: "#FFB75C"), Color(hex: "#EE7B1B")],
                                                   startPoint: .topLeading,
                                                   endPoint: .bottomTrailing)
                                )
                                .frame(width: 72, height: 72)
                            Image(systemName: "shippingbox.fill")
                                .font(.system(size: 32, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                        .shadow(color: Color.orange.opacity(0.3), radius: 10, x: 0, y: 5)

                        Text(L10n.t("解锁 SnapBox Pro"))
                            .font(.system(size: 21, weight: .black))

                        Text(L10n.f("%@ 终身版 · 一次买断，不订阅", storeManager.displayPrice))
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 10)

                    VStack(alignment: .leading, spacing: 14) {
                        featureRow(icon: "lock.shield.fill",
                                   title: L10n.t("隐私空间锁"),
                                   detail: L10n.t("4/6 位 PIN + Face ID / Touch ID，切到后台或应用切换器自动模糊遮罩"))
                        featureRow(icon: "link.badge.plus",
                                   title: L10n.t("合规离线媒体保存"),
                                   detail: L10n.t("粘贴已获授权的 MP4 / M4A / HLS 直链，保存到本地离线库"))
                        featureRow(icon: "safari",
                                   title: L10n.t("网页媒体嗅探"),
                                   detail: L10n.t("内置轻浏览器列出页面内播放过的公共 MP4/HLS 资源，一键保存"))
                        featureRow(icon: "tray.and.arrow.down.fill",
                                   title: L10n.t("无限离线文件库"),
                                   detail: L10n.t("免费版保留 3 个离线文件，Pro 想存多少存多少"))
                        featureRow(icon: "infinity",
                                   title: L10n.t("无限轻应用"),
                                   detail: L10n.t("免费版 5 个自定义名额，Pro 想放多少放多少"))
                        featureRow(icon: "paintpalette",
                                   title: L10n.t("全套图标配色"),
                                   detail: L10n.t("10 组品牌色 · 60 个图标，挑到看着顺眼"))
                        featureRow(icon: "doc.badge.gearshape",
                                   title: L10n.t("桌面图标导出"),
                                   detail: L10n.t("本机生成 .mobileconfig，主屏图标由你定"))
                        featureRow(icon: "person.2",
                                   title: L10n.t("支持家人共享"),
                                   detail: L10n.t("一次购买，同一个家庭组都能用"))
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(Color(UIColor.secondarySystemGroupedBackground))
                    )
                    .padding(.horizontal, 16)

                    if let error = storeManager.errorMessage {
                        Text(error)
                            .font(.system(size: 11.5))
                            .foregroundStyle(.red)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                    }

                    VStack(spacing: 12) {
                        Button {
                            Task {
                                let success = await storeManager.purchasePro()
                                if success {
                                    dismiss()
                                }
                            }
                        } label: {
                            HStack {
                                if storeManager.isPurchasing {
                                    ProgressView()
                                        .progressViewStyle(.circular)
                                        .tint(.white)
                                } else {
                                    Text(L10n.f("以 %@ 解锁终身版", storeManager.displayPrice))
                                        .font(.system(size: 16, weight: .bold))
                                }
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
                        .disabled(storeManager.isPurchasing)

                        HStack(spacing: 24) {
                            Button(L10n.t("恢复购买")) {
                                Task {
                                    await storeManager.restorePurchases()
                                    if storeManager.isPro {
                                        dismiss()
                                    }
                                }
                            }
                            .foregroundStyle(.secondary)

                            Button(L10n.t("暂不升级")) {
                                dismiss()
                            }
                            .foregroundStyle(.secondary)
                        }
                        .font(.system(size: 13, weight: .medium))
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 14)
                }
            }
            .background(Color(UIColor.systemGroupedBackground))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.t("关闭")) { dismiss() }
                        .font(.system(size: 14, weight: .semibold))
                }
            }
        }
        .appAppearance()
    }

    private func featureRow(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.orange)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                Text(detail)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
