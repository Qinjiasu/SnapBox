import UIKit

/// Draws the little icon that ends up on the Home Screen, so the installed
/// web clip carries the colour and symbol the user picked inside SnapBox.
enum WebClipIcon {

    @MainActor
    static func pngData(colorHex: String, symbolName: String, size: CGFloat = 180) -> Data? {
        guard size > 0 else { return nil }
        let canvas = CGSize(width: size, height: size)
        let renderer = UIGraphicsImageRenderer(size: canvas)

        let image = renderer.image { context in
            let cg = context.cgContext
            let rect = CGRect(origin: .zero, size: canvas)

            let base = UIColor(hexString: colorHex) ?? UIColor.systemOrange
            let light = base.mixed(with: .white, amount: 0.26)
            let deep = base.mixed(with: .black, amount: 0.14)

            cg.saveGState()
            UIBezierPath(roundedRect: rect, cornerRadius: size * 0.225).addClip()

            let locations: [CGFloat] = [0, 1]
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                         colors: [light.cgColor, deep.cgColor] as CFArray,
                                         locations: locations) {
                cg.drawLinearGradient(gradient,
                                      start: CGPoint(x: 0, y: 0),
                                      end: CGPoint(x: size, y: size),
                                      options: [])
            } else {
                cg.setFillColor(base.cgColor)
                cg.fill(rect)
            }
            cg.restoreGState()

            let configuration = UIImage.SymbolConfiguration(pointSize: size * 0.46, weight: .semibold)
            if let symbol = UIImage(systemName: symbolName, withConfiguration: configuration)?
                .withTintColor(.white, renderingMode: .alwaysOriginal) {
                let symbolSize = symbol.size
                let origin = CGPoint(x: (size - symbolSize.width) / 2,
                                     y: (size - symbolSize.height) / 2)
                symbol.draw(at: origin)
            }
        }

        return image.pngData()
    }
}
