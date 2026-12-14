import SwiftUI
import UIKit

struct ShortcutCardView: View {
    let item: ShortcutItem

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            iconBadge

            Text(item.title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.primary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text(item.displayHost)
                .font(.system(size: 9.5))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(UIColor.secondarySystemGroupedBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
        )
    }

    private var iconBadge: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: item.colorHex), Color(hex: item.colorHex, opacity: 0.74)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 46, height: 46)

            Image(systemName: item.symbolName)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 32, height: 32)
                .minimumScaleFactor(0.6)
        }
        .overlay(alignment: .bottomTrailing) {
            if !item.isBuiltIn {
                Circle()
                    .fill(.white.opacity(0.85))
                    .frame(width: 5, height: 5)
                    .padding(3)
            }
        }
    }
}
