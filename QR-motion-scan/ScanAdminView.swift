import SwiftUI
import UniformTypeIdentifiers

struct ScanAdminView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var duration: Double
    @Binding var intensity: Double
    @Binding var distortion: Double
    @Binding var hue: Double
    @Binding var brightness: Double
    @Binding var width: Double
    @Binding var librariesWaveEnabled: Bool

    @State private var exportDocument: ScanPresetDocument?
    @State private var exporting = false
    @State private var importing = false
    @State private var fileError: String?
    @State private var saveStatus: String?

    private var effect: ScanEffectParameters {
        ScanEffectParameters(intensity: intensity, distortion: distortion,
                             hue: hue, brightness: brightness, width: width)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScanEffectPreview(effect: effect, duration: duration)
                    .padding(.vertical, 12)
                Form {
                    Section {
                        Toggle("Distortion Waves", isOn: $librariesWaveEnabled)
                    } header: {
                        Text("Эксперимент Libraries.dev")
                    } footer: {
                        Text("Включено: кнопка съёмки запускает цветной переход в карточки. Выключено: прежний сканер. Параметры ниже и превью относятся к прежнему сканеру; эксперимент использует стандартный стиль vertical / colorful библиотеки.")
                    }
                    Section {
                        Button {
                            do {
                                let preset = ScanPreset(effect: effect, duration: duration)
                                exportDocument = ScanPresetDocument(data: try preset.encoded())
                                exporting = true
                            } catch { fileError = error.localizedDescription }
                        } label: {
                            Label("Сохранить настройки в файл", systemImage: "square.and.arrow.up")
                        }
                        Button { importing = true } label: {
                            Label("Загрузить настройки из файла", systemImage: "square.and.arrow.down")
                        }
                        if let saveStatus {
                            Text(saveStatus).font(.caption).foregroundStyle(.secondary)
                        }
                    } header: {
                        Text("Мои настройки")
                    } footer: {
                        Text("Сохраните файл в iCloud Drive или другую папку вне демки. После переустановки его можно загрузить обратно. В файл входят все шесть параметров.")
                    }
                    Section {
                        parameter("Интенсивность волны", value: $intensity, range: 0...1.5,
                                  display: percent(intensity))
                        parameter("Яркость", value: $brightness, range: 0...2,
                                  display: percent(brightness))
                    } header: {
                        Text("Свет")
                    } footer: {
                        Text("Интенсивность меняет силу цветной волны. Яркость усиливает её белое свечение; экспозиция фото остаётся прежней.")
                    }
                    Section("Цвет волны") {
                        VStack(spacing: 10) {
                            HStack {
                                Text("Оттенок")
                                Spacer()
                                Circle().fill(Color(hue: hue, saturation: 0.75, brightness: 1))
                                    .frame(width: 20, height: 20).accessibilityHidden(true)
                                Text("\(Int(hue * 360))°").monospacedDigit().foregroundStyle(.secondary)
                            }
                            Slider(value: $hue, in: 0...1)
                                .tint(Color(hue: hue, saturation: 0.75, brightness: 0.8))
                                .accessibilityLabel("Оттенок волны")
                            LinearGradient(colors: stride(from: 0.0, through: 1.0, by: 0.1).map {
                                Color(hue: $0, saturation: 0.8, brightness: 1)
                            }, startPoint: .leading, endPoint: .trailing)
                            .frame(height: 5).clipShape(Capsule()).accessibilityHidden(true)
                        }
                        HStack(spacing: 8) {
                            huePreset("Синий", value: 0.62)
                            huePreset("Лиловый", value: 0.78)
                            huePreset("Тёплый", value: 0.06)
                            huePreset("Мятный", value: 0.43)
                        }
                    }
                    Section {
                        parameter("Интенсивность искажения", value: $distortion, range: 0...1,
                                  display: percent(distortion))
                    } header: {
                        Text("Линза")
                    } footer: {
                        Text("0% — без искажения, 100% — выраженная увеличивающая линза. Световую волну и линзу можно настраивать независимо.")
                    }
                    Section("Движение") {
                        parameter("Ширина волны", value: $width, range: 0.5...3,
                                  display: percent(width))
                        parameter("Длительность скана", value: $duration, range: 0.4...3,
                                  display: String(format: "%.2f с", duration))
                    }
                    Section {
                        Button("Вернуть исходные настройки", role: .destructive) {
                            let defaults = ScanEffectParameters()
                            intensity = defaults.intensity
                            distortion = defaults.distortion
                            hue = defaults.hue
                            brightness = defaults.brightness
                            width = defaults.width
                            duration = 1.2
                        }
                    } footer: {
                        Text("Изменения применяются сразу и сохраняются автоматически.")
                    }
                }
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Настройки сканера")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.light)
        .fileExporter(isPresented: $exporting, document: exportDocument,
                      contentType: .json, defaultFilename: presetFilename) { result in
            switch result {
            case .success: saveStatus = "Настройки сохранены в файл."
            case .failure(let error): reportFileError(error)
            }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json],
                      allowsMultipleSelection: false) { result in
            do {
                guard let url = try result.get().first else { return }
                let accessed = url.startAccessingSecurityScopedResource()
                defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                let preset = try ScanPreset.decode(Data(contentsOf: url))
                // Validate the entire file before changing any live settings.
                intensity = preset.effect.intensity
                distortion = preset.effect.distortion
                hue = preset.effect.hue
                brightness = preset.effect.brightness
                width = preset.effect.width
                duration = preset.duration
                saveStatus = "Настройки загружены из файла."
            } catch { reportFileError(error) }
        }
        .alert("Не удалось сохранить или загрузить настройки", isPresented: Binding(
            get: { fileError != nil }, set: { if !$0 { fileError = nil } }
        )) {
            Button("Понятно", role: .cancel) { fileError = nil }
        } message: { Text(fileError ?? "") }
    }

    private var presetFilename: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd-HHmmss"
        return "Scan-effect-" + formatter.string(from: Date())
    }

    private func reportFileError(_ error: Error) {
        let cocoa = error as NSError
        guard !(cocoa.domain == NSCocoaErrorDomain && cocoa.code == CocoaError.userCancelled.rawValue) else { return }
        fileError = error.localizedDescription
    }

    private func percent(_ value: Double) -> String { "\(Int((value * 100).rounded()))%" }

    private func parameter(_ title: String, value: Binding<Double>, range: ClosedRange<Double>, display: String) -> some View {
        VStack(spacing: 6) {
            HStack {
                Text(title)
                Spacer()
                Text(display).monospacedDigit().foregroundStyle(.secondary)
            }
            Slider(value: value, in: range)
                .accessibilityLabel(title)
                .accessibilityValue(display)
        }.padding(.vertical, 4)
    }

    private func huePreset(_ title: String, value: Double) -> some View {
        Button { hue = value } label: {
            Text(title).font(.caption)
                .frame(maxWidth: .infinity).padding(.vertical, 9)
                .background(Color(hue: value, saturation: 0.6, brightness: 0.95).opacity(0.18), in: Capsule())
                .overlay(Capsule().strokeBorder(.blue.opacity(abs(hue-value) < 0.01 ? 1 : 0), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(abs(hue-value) < 0.01 ? .isSelected : [])
    }
}

private struct ScanEffectPreview: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    let effect: ScanEffectParameters
    let duration: Double
    @State private var cycleStart = Date()
    @State private var pausedAt: Date?

    var body: some View {
        VStack(spacing: 10) {
            TimelineView(.animation(minimumInterval: 1.0/30, paused: pausedAt != nil || reduceMotion || scenePhase != .active)) { clock in
                let elapsed = max(0, (pausedAt ?? clock.date).timeIntervalSince(cycleStart))
                let progress = min(1, elapsed.truncatingRemainder(dividingBy: duration + 0.5) / duration)
                ScanPhoto(progress: progress, scanning: progress < 1,
                          reduceMotion: reduceMotion, effect: effect)
                    .frame(width: 126, height: 220)
                    .overlay { Color.black.opacity(0.06).allowsHitTesting(false) }
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            HStack(spacing: 24) {
                Button {
                    if let paused = pausedAt {
                        cycleStart = cycleStart.addingTimeInterval(Date().timeIntervalSince(paused))
                        pausedAt = nil
                    } else {
                        pausedAt = Date()
                    }
                } label: {
                    Label(pausedAt == nil ? "Пауза" : "Продолжить",
                          systemImage: pausedAt == nil ? "pause.fill" : "play.fill")
                }
                Button {
                    cycleStart = Date()
                    pausedAt = nil
                } label: {
                    Label("Повторить", systemImage: "arrow.clockwise")
                }
            }
            .font(.caption)
            .buttonStyle(.plain)
            .disabled(reduceMotion)
            if reduceMotion {
                Text("Эффект скрыт: включено «Уменьшение движения».")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .onChange(of: duration) { _, _ in
            cycleStart = Date()
            if pausedAt != nil { pausedAt = cycleStart }
        }
    }
}
