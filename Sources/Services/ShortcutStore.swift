import Foundation
import Combine

/// Persists the box on the device. Nothing leaves the phone.
@MainActor
final class ShortcutStore: ObservableObject {
    @Published private(set) var items: [ShortcutItem] = []

    private let defaults: UserDefaults
    private static let storageKey = "snapbox.shortcuts.v1"
    private static let seededKey = "snapbox.seeded.v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.items = Self.load(from: defaults)
        if !defaults.bool(forKey: Self.seededKey) {
            self.items = StarterCatalog.all
            defaults.set(true, forKey: Self.seededKey)
            persist()
        }
    }

    // MARK: - Reads

    var customItems: [ShortcutItem] { items.filter { !$0.isBuiltIn } }
    var customCount: Int { customItems.count }
    var isAtFreeLimit: Bool { customCount >= SnapBoxLimits.freeCustomLimit }

    func shortcuts(in category: ShortcutCategory?) -> [ShortcutItem] {
        guard let category else { return items }
        return items.filter { $0.category == category }
    }

    func canAdd(isPro: Bool) -> Bool {
        isPro || customCount < SnapBoxLimits.freeCustomLimit
    }

    // MARK: - Writes

    func add(_ item: ShortcutItem) {
        items.append(item)
        persist()
    }

    func update(_ item: ShortcutItem) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[index] = item
        persist()
    }

    func remove(id: UUID) {
        items.removeAll { $0.id == id }
        persist()
    }

    /// Puts back any starter card the user deleted, keeping the existing ones untouched.
    func restoreRecommended() {
        let existingURLs = Set(items.map { $0.urlString })
        let missing = StarterCatalog.all.filter { !existingURLs.contains($0.urlString) }
        guard !missing.isEmpty else { return }
        items.append(contentsOf: missing)
        persist()
    }

    /// Re-seeds everything, used by Settings › 恢复初始盒子.
    func resetToRecommended() {
        items = StarterCatalog.all
        persist()
    }

    // MARK: - Storage

    private func persist() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        defaults.set(data, forKey: Self.storageKey)
    }

    private static func load(from defaults: UserDefaults) -> [ShortcutItem] {
        guard let data = defaults.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([ShortcutItem].self, from: data) else {
            return []
        }
        return decoded
    }
}

/// 免费额度的唯一出处，放在 MainActor 之外，界面层随处可取。
enum SnapBoxLimits {
    static let freeCustomLimit = 5
}
