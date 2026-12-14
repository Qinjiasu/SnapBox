import SwiftUI
import UIKit

struct ProPaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var storeManager: StoreManager

    var body: some View {
        NavigationStack {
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

                    Text("解锁 SnapBox Pro")
                        .font(.system(size: 21, weight: .black))

                    Text("\(storeManager.displayPrice) 终身版 · 一次买断，不订阅")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 10)

                VStack(alignment: .leading, spacing: 14) {
                    featureRow(icon: "infinity",
                               title: "无限轻应用",
                               detail: "免费版 5 个自定义名额，Pro 想放多少放多少")
                    featureRow(icon: "paintpalette",
                               title: "全套图标配色",
                               detail: "10 组品牌色 · 60 个图标，挑到看着顺眼")
                    featureRow(icon: "doc.badge.gearshape",
                               title: "桌面图标导出",
                               detail: "本机生成 .mobileconfig，主屏图标由你定")
                    featureRow(icon: "person.2.badge.key",
                               title: "支持家人共享",
                               detail: "一次购买，同一个家庭组都能用")
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color(UIColor.secondarySystemGroupedBackground))
                )
                .padding(.horizontal, 16)

                Spacer(minLength: 0)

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
                                Text("以 \(storeManager.displayPrice) 解锁终身版")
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
                        Button("恢复购买") {
                            Task {
                                await storeManager.restorePurchases()
                                if storeManager.isPro {
                                    dismiss()
                                }
                            }
                        }
                        .foregroundStyle(.secondary)

                        Button("暂不升级") {
                            dismiss()
                        }
                        .foregroundStyle(.secondary)
                    }
                    .font(.system(size: 13, weight: .medium))
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 14)
            }
            .background(Color(UIColor.systemGroupedBackground))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                        .font(.system(size: 14, weight: .semibold))
                }
            }
        }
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
