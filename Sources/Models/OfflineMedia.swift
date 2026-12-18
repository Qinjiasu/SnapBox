import Foundation

/// Whether a saved file is a video or audio item.
enum MediaKind: String, Codable, Hashable, Sendable {
    case video
    case audio

    var title: String {
        switch self {
        case .video: return L10n.t("Video")
        case .audio: return L10n.t("Audio")
        }
    }

    var symbolName: String {
        switch self {
        case .video: return "video.fill"
        case .audio: return "music.note"
        }
    }
}

/// One file kept in the offline library (inside the app's Documents folder).
struct OfflineMedia: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var title: String
    var fileName: String
    var kind: MediaKind
    var sourceURLString: String
    var fileSize: Int64
    var createdAt: Date
    var formatLabel: String

    var fileExtension: String {
        (fileName as NSString).pathExtension.lowercased()
    }
}
