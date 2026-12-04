import CoreImage
import CoreGraphics
import Foundation

// A bounded lens displacement rendered by Core Image, without custom Metal.
// A single smooth bump travels down the image; no periodic displacement/ripple.
private enum ScanLensContext {
    static let renderer = CIContext(options: [.cacheIntermediates: false])
}

func scanLensFrame(source: CGImage, size: CGSize, progress: Double, distortion: Double = 0.35, width: Double = 1) -> CGImage? {
    guard size.width > 0, size.height > 0 else { return nil }
    let input = CIImage(cgImage: source)
    let extent = input.extent
    let scale = max(size.width / extent.width, size.height / extent.height)
    let crop = CGRect(x: extent.midX - size.width / scale / 2,
                      y: extent.midY - size.height / scale / 2,
                      width: size.width / scale, height: size.height / scale)
    let geometry = ScanWaveGeometry(width: crop.width, height: crop.height,
                                    progress: progress, widthMultiplier: width)
    let sigma = geometry.radius * 0.6
    let gain = 0.70 * sqrt(max(0, min(1, distortion))) * geometry.envelope
    let amplitude = 0.4
    let displacementScale = gain * sigma * sigma / amplitude
    // Bitmap rows start at the TOP. CIImage's geometric origin is bottom-left,
    // but applying that flip to bitmap row indices reverses the scan direction.
    let topInset = extent.maxY - crop.maxY
    let height = source.height
    let mapWidth = min(source.width, 64)
    let centers = (0..<mapWidth).map { x in
        geometry.frontY(at: (Double(x)+0.5) * extent.width / Double(mapWidth) - crop.minX) + topInset
    }
    var map = [Float](repeating: 1, count: mapWidth * height * 4)
    for y in 0..<height {
        for x in 0..<mapWidth {
            let distance = Double(y) + 0.5 - centers[x]
            let bump = exp(-0.5 * pow(distance / sigma, 2))
            let value = Float(0.5 - amplitude * bump)
            let index = (y * mapWidth + x) * 4
            map[index] = value
            map[index+1] = value
            map[index+2] = value
        }
    }
    let data = map.withUnsafeBytes { Data($0) }
    let displacement = CIImage(bitmapData: data, bytesPerRow: mapWidth * 4 * MemoryLayout<Float>.size,
                               size: CGSize(width: mapWidth, height: height), format: .RGBAf,
                               colorSpace: nil)
        .transformed(by: CGAffineTransform(scaleX: extent.width / Double(mapWidth), y: 1))
        .clampedToExtent()
    let output = input.clampedToExtent().applyingFilter("CIDisplacementDistortion", parameters: [
        "inputDisplacementImage": displacement,
        kCIInputScaleKey: displacementScale
    ]).cropped(to: extent)
    // Keep the original bounds: switching the lens off must not reframe the photo.
    return ScanLensContext.renderer.createCGImage(output, from: extent)
}
