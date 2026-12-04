import Foundation

nonisolated struct ScanEffectParameters: Equatable, Codable, Sendable {
    var intensity: Double = 1
    var distortion: Double = 0.35
    var hue: Double = 0.62
    var brightness: Double = 1
    var width: Double = 1
}
