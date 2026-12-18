import SwiftUI
import UIKit

/// A real UIKit blur used for the app-switcher shield.
struct BlurEffectView: UIViewRepresentable {
    var style: UIBlurEffect.Style = .systemThickMaterial

    func makeUIView(context: Context) -> UIVisualEffectView {
        let view = UIVisualEffectView(effect: UIBlurEffect(style: style))
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ uiView: UIVisualEffectView, context: Context) {
        uiView.effect = UIBlurEffect(style: style)
    }
}
