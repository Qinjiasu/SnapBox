import SwiftUI
import UIKit

struct CategoryChipsView: View {
    let items: [ShortcutItem]
    @Binding var selection: ShortcutCategory?

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip(title: L10n.t("全部"),
                     count: items.count,
                     isSelected: selection == nil) {
                    selection = nil
                }

                ForEach(ShortcutCategory.allCases) { category in
                    let count = items.filter { $0.category == category }.count
                    if count > 0 {
                        chip(title: category.title,
                             count: count,
                             isSelected: selection == category) {
                            selection = category
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 2)
        }
    }

    private func chip(title: String,
                      count: Int,
                      isSelected: Bool,
                      action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                Text("\(count)")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(isSelected ? Color.white.opacity(0.75) : Color.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .foregroundStyle(isSelected ? Color.white : Color.primary)
            .background(
                Capsule(style: .continuous)
                    // Fixed orange in both schemes, matching the offline library chips.
                    // (Color.primary turns white in dark mode → white-on-white text.)
                    .fill(isSelected ? Color.orange : Color(UIColor.secondarySystemGroupedBackground))
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(Color.primary.opacity(isSelected ? 0 : 0.07), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}
