import SwiftUI
import UIKit

/// Wraps the address of a shortcut for `.sheet(item:)`.
struct SafariTarget: Identifiable {
    let id = UUID()
    let url: URL
}

/// A prepared file (the .mobileconfig) handed to the system share sheet.
struct SharePayload: Identifiable {
    let id = UUID()
    let url: URL
}

struct ShareSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

/// Text (the voluntary recommend message) handed to the system share sheet.
struct TextSharePayload: Identifiable {
    let id = UUID()
    let text: String
}

struct ShareItemsSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
