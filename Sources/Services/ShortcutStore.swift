import Foundation
import Combine

/// Persists the box on the device. Nothing leaves the phone.
@MainActor
final class ShortcutStore: ObservableObject {
    @Published private(set) var items: [ShortcutItem] = []

    private let defaults: UserDefaults
    private static let storageKey = "snapbox.shortcuts.v1"
    private static let seededKey = "snapbox.seeded.v1"
    private static let catalogVersionKey = "snapbox.catalog.version"
    private static let removedBuiltInsKey = "snapbox.removed.builtins.v1"

    /// Bump this whenever the starter cards change in a shipped build: phones that already
    /// hold the box then pick up a changed address, and get a newly added card once.
    private static let catalogVersion = 2

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.items = Self.load(from: defaults)
        if !defaults.bool(forKey: Self.seededKey) {
            self.items = StarterCatalog.all
            defaults.set(true, forKey: Self.seededKey)
            defaults.set(Self.catalogVersion, forKey: Self.catalogVersionKey)
            persist()
        } else if defaults.integer(forKey: Self.catalogVersionKey) < Self.catalogVersion {
            syncWithCatalog()
            defaults.set(Self.catalogVersion, forKey: Self.catalogVersionKey)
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
        if let removed = items.first(where: { $0.id == id }), removed.isBuiltIn {
            var gone = removedBuiltInTitles()
            gone.insert(removed.title)
            defaults.set(Array(gone), forKey: Self.removedBuiltInsKey)
        }
        items.removeAll { $0.id == id }
        persist()
    }

    /// Puts back any starter card the user deleted, keeping the existing ones untouched.
    func restoreRecommended() {
        let existingTitles = Set(items.filter(\.isBuiltIn).map(\.title))
        let missing = StarterCatalog.all.filter { !existingTitles.contains($0.title) }
        guard !missing.isEmpty else { return }
        items.append(contentsOf: missing)
        defaults.removeObject(forKey: Self.removedBuiltInsKey)
        persist()
    }

    /// Re-seeds everything, used by Settings › 恢复初始盒子.
    func resetToRecommended() {
        items = StarterCatalog.all
        defaults.removeObject(forKey: Self.removedBuiltInsKey)
        persist()
    }

    // MARK: - Starter catalogue upkeep

    /// Brings the built-in cards in line with the shipped catalogue: an address that changed
    /// is refreshed in place, a starter card added since the last build appears once, and a
    /// card the user renamed, recoloured or moved keeps all of that. A card the user deleted
    /// or a custom card is left alone.
    private func syncWithCatalog() {
        let gone = removedBuiltInTitles()
        for index in items.indices where items[index].isBuiltIn {
            guard let latest = StarterCatalog.byTitle[items[index].title],
                  !gone.contains(items[index].title),
                  items[index].urlString != latest.urlString else { continue }
            items[index].urlString = latest.urlString
        }
        let presentTitles = Set(items.filter(\.isBuiltIn).map(\.title))
        for starter in StarterCatalog.all
        where !presentTitles.contains(starter.title) && !gone.contains(starter.title) {
            items.append(starter)
        }
        persist()
    }

    private func removedBuiltInTitles() -> Set<String> {
        Set(defaults.stringArray(forKey: Self.removedBuiltInsKey) ?? [])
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
    /// 免费版离线文件库名额，Pro 不限。
    static let freeOfflineLimit = 3
}
