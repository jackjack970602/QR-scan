import Foundation

nonisolated enum LibrariesWavePalette: String, Codable, CaseIterable, Identifiable, Sendable {
    case colorful, green, ocean, sunset, mono, custom
    var id: String { rawValue }
    var title: String {
        switch self {
        case .colorful: return "Цветная"
        case .green: return "Зелёная"
        case .ocean: return "Океан"
        case .sunset: return "Закат"
        case .mono: return "Моно"
        case .custom: return "Свой цвет"
        }
    }
}

// All defaults reproduce the liked upstream .vertical preset exactly.
nonisolated struct LibrariesWaveParameters: Codable, Equatable, Sendable {
    var intensity: Double = 1
    var brightness: Double = 1
    var palette: LibrariesWavePalette = .colorful
    var customRGB: UInt32 = 0x5C73FF
    var distortion: Double = 1
    var lensWidth: Double = 1
    var speed: Double = 1
    var blur: Double = 1
    var aberration: Double = 0.78
    var rimWidth: Double = 14
    var particles: Int = 64

    @MainActor var style: DistortionWaveStyle {
        let base = DistortionWaveStyle.vertical
        var result = base
        result.strength = min(1, base.strength * intensity)
        result.rimStrength = min(1, base.rimStrength * intensity)
        result.hairlineOpacity = min(1, base.hairlineOpacity * intensity)
        result.gatherGlow = min(2, base.gatherGlow * intensity)
        result.amplitude = base.amplitude * distortion
        result.pull = base.pull * distortion
        result.lensWidth = base.lensWidth * lensWidth
        result.blur = base.blur * blur
        result.aberration = aberration
        result.rimWidth = rimWidth
        result.particleCount = particles
        // Scale the whole life, including the edge colour and particles.
        result.anticipation = base.anticipation / speed
        result.travel = base.travel / speed
        result.linger = base.linger / speed
        result.rimFade = base.rimFade / speed
        result.hairlineLinger = base.hairlineLinger / speed
        result.hairlineFade = base.hairlineFade / speed
        result.particleLife = base.particleLife / speed
        result.palette = resolvedPalette
        return result
    }

    @MainActor var resolvedPalette: DistortionWavePalette {
        var result: DistortionWavePalette
        switch palette {
        case .colorful: result = .colorful
        case .green: result = .green
        case .ocean: result = .ocean
        case .sunset: result = .sunset
        case .mono: result = .mono
        case .custom: result = .single(DistortionWaveColor(hex: customRGB))
        }
        guard brightness != 1 else { return result }
        result.colors = result.colors.map(adjustBrightness)
        result.ahead = adjustBrightness(result.ahead)
        result.behind = adjustBrightness(result.behind)
        return result
    }

    @MainActor private func adjustBrightness(_ color: DistortionWaveColor) -> DistortionWaveColor {
        func channel(_ value: Double) -> Double {
            brightness <= 1 ? value * brightness : value + (255-value)*(brightness-1)
        }
        return DistortionWaveColor(channel(color.r), channel(color.g), channel(color.b))
    }

    func validate() throws {
        let values: [(Double, ClosedRange<Double>)] = [
            (intensity, 0...1.5), (brightness, 0.25...1.75), (distortion, 0...3),
            (lensWidth, 0.4...3), (speed, 0.5...2.5), (blur, 0...2),
            (aberration, 0...1.5), (rimWidth, 0...40)
        ]
        guard values.allSatisfy({ $0.0.isFinite && $0.1.contains($0.0) }),
              (0...200).contains(particles), customRGB <= 0xFFFFFF else {
            throw LibrariesWavePresetError.invalidParameters
        }
    }
}

nonisolated struct LibrariesWavePreset: Codable, Equatable, Sendable {
    var format = "qr-motion-scan.distortion-waves"
    var version = 1
    let parameters: LibrariesWaveParameters

    func encoded() throws -> Data {
        try validate()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(self)
    }

    static func decode(_ data: Data) throws -> LibrariesWavePreset {
        let preset: LibrariesWavePreset
        do { preset = try JSONDecoder().decode(Self.self, from: data) }
        catch { throw LibrariesWavePresetError.invalidFile }
        try preset.validate()
        return preset
    }

    private func validate() throws {
        guard format == "qr-motion-scan.distortion-waves" else { throw LibrariesWavePresetError.invalidFile }
        guard version == 1 else { throw LibrariesWavePresetError.unsupportedVersion }
        try parameters.validate()
    }
}

nonisolated enum LibrariesWavePresetError: LocalizedError {
    case invalidFile, unsupportedVersion, invalidParameters
    var errorDescription: String? {
        switch self {
        case .invalidFile: return "Выберите файл настроек Distortion Waves. Пресеты обычного сканера сюда не подходят."
        case .unsupportedVersion: return "Эта версия пресета не поддерживается."
        case .invalidParameters: return "В файле есть параметры вне допустимого диапазона. Настройки не изменены."
        }
    }
}
