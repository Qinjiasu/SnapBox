import Foundation

enum WebClipError: LocalizedError {
    case emptyLabel
    case invalidURL
    case writeFailed

    var errorDescription: String? {
        switch self {
        case .emptyLabel: return L10n.t("请先填写图标名称")
        case .invalidURL: return L10n.t("链接格式不正确，请用 https:// 开头的完整网址")
        case .writeFailed: return L10n.t("生成描述文件失败，请重试")
        }
    }
}

/// Builds an unsigned Apple configuration profile that installs a web clip
/// on the Home Screen, straight from the phone. No server is involved.
enum WebClipBuilder {

    @MainActor
    static func writeProfileFile(label: String,
                                 url: URL,
                                 fullScreen: Bool,
                                 colorHex: String,
                                 symbolName: String) throws -> URL {
        let cleanLabel = label.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanLabel.isEmpty else { throw WebClipError.emptyLabel }

        let scheme = url.scheme?.lowercased() ?? ""
        guard scheme == "http" || scheme == "https", let host = url.host, !host.isEmpty else {
            throw WebClipError.invalidURL
        }

        let icon = WebClipIcon.pngData(colorHex: colorHex, symbolName: symbolName)
        let xml = profileXML(label: cleanLabel, url: url, fullScreen: fullScreen, iconData: icon)

        guard let data = xml.data(using: .utf8) else { throw WebClipError.writeFailed }

        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("SnapBox-\(safeFileName(cleanLabel)).mobileconfig")
        do {
            try data.write(to: fileURL, options: .atomic)
        } catch {
            throw WebClipError.writeFailed
        }
        return fileURL
    }

    static func profileXML(label: String, url: URL, fullScreen: Bool, iconData: Data?) -> String {
        let profileUUID = UUID().uuidString
        let payloadUUID = UUID().uuidString
        let safeLabel = xmlEscape(label)
        let safeURL = xmlEscape(url.absoluteString)
        let fullScreenTag = fullScreen ? "<true/>" : "<false/>"

        var iconBlock = ""
        if let iconData, !iconData.isEmpty {
            iconBlock = "\n\t\t\t<key>Icon</key>\n\t\t\t<data>\n\t\t\t"
                + iconData.base64EncodedString()
                + "\n\t\t\t</data>"
        }

        return """
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
\t<key>PayloadContent</key>
\t<array>
\t\t<dict>
\t\t\t<key>FullScreen</key>
\t\t\t\(fullScreenTag)
\t\t\t<key>IgnoreManifestScope</key>
\t\t\t<true/>
\t\t\t<key>IsRemovable</key>
\t\t\t<true/>
\t\t\t<key>Precomposed</key>
\t\t\t<true/>
\t\t\t<key>Label</key>
\t\t\t<string>\(safeLabel)</string>
\t\t\t<key>URL</key>
\t\t\t<string>\(safeURL)</string>\(iconBlock)
\t\t\t<key>PayloadDescription</key>
\t\t\t<string>由 SnapBox 在本机生成的网页快捷图标</string>
\t\t\t<key>PayloadDisplayName</key>
\t\t\t<string>\(safeLabel)</string>
\t\t\t<key>PayloadIdentifier</key>
\t\t\t<string>com.qgg.snapbox.webclip.\(payloadUUID)</string>
\t\t\t<key>PayloadType</key>
\t\t\t<string>com.apple.webClip.managed</string>
\t\t\t<key>PayloadUUID</key>
\t\t\t<string>\(payloadUUID)</string>
\t\t\t<key>PayloadVersion</key>
\t\t\t<integer>1</integer>
\t\t</dict>
\t</array>
\t<key>PayloadDescription</key>
\t<string>把 \(safeLabel) 放到主屏幕，只包含名称、网址与图标。</string>
\t<key>PayloadDisplayName</key>
\t<string>SnapBox · \(safeLabel)</string>
\t<key>PayloadIdentifier</key>
\t<string>com.qgg.snapbox.profile.\(profileUUID)</string>
\t<key>PayloadOrganization</key>
\t<string>SnapBox</string>
\t<key>PayloadRemovalDisallowed</key>
\t<false/>
\t<key>PayloadType</key>
\t<string>Configuration</string>
\t<key>PayloadUUID</key>
\t<string>\(profileUUID)</string>
\t<key>PayloadVersion</key>
\t<integer>1</integer>
</dict>
</plist>
"""
    }

    static func xmlEscape(_ value: String) -> String {
        value
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&apos;")
    }

    static func safeFileName(_ label: String) -> String {
        let invalid = CharacterSet(charactersIn: "/\\?%*|\"<>:")
        let cleaned = label.components(separatedBy: invalid).joined(separator: "_")
        let trimmed = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "WebClip" : String(trimmed.prefix(40))
    }
}
