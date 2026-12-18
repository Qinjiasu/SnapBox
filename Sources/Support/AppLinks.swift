import Foundation

/// Every outward-facing address in one place, easy to audit.
enum AppLinks {
    static let xProfile = "https://x.com/Qgg1688"
    static let site = "https://qinjiasu.github.io/SnapBox/"
    static let privacy = "https://qinjiasu.github.io/SnapBox/privacy-policy.html"
    static let support = "https://qinjiasu.github.io/SnapBox/support.html"
    static let mail = "suiyuangege@139.com"

    static var mailto: URL? {
        URL(string: "mailto:\(mail)?subject=SnapBox%20Feedback")
    }

    static var xURL: URL? { URL(string: xProfile) }
    static var siteURL: URL? { URL(string: site) }
    static var privacyURL: URL? { URL(string: privacy) }
    static var supportURL: URL? { URL(string: support) }
}

/// The fixed words used when recommending SnapBox to a friend.
/// Sharing is always voluntary: every feature stays available whether or not you share.
enum Invite {
    static var message: String {
        L10n.t("SnapBox — a clean web-app box: keep the sites you open once a day as tidy cards, make Home Screen icons right on this iPhone, save authorized MP4 / M4A / HLS links offline, and lock your private space with PIN and Face ID. https://qinjiasu.github.io/SnapBox/ · @Qgg1688")
    }
}
