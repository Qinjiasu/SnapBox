import SwiftUI
import UIKit

struct SymbolPickerGrid: View {
    @Binding var selection: String

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var storeManager: StoreManager

    @State private var showPaywall = false

    private let columns = [GridItem(.adaptive(minimum: 58), spacing: 10)]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(SymbolCatalog.all, id: \.self) { name in
                        let locked = !storeManager.isPro && !SymbolCatalog.isFree(name)

                        Button {
                            if locked {
                                showPaywall = true
                            } else {
                                selection = name
                                dismiss()
                            }
                        } label: {
                            VStack(spacing: 5) {
                                Image(systemName: name)
                                    .font(.system(size: 21, weight: .regular))
                                    .frame(height: 24)
                                Text(name)
                                    .font(.system(size: 7.5))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(selection == name
                                          ? Color.orange.opacity(0.18)
                                          : Color(UIColor.tertiarySystemFill))
                            )
                            .overlay(alignment: .topTrailing) {
                                if locked {
                                    Image(systemName: "lock.fill")
                                        .font(.system(size: 7, weight: .bold))
                                        .foregroundStyle(.orange)
                                        .padding(5)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
            }
            .background(Color(UIColor.systemGroupedBackground))
            .navigationTitle("选择图标")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
            .sheet(isPresented: $showPaywall) {
                ProPaywallView()
                    .appAppearance()
            }
        }
    }
}
