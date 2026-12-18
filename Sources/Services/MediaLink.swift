import Foundation

/// How a pasted address should be treated.
enum MediaLinkKind: Equatable {
    case direct(MediaKind)
    case hls
    case webPage
    case invalid
}

/// Errors shown to the user while saving media.
enum MediaDownloadError: LocalizedError {
    case invalidLink
    case httpsOnly
    case invalidManifest
    case encryptedContent
    case emptyResponse
    case httpStatus(Int)
    case fileWriteFailed
    case cancelled

    var errorDescription: String? {
        switch self {
        case .invalidLink:
            return L10n.t("This link cannot be opened. Paste an authorized http(s) media link.")
        case .httpsOnly:
            return L10n.t("Please use an https link.")
        case .invalidManifest:
            return L10n.t("This is not a valid HLS playlist.")
        case .encryptedContent:
            return L10n.t("This stream is encrypted or DRM-protected and cannot be saved offline.")
        case .emptyResponse:
            return L10n.t("The server returned no content.")
        case .httpStatus(let code):
            return L10n.f("The server answered %ld. Try again later.", code)
        case .fileWriteFailed:
            return L10n.t("Could not write the file on this iPhone.")
        case .cancelled:
            return L10n.t("Download cancelled.")
        }
    }
}

/// Parsing helpers for the compliant offline media saver.
/// Only generic protocols are handled: MP4 / M4A direct links and HLS playlists.
/// No site-specific scripts and no DRM / encrypted-stream handling.
enum MediaLink {
    /// Accepts pasted addresses with or without a scheme; only http(s) survives.
    static func normalize(_ raw: String) -> URL? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.contains(" ") else { return nil }
        let candidate = trimmed.contains("://") ? trimmed : "https://" + trimmed
        guard let url = URL(string: candidate),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = url.host,
              host.contains(".") else {
            return nil
        }
        return url
    }

    /// Classifies a pasted address by its generic file extension.
    static func classify(_ url: URL) -> MediaLinkKind {
        let ext = url.pathExtension.lowercased()
        switch ext {
        case "m3u8":
            return .hls
        case "mp4", "m4v", "mov":
            return .direct(.video)
        case "m4a", "mp3", "aac", "wav":
            return .direct(.audio)
        default:
            return .webPage
        }
    }

    /// Maps a sniffed resource kind to a media kind.
    static func mediaKind(sniffed: String, url: URL) -> MediaKind {
        if sniffed == "audio" { return .audio }
        let ext = url.pathExtension.lowercased()
        if ["m4a", "mp3", "aac", "wav"].contains(ext) { return .audio }
        return .video
    }

    /// A readable title from the URL path when the page gives none.
    static func fallbackTitle(for url: URL, kind: MediaKind) -> String {
        let name = url.deletingPathExtension().lastPathComponent
            .replacingOccurrences(of: "_", with: " ")
            .replacingOccurrences(of: "-", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !name.isEmpty, name.lowercased() != "index", name.lowercased() != "master" {
            return String(name.prefix(60))
        }
        return kind == .video ? L10n.t("Saved video") : L10n.t("Saved audio")
    }
}
