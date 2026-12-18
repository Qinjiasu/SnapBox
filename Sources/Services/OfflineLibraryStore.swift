import Foundation
import Combine

/// The offline media library kept inside the app's Documents folder.
/// Nothing is uploaded and nothing leaves this iPhone unless the user exports it.
@MainActor
final class OfflineLibraryStore: ObservableObject {
    @Published private(set) var items: [OfflineMedia] = []

    private let fileManager = FileManager.default
    private let directory: URL
    private let indexURL: URL

    init() {
        let docs = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        directory = docs.appendingPathComponent("SnapBoxLibrary", isDirectory: true)
        indexURL = directory.appendingPathComponent("library.json")
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        load()
        removeOrphanFiles()
    }

    // MARK: - Reads

    func url(for item: OfflineMedia) -> URL {
        directory.appendingPathComponent(item.fileName)
    }

    func exists(_ item: OfflineMedia) -> Bool {
        fileManager.fileExists(atPath: url(for: item).path)
    }

    var totalBytes: Int64 {
        items.reduce(0) { $0 + $1.fileSize }
    }

    func filtered(_ kind: MediaKind?) -> [OfflineMedia] {
        guard let kind else { return items }
        return items.filter { $0.kind == kind }
    }

    func canAdd(isPro: Bool) -> Bool {
        isPro || items.count < SnapBoxLimits.freeOfflineLimit
    }

    // MARK: - Writes

    /// Moves a finished download into the library and records it.
    @discardableResult
    func adopt(tempURL: URL,
               title: String,
               kind: MediaKind,
               sourceURLString: String,
               preferredExtension: String?) -> OfflineMedia? {
        let rawExt = (preferredExtension?.isEmpty == false ? preferredExtension! : tempURL.pathExtension)
        let ext = rawExt.lowercased().isEmpty ? "mp4" : rawExt.lowercased()
        let cleanTitle = Self.cleanTitle(title, fallback: MediaLink.fallbackTitle(for: URL(string: sourceURLString) ?? tempURL, kind: kind))
        let (fileName, destination) = nextDestination(title: cleanTitle, ext: ext)

        do {
            try? fileManager.removeItem(at: destination)
            try fileManager.moveItem(at: tempURL, to: destination)
            let attributes = try? fileManager.attributesOfItem(atPath: destination.path)
            let size = (attributes?[.size] as? NSNumber)?.int64Value ?? 0
            let item = OfflineMedia(id: UUID(),
                                    title: cleanTitle,
                                    fileName: fileName,
                                    kind: kind,
                                    sourceURLString: sourceURLString,
                                    fileSize: size,
                                    createdAt: Date(),
                                    formatLabel: Self.formatLabel(ext: ext, source: sourceURLString))
            items.insert(item, at: 0)
            persist()
            return item
        } catch {
            return nil
        }
    }

    func delete(_ item: OfflineMedia) {
        try? fileManager.removeItem(at: url(for: item))
        items.removeAll { $0.id == item.id }
        persist()
    }

    // MARK: - Naming & storage

    private func nextDestination(title: String, ext: String) -> (String, URL) {
        let base = Self.fileBase(from: title)
        var candidate = "\(base).\(ext)"
        var index = 2
        while fileManager.fileExists(atPath: directory.appendingPathComponent(candidate).path) {
            candidate = "\(base)-\(index).\(ext)"
            index += 1
        }
        return (candidate, directory.appendingPathComponent(candidate))
    }

    private static func cleanTitle(_ title: String, fallback: String) -> String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? fallback : String(trimmed.prefix(80))
    }

    private static func fileBase(from title: String) -> String {
        let invalid = CharacterSet(charactersIn: "/\\?%*|\"<>:\n\r\t")
        let cleaned = title.components(separatedBy: invalid).joined(separator: "_")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let base = cleaned.isEmpty ? "SnapBox" : String(cleaned.prefix(50))
        return base
    }

    private static func formatLabel(ext: String, source: String) -> String {
        let lower = ext.lowercased()
        if lower == "ts" || source.lowercased().contains(".m3u8") {
            return "HLS"
        }
        return lower.uppercased()
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        try? data.write(to: indexURL, options: .atomic)
    }

    private func load() {
        guard let data = try? Data(contentsOf: indexURL),
              let decoded = try? JSONDecoder().decode([OfflineMedia].self, from: data) else {
            items = []
            return
        }
        items = decoded.filter { fileManager.fileExists(atPath: directory.appendingPathComponent($0.fileName).path) }
    }

    /// Drops files that are no longer referenced (for example after an interrupted write).
    private func removeOrphanFiles() {
        let known = Set(items.map(\.fileName)).union(["library.json"])
        guard let files = try? fileManager.contentsOfDirectory(atPath: directory.path) else { return }
        for file in files where !known.contains(file) {
            try? fileManager.removeItem(at: directory.appendingPathComponent(file))
        }
    }
}
