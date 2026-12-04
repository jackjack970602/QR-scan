import Foundation

// Shared top-left coordinates for both the light front and the photo lens.
nonisolated struct ScanWaveGeometry {
    let width: Double
    let height: Double
    let progress: Double
    let widthMultiplier: Double

    var radius: Double { height * 0.085 * max(0.5, min(3, widthMultiplier)) }
    var center: Double { -radius + (height + radius * 2) * progress }
    var envelope: Double { ease(progress/0.12) * (1-ease((progress-0.85)/0.15)) }

    func frontY(at x: Double) -> Double {
        let t = (x / max(width, 1) + 0.08) / 1.16
        return center + radius * (-0.16 + 0.82 * t * (1-t))
    }

    private func ease(_ value: Double) -> Double {
        let t = min(1, max(0, value))
        return t*t*(3-2*t)
    }
}
