import SwiftUI
import UniformTypeIdentifiers
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

struct LibrariesWaveAdminView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var parameters: LibrariesWaveParameters
    @Binding var isEnabled: Bool
    var variant: DemoVariant = .original
    @State private var document: ScanPresetDocument?
    @State private var exporting = false
    @State private var importing = false
    @State private var fileError: String?
    @State private var status: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                LibrariesWavePreview(parameters: parameters, variant: variant).padding(.vertical, 10)
                Form {
                    Section {
                        Toggle("Distortion Waves", isOn: $isEnabled)
                    } footer: {
                        Text("Выключение возвращает прежний сканер. Его настройки хранятся отдельно.")
                    }
                    Section("Свет и цвет") {
                        control("Интенсивность свечения", value: $parameters.intensity, range: 0...1.5,
                                display: percent(parameters.intensity))
                        control("Яркость палитры", value: $parameters.brightness, range: 0.25...1.75,
                                display: percent(parameters.brightness))
                        Picker("Палитра", selection: $parameters.palette) {
                            ForEach(LibrariesWavePalette.allCases) { palette in
                                Text(palette.title).tag(palette)
                            }
                        }
                        HStack(spacing: 5) {
                            ForEach(Array(parameters.resolvedPalette.colors.enumerated()), id: \.offset) { _, color in
                                Capsule().fill(Color(red: color.r/255, green: color.g/255, blue: color.b/255))
                                    .frame(height: 15)
                            }
                        }.accessibilityLabel("Цвета выбранной палитры")
                        if parameters.palette == .custom {
                            ColorPicker("Свой цвет", selection: customColor, supportsOpacity: false)
                            Text(String(format: "#%06X", parameters.customRGB))
                                .font(.caption.monospaced()).foregroundStyle(.secondary)
                        }
                    }
                    Section {
                        control("Distortion", value: $parameters.distortion, range: 0...3,
                                display: percent(parameters.distortion))
                        control("Ширина линзы", value: $parameters.lensWidth, range: 0.4...3,
                                display: percent(parameters.lensWidth))
                        control("Размытие", value: $parameters.blur, range: 0...2,
                                display: percent(parameters.blur))
                        control("Цветные края", value: $parameters.aberration, range: 0...1.5,
                                display: percent(parameters.aberration))
                    } header: {
                        Text("Линза")
                    } footer: {
                        Text("Distortion меняет изгиб экрана и притяжение к кнопке. При 0% геометрия не искажается; размытие и цвет можно настраивать независимо.")
                    }
                    Section {
                        control("Скорость", value: $parameters.speed, range: 0.5...2.5,
                                display: String(format: "%.2f×", parameters.speed))
                        HStack {
                            Text("Полная длительность")
                            Spacer()
                            Text(String(format: "≈ %.2f с", parameters.style.duration))
                                .monospacedDigit().foregroundStyle(.secondary)
                        }
                        control("Свечение по краям", value: $parameters.rimWidth, range: 0...40,
                                display: String(format: "%.0f pt", parameters.rimWidth))
                        Stepper(value: $parameters.particles, in: 0...200, step: 8) {
                            HStack {
                                Text("Частицы")
                                Spacer()
                                Text("\(parameters.particles)").monospacedDigit().foregroundStyle(.secondary)
                            }
                        }
                    } header: {
                        Text("Движение и детали")
                    } footer: {
                        Text("Скорость меняет весь переход, включая затухание краёв. 0 частиц полностью убирает искры.")
                    }
                    Section {
                        Button {
                            do {
                                document = ScanPresetDocument(data: try LibrariesWavePreset(parameters: parameters).encoded())
                                exporting = true
                            } catch { fileError = error.localizedDescription }
                        } label: {
                            Label("Сохранить настройки в файл", systemImage: "square.and.arrow.up")
                        }
                        Button { importing = true } label: {
                            Label("Загрузить настройки из файла", systemImage: "square.and.arrow.down")
                        }
                        if let status { Text(status).font(.caption).foregroundStyle(.secondary) }
                    } header: {
                        Text("Мои настройки Distortion Waves")
                    } footer: {
                        Text("Все параметры сохраняются автоматически. Для переноса после переустановки экспортируйте файл в iCloud Drive или папку вне демки.")
                    }
                    Section {
                        Button("Сбросить к исходному эффекту", role: .destructive) {
                            parameters = LibrariesWaveParameters()
                            status = nil
                        }
                    } footer: {
                        Text("Вернёт ту версию эффекта, которая понравилась, со стандартной цветной палитрой.")
                    }
                }
            }
            .navigationTitle("Distortion Waves")
            #if os(iOS) || os(visionOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Готово") { dismiss() } }
            }
        }
        .preferredColorScheme(.light)
        .fileExporter(isPresented: $exporting, document: document, contentType: .json,
                      defaultFilename: filename) { result in
            switch result {
            case .success: status = "Настройки Distortion Waves сохранены в файл."
            case .failure(let error): report(error)
            }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json], allowsMultipleSelection: false) { result in
            do {
                guard let url = try result.get().first else { return }
                let accessed = url.startAccessingSecurityScopedResource()
                defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                let preset = try LibrariesWavePreset.decode(Data(contentsOf: url))
                parameters = preset.parameters
                status = "Настройки Distortion Waves загружены."
            } catch { report(error) }
        }
        .alert("Не удалось сохранить или загрузить настройки", isPresented: Binding(
            get: { fileError != nil }, set: { if !$0 { fileError = nil } }
        )) {
            Button("Понятно", role: .cancel) { fileError = nil }
        } message: { Text(fileError ?? "") }
    }

    private var filename: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd-HHmmss"
        return "Distortion-Waves-" + variant.fileLabel + "-" + formatter.string(from: Date())
    }
    private func report(_ error: Error) {
        let cocoa = error as NSError
        guard !(cocoa.domain == NSCocoaErrorDomain && cocoa.code == CocoaError.userCancelled.rawValue) else { return }
        fileError = error.localizedDescription
    }
    private func percent(_ value: Double) -> String { "\(Int((value*100).rounded()))%" }
    private func control(_ title: String, value: Binding<Double>, range: ClosedRange<Double>, display: String) -> some View {
        VStack(spacing: 6) {
            HStack {
                Text(title)
                Spacer()
                Text(display).monospacedDigit().foregroundStyle(.secondary)
            }
            Slider(value: value, in: range).accessibilityLabel(title).accessibilityValue(display)
        }.padding(.vertical, 4)
    }
    private var customColor: Binding<Color> {
        Binding(get: {
            let rgb = parameters.customRGB
            return Color(red: Double((rgb >> 16)&255)/255,
                         green: Double((rgb >> 8)&255)/255, blue: Double(rgb&255)/255)
        }, set: { color in
            #if canImport(UIKit)
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 1
            guard UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a) else { return }
            #elseif canImport(AppKit)
            guard let resolved = NSColor(color).usingColorSpace(.deviceRGB) else { return }
            let r = resolved.redComponent, g = resolved.greenComponent, b = resolved.blueComponent
            #endif
            func byte(_ value: CGFloat) -> UInt32 { UInt32((max(0, min(1, value))*255).rounded()) }
            parameters.customRGB = (byte(r) << 16) | (byte(g) << 8) | byte(b)
        })
    }
}
