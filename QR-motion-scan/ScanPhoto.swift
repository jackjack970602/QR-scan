import SwiftUI
import UIKit

struct ScanPhoto: View {
    let progress: Double
    let scanning: Bool
    let reduceMotion: Bool
    var effect = ScanEffectParameters()
    var fillsViewport = false
    private static let photo = UIImage(named: "ReceiptPhoto")

    var body: some View {
        GeometryReader { geo in
            let sourceSize = Self.photo?.size ?? geo.size
            let fit = min(geo.size.width / max(sourceSize.width, 1),
                          geo.size.height / max(sourceSize.height, 1))
            let imageSize = fillsViewport ? geo.size : CGSize(width: sourceSize.width * fit, height: sourceSize.height * fit)
            Group {
                if scanning, !reduceMotion, effect.distortion > 0,
                   let source = Self.photo?.cgImage,
                   let frame = scanLensFrame(source: source, size: imageSize, progress: progress, distortion: effect.distortion, width: effect.width) {
                    Image(decorative: frame, scale: 1)
                        .resizable().aspectRatio(contentMode: fillsViewport ? .fill : .fit)
                } else {
                    Image("ReceiptPhoto").resizable().aspectRatio(contentMode: fillsViewport ? .fill : .fit)
                }
            }
            .frame(width: imageSize.width, height: imageSize.height)
            .clipped()
            .overlay {
                if scanning && !reduceMotion {
                    ProximityScanGlow(progress: progress, effect: effect)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
            .background(.black)
        }
    }
}

// A soft light front inspired by the proximity animation, rather than a
// reproduction of Apple's private effect. The photo's lens and light share
// the same center, radius, and envelope so the highlight stays on the lens.
private struct ProximityScanGlow: View {
    let progress: Double
    let effect: ScanEffectParameters

    var body: some View {
        Canvas { context, size in
            let geometry = ScanWaveGeometry(width: size.width, height: size.height,
                                            progress: progress, widthMultiplier: effect.width)
            let envelope = geometry.envelope
            guard envelope > 0 else { return }
            let renderScale = size.height / 680
            let radius = CGFloat(geometry.radius)
            let center = CGFloat(geometry.center)
            var front = Path()
            front.move(to: CGPoint(x: -size.width * 0.08, y: geometry.frontY(at: -size.width * 0.08)))
            front.addQuadCurve(to: CGPoint(x: size.width * 1.08, y: geometry.frontY(at: size.width * 1.08)),
                               control: CGPoint(x: size.width/2, y: center+radius*0.25))
            let spectrum = Gradient(colors: [
                Color(red: 0.20, green: 0.40, blue: 1),
                Color(red: 0.44, green: 0.75, blue: 1),
                .white,
                Color(red: 0.78, green: 0.55, blue: 1),
                Color(red: 0.45, green: 0.28, blue: 1)
            ])
            let light = GraphicsContext.Shading.linearGradient(spectrum,
                startPoint: CGPoint(x: 0, y: center), endPoint: CGPoint(x: size.width, y: center))
            // Wide halo, luminous body, and a diffused white core.
            for (width, blur, opacity) in [(radius*1.7, radius*0.65, 0.30),
                                           (radius*0.65, radius*0.3, 0.46)] {
                var glow = context
                glow.opacity = min(1, envelope * opacity * effect.intensity)
                glow.addFilter(.blur(radius: blur))
                glow.stroke(front, with: light, style: StrokeStyle(lineWidth: width, lineCap: .round))
            }
            var core = context
            core.opacity = min(1, envelope * 0.42 * effect.intensity * effect.brightness)
            core.addFilter(.blur(radius: 8 * effect.width * renderScale))
            core.stroke(front, with: .color(.white), lineWidth: 9 * effect.width * effect.brightness * renderScale)
        }
        .hueRotation(.degrees((effect.hue - 0.62) * 360))
        .blendMode(.screen)
        .clipped()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

}
