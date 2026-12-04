import Foundation

nonisolated struct ScanPreset: Codable, Equatable, Sendable {
    var version = 1
    let effect: ScanEffectParameters
    let duration: Double

    func encoded() throws -> Data {
        try validate()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(self)
    }

    static func decode(_ data: Data) throws -> ScanPreset {
        let preset = try JSONDecoder().decode(ScanPreset.self, from: data)
        try preset.validate()
        return preset
    }

    private func validate() throws {
        guard version == 1 else { throw ScanPresetError.unsupportedVersion }
        let values: [(Double, ClosedRange<Double>)] = [
            (effect.intensity, 0...1.5), (effect.distortion, 0...1),
            (effect.hue, 0...1), (effect.brightness, 0...2),
            (effect.width, 0.5...3), (duration, 0.4...3)
        ]
        guard values.allSatisfy({ $0.0.isFinite && $0.1.contains($0.0) }) else {
            throw ScanPresetError.invalidParameters
        }
    }
}

nonisolated enum ScanPresetError: LocalizedError {
    case unsupportedVersion
    case invalidParameters

    var errorDescription: String? {
        switch self {
        case .unsupportedVersion: return "Эта версия файла настроек не поддерживается."
        case .invalidParameters: return "В файле есть параметры вне допустимого диапазона. Настройки не изменены."
        }
    }
}
