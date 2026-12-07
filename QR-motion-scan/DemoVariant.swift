import Foundation

nonisolated enum DemoVariant: String, CaseIterable, Identifiable, Hashable, Sendable {
    case original
    case cameraToReceipt

    var id: String { rawValue }
    var label: String { self == .original ? "Оригинал" : "Копия" }
    var title: String { self == .original ? "Distortion Waves" : "Камера → плашка" }
    var fileLabel: String { self == .original ? "Original" : "Camera-to-Receipt" }

    func storageKey(_ originalKey: String) -> String {
        self == .original ? originalKey : "prototype.cameraToReceipt." + originalKey
    }
}

nonisolated enum DemoVariantStorage {
    static let copiedFlag = "prototype.cameraToReceipt.initialized"
    static let settingKeys = [
        "scan.duration", "scan.waveIntensity", "scan.distortion", "scan.hue",
        "scan.brightness", "scan.width", "scan.librariesWaveExperiment", "scan.librariesWaveParameters"
    ]

    static func prepareCopy() {
        let defaults = UserDefaults.standard
        prepareCopy(read: { defaults.object(forKey: $0) }, write: { defaults.set($0, forKey: $1) })
    }

    // Copy once, including the saved Libraries.dev preset; later changes stay
    // independent. Original preference keys are never modified.
    static func prepareCopy(read: (String) -> Any?, write: (Any, String) -> Void) {
        guard read(copiedFlag) as? Bool != true else { return }
        for key in settingKeys {
            if let value = read(key) { write(value, DemoVariant.cameraToReceipt.storageKey(key)) }
        }
        write(true, copiedFlag)
    }
}
