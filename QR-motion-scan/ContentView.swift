import SwiftUI
import UIKit

private func unit(_ x: Double) -> Double { min(1, max(0, x)) }
private func smooth(_ x: Double) -> Double { let t = unit(x); return t*t*(3-2*t) }

struct ContentView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var started: Date?
    @State private var finished = false
    @State private var settings = false
    @State private var showDemoNotice = false
    @AppStorage("scan.duration") private var scanTime = 1.2
    @AppStorage("scan.waveIntensity") private var waveIntensity = 1.0
    @AppStorage("scan.distortion") private var distortion = 0.35
    @AppStorage("scan.hue") private var waveHue = 0.62
    @AppStorage("scan.brightness") private var waveBrightness = 1.0
    @AppStorage("scan.width") private var waveWidth = 1.0
    @AppStorage("scan.librariesWaveExperiment") private var librariesWaveEnabled = true
    @AppStorage("scan.librariesWaveParameters") private var librariesWaveData = Data()
    @State private var librariesRevealed = false
    @State private var librariesWaveID = UUID()
    @State private var shutterFrame = CGRect.zero
    @State private var shutterTouch: CGPoint?
    @State private var resolveTime = 0.55
    @State private var task: Task<Void, Never>?

    private let variant: DemoVariant
    private let onExitDemo: () -> Void

    init(variant: DemoVariant = .original, onExitDemo: @escaping () -> Void = {}) {
        self.variant = variant
        self.onExitDemo = onExitDemo
        DemoVariantStorage.prepareCopy()
        _scanTime = AppStorage(wrappedValue: 1.2, variant.storageKey("scan.duration"))
        _waveIntensity = AppStorage(wrappedValue: 1.0, variant.storageKey("scan.waveIntensity"))
        _distortion = AppStorage(wrappedValue: 0.35, variant.storageKey("scan.distortion"))
        _waveHue = AppStorage(wrappedValue: 0.62, variant.storageKey("scan.hue"))
        _waveBrightness = AppStorage(wrappedValue: 1.0, variant.storageKey("scan.brightness"))
        _waveWidth = AppStorage(wrappedValue: 1.0, variant.storageKey("scan.width"))
        _librariesWaveEnabled = AppStorage(wrappedValue: true, variant.storageKey("scan.librariesWaveExperiment"))
        _librariesWaveData = AppStorage(wrappedValue: Data(), variant.storageKey("scan.librariesWaveParameters"))
    }

    var body: some View {
        GeometryReader { geo in
            if librariesWaveEnabled {
                librariesStage(geo)
                    .preferredColorScheme(variant == .cameraToReceipt ? .dark : (librariesRevealed ? .light : .dark))
            } else {
                TimelineView(.animation(paused: started == nil || finished)) { clock in
                    let elapsed = started.map { max(0, clock.date.timeIntervalSince($0)) } ?? 0
                    let transition = reduceMotion ? 0.15 : 0.34
                    let end = scanEnd + transition
                    let t = finished ? end : elapsed
                    let active = started != nil
                    let fade = active ? smooth((t-scanEnd)/transition) : 0
                    ZStack {
                        Color.black.ignoresSafeArea()
                        camera(active: active, elapsed: t, fade: fade, safeTop: geo.safeAreaInsets.top, safeBottom: geo.safeAreaInsets.bottom)
                            .ignoresSafeArea(edges: .top)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .preferredColorScheme(.dark)
                }
            }
        }
        .sheet(isPresented: $settings) {
            if librariesWaveEnabled {
                LibrariesWaveAdminView(parameters: librariesWaveBinding, isEnabled: $librariesWaveEnabled, variant: variant)
            } else {
                ScanAdminView(duration: $scanTime, intensity: $waveIntensity,
                              distortion: $distortion, hue: $waveHue,
                              brightness: $waveBrightness, width: $waveWidth, librariesWaveEnabled: $librariesWaveEnabled, variant: variant)
            }
        }
        .alert("Демо-прототип", isPresented: $showDemoNotice) { Button("Повторить", action: reset); Button("Закрыть", role: .cancel) {} } message: { Text("Это лаборатория анимации. Создание QR и выход в основное приложение пока не подключены.") }
        .onDisappear { task?.cancel() }
        .onChange(of: librariesWaveEnabled) { _, _ in reset() }
    }

    private var effect: ScanEffectParameters {
        ScanEffectParameters(intensity: waveIntensity, distortion: distortion,
                             hue: waveHue, brightness: waveBrightness, width: waveWidth)
    }

    private var librariesWaveParameters: LibrariesWaveParameters {
        (try? LibrariesWavePreset.decode(librariesWaveData).parameters) ?? LibrariesWaveParameters()
    }

    private var librariesWaveBinding: Binding<LibrariesWaveParameters> {
        Binding(get: { librariesWaveParameters }, set: { parameters in
            if let data = try? LibrariesWavePreset(parameters: parameters).encoded() {
                librariesWaveData = data
            }
        })
    }

    private let controlsFadeTime = 0.22
    private var scanEnd: Double { controlsFadeTime + scanTime }

    private func librariesStage(_ geo: GeometryProxy) -> some View {
        let insets = geo.safeAreaInsets
        let fullSize = CGSize(width: geo.size.width, height: geo.size.height+insets.top+insets.bottom)
        return DistortionWave(isRevealed: librariesRevealed, source: shutterFrame, focus: shutterTouch, style: librariesWaveParameters.style) {
            ZStack(alignment: .top) {
                Color.black
                camera(active: false, elapsed: 0, fade: 0, safeTop: insets.top, safeBottom: insets.bottom)
                    .frame(width: fullSize.width, height: fullSize.height-insets.bottom)
            }.frame(width: fullSize.width, height: fullSize.height)
        } revealed: {
            if variant == .original {
                LibrariesWaveReceipt(safeTop: insets.top, safeBottom: insets.bottom,
                                     goBack: returnToCamera, openSettings: { settings = true })
            } else {
                CameraToReceiptDestination(safeTop: insets.top, safeBottom: insets.bottom,
                                           goBack: returnToCamera, openSettings: { settings = true })
            }
        }
        .id(librariesWaveID)
        .frame(width: fullSize.width, height: fullSize.height)
        .coordinateSpace(name: "libraries.wave")
        .offset(y: -insets.top)
    }

    private func start() {
        if librariesWaveEnabled {
            librariesRevealed = true
            return
        }
        guard started == nil else { return }
        finished = false
        started = Date()
        let seconds = scanEnd + (reduceMotion ? 0.15 : 0.34)
        task = Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            guard !Task.isCancelled else { return }
            finished = true
        }
    }
    private func returnToCamera() {
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            librariesRevealed = false
            // Mount a fresh wave at rest instead of animating the old one backwards.
            librariesWaveID = UUID()
        }
    }

    private func reset() { task?.cancel(); started = nil; finished = false; returnToCamera() }

    private func camera(active: Bool, elapsed: Double, fade: Double, safeTop: CGFloat, safeBottom: CGFloat) -> some View {
        GeometryReader { g in
            ZStack(alignment: .top) {
                Color.black.ignoresSafeArea()
                let scanProgress = unit((elapsed-controlsFadeTime)/scanTime)
                ScanPhoto(progress: scanProgress,
                          scanning: active && elapsed >= controlsFadeTime && elapsed < scanEnd,
                          reduceMotion: reduceMotion, effect: effect, fillsViewport: true)
                    // Figma: 375 x 812 screen, camera spans y = 0...722.
                    // This reader extends under the status bar but excludes the bottom safe area.
                    .frame(width: g.size.width, height: (g.size.height + safeBottom) * (722.0 / 812.0))
                    .clipped()
                    .overlay { Color.black.opacity(0.06) }

                if !active || elapsed < controlsFadeTime {
                    VStack(spacing: 0) {
                        ZStack {
                            Text("Умная камера").font(.system(size: 20, weight: .semibold))
                            HStack { Button { settings = true } label: { Image(systemName: "slider.horizontal.3").frame(width: 44, height: 44) }.accessibilityLabel("Настройки анимации"); Spacer(); Button(action: onExitDemo) { Image(systemName: "xmark").frame(width: 44, height: 44) }.accessibilityLabel("К списку демо") }
                        }.padding(.horizontal, 12).padding(.top, safeTop + 8)
                        Spacer()
                        ScanCorners().stroke(.white.opacity(0.65), style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
                            .frame(width: g.size.width * 0.73, height: g.size.width * 0.71)
                        Spacer()
                        Text("Можем распознать QR-код,\nквитанцию и номер телефона")
                            .font(.system(size: 13, weight: .medium)).multilineTextAlignment(.center)
                            .padding(10).background(.black.opacity(0.47), in: RoundedRectangle(cornerRadius: 12))
                        HStack {
                            Image(systemName: "paperclip").frame(width: 44, height: 44).background(.black.opacity(0.4), in: Circle())
                            Spacer()
                            Button(action: start) { Circle().fill(.white.opacity(0.85)).padding(5).overlay { Circle().strokeBorder(.white, lineWidth: 3) }.frame(width: 58, height: 58) }.accessibilityLabel("Сфотографировать чек")
                                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("libraries.wave")) } action: { frame in
                                    if librariesWaveEnabled { shutterFrame = frame }
                                }
                                .simultaneousGesture(SpatialTapGesture(coordinateSpace: .named("libraries.wave")).onEnded { tap in
                                    if librariesWaveEnabled { shutterTouch = tap.location }
                                })
                            Spacer()
                            Image(systemName: "bolt.fill").frame(width: 44, height: 44).background(.black.opacity(0.4), in: Circle())
                        }.padding(.horizontal, 24).padding(.vertical, 16)
                        Text("Что сканирует камера").font(.system(size: 14)).padding(14).background(.white.opacity(0.17), in: Capsule())
                            .frame(maxWidth: .infinity).padding(.vertical, 12).background(Color.black.ignoresSafeArea(edges: .bottom))
                    }.foregroundStyle(.white)
                        .opacity(active ? 1-smooth(elapsed/controlsFadeTime) : 1)
                        .allowsHitTesting(!active)
                }
                if active && finished {
                    HStack {
                        Button { settings = true } label: {
                            Image(systemName: "slider.horizontal.3")
                                .frame(width: 44, height: 44)
                                .background(.black.opacity(0.5), in: Circle())
                        }
                        .accessibilityLabel("Настройки сканера")
                        Spacer()
                        Button(action: onExitDemo) {
                            Image(systemName: "xmark").frame(width: 44, height: 44)
                                .background(.black.opacity(0.5), in: Circle())
                        }.accessibilityLabel("К списку демо")
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12).padding(.top, safeTop + 8)
                }
                if active && elapsed >= scanEnd {
                    VStack {
                        Spacer()
                        Button {
                            reset()
                            start()
                        } label: {
                            Label("Повторить сканирование", systemImage: "arrow.clockwise")
                                .font(.system(size: 15, weight: .medium))
                                .padding(.horizontal, 20).padding(.vertical, 14)
                                .background(.white.opacity(0.16), in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .padding(.bottom, 30)
                    }
                    .foregroundStyle(.white)
                    .opacity(fade)
                    .allowsHitTesting(finished)
                }
                if active && fade < 0.8 {
                    VStack { Spacer(); Text("Распознаём чек…").font(.system(size: 14, weight: .medium)).padding(12).background(.black.opacity(0.45), in: Capsule()).padding(.bottom, 30) }.foregroundStyle(.white).opacity(smooth(elapsed/controlsFadeTime) * (1-fade))
                }
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // Result UI is temporarily disconnected while tuning the scanner.
    // Mock values copied from the Figma screen, not extracted from the photo.
    private let items: [(String,String,String)] = [
        ("Капуччино с сырной пе", "400 мл, 2 шт.", "563 ₽"),
        ("Бейгл с лососем", "1 шт", "1 353 ₽"),
        ("Овсянка с арахисовой", "1 шт", "546 ₽"),
        ("Киноа", "4 шт", "2 412 ₽"),
        ("Чай Травяной сбор", "500 мл", "563 ₽"),
        ("Пицца с морепродукта", "1 шт", "1 663 ₽")
    ]
    private let ink = Color(white: 0.2)
    private let panel = Color(red: 0.958, green: 0.958, blue: 0.962)
    private func reveal(_ t: Double, _ delay: Double) -> Double { unit((t-delay)/resolveTime) }
    private func label(_ text: String, size: CGFloat, weight: UIFont.Weight = .regular, p: Double, secondary: Bool = false) -> some View {
        let progress = smooth(p)
        return Text(text)
            .font(Font(UIFont.systemFont(ofSize: size, weight: weight)))
            .foregroundStyle(secondary ? Color(red: 0.57, green: 0.61, blue: 0.66) : ink)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .blur(radius: reduceMotion ? 0 : 5 * (1-progress))
            .opacity(progress)
    }
    private func result(t: Double, safeBottom: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Button(action: reset) { Image(systemName: "xmark").font(.system(size: 22)).frame(width: 44, height: 44).background(.white, in: Circle()).shadow(color: .black.opacity(0.07), radius: 14, y: 4) }.accessibilityLabel("Повторить сканирование").opacity(smooth(t/0.22))
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    VStack(alignment: .leading, spacing: 16) {
                        ForEach(items.indices, id: \.self) { i in
                            let p = reveal(t, Double(i)*0.045)
                            HStack(spacing: 8) {
                                VStack(alignment: .leading, spacing: 4) {
                                    label(items[i].0, size: 16, p: p)
                                    label(items[i].1, size: 13, p: p, secondary: true)
                                }
                                Spacer(minLength: 4)
                                label(items[i].2, size: 16, p: p)
                            }.frame(minHeight: 40)
                        }
                        HStack { Spacer(); Text("＋ Добавить позицию").font(.system(size: 14, weight: .medium)).foregroundStyle(Color.blue).padding(.horizontal, 10).padding(.vertical, 7).background(Color.black.opacity(0.035), in: Capsule()); Spacer() }
                    }.padding(16).padding(.vertical, 8).background(panel, in: RoundedRectangle(cornerRadius: 24))
                    .opacity(smooth(t/0.24))
                    HStack { Text("Итого").font(.system(size: 17)); Spacer(); label("5 577 ₽", size: 30, weight: .bold, p: reveal(t, 0.29)) }.padding(16).background(panel, in: RoundedRectangle(cornerRadius: 22))
                        .opacity(smooth((t-0.08)/0.24))
                }
            }
            Button { showDemoNotice = true } label: { Text("Создать QR для оплаты").font(.system(size: 17)).frame(maxWidth: .infinity).frame(height: 56).background(Color(red: 1, green: 0.86, blue: 0.15), in: RoundedRectangle(cornerRadius: 16)) }
                .buttonStyle(.plain).opacity(smooth((t-0.4)/0.2)).disabled(t < resolveTime+0.29)
        }.foregroundStyle(ink).padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 12).frame(maxWidth: .infinity, maxHeight: .infinity)
    }

}

private struct ScanCorners: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path(); let l: CGFloat = 24, k: CGFloat = 8
        for (x,y,sx,sy) in [(r.minX,r.minY,CGFloat(1),CGFloat(1)),(r.maxX,r.minY,-1,1),(r.minX,r.maxY,1,-1),(r.maxX,r.maxY,-1,-1)] {
            p.move(to: CGPoint(x:x+sx*l,y:y)); p.addLine(to: CGPoint(x:x+sx*k,y:y)); p.addQuadCurve(to: CGPoint(x:x,y:y+sy*k),control: CGPoint(x:x,y:y)); p.addLine(to: CGPoint(x:x,y:y+sy*l))
        }; return p
    }
}
