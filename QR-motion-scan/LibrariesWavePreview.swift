import SwiftUI

struct LibrariesWavePreview: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let parameters: LibrariesWaveParameters
    var variant: DemoVariant = .original
    @State private var manual = true
    @State private var scrub = 0.36
    @State private var revealed = false
    @State private var source = CGRect.zero
    @State private var runID = UUID()
    @State private var kickoff: Task<Void, Never>?

    var body: some View {
        let token = runID
        VStack(spacing: 8) {
            DistortionWave(isRevealed: revealed, source: source, style: parameters.style,
                           scrub: manual ? scrub : nil, onFinish: {
                guard token == runID, !manual else { return }
                manual = true
                scrub = revealed ? 1 : 0
            }) {
                ZStack(alignment: .top) {
                    Color.black
                    Image("ReceiptPhoto").resizable().scaledToFill()
                        .frame(width: 393, height: 852*722/812).clipped()
                    Text("Умная камера").font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.white).padding(.top, 60)
                }
                .frame(width: 393, height: 852)
                .allowsHitTesting(false)
            } revealed: {
                if variant == .original {
                    LibrariesWaveReceipt(safeTop: 44, safeBottom: 34, goBack: {}, openSettings: {})
                        .allowsHitTesting(false)
                } else {
                    CameraToReceiptDestination(safeTop: 44, safeBottom: 34, goBack: {}, openSettings: {})
                        .allowsHitTesting(false)
                }
            }
            .frame(width: 393, height: 852)
            .overlay(alignment: .bottom) {
                Button { play(forward: true) } label: {
                    Circle().fill(.white).padding(5)
                        .overlay { Circle().strokeBorder(.white, lineWidth: 3) }
                        .frame(width: 58, height: 58)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Проиграть переход")
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("libraries.admin.preview")) } action: { source = $0 }
                .padding(.bottom, 119)
            }
            .coordinateSpace(name: "libraries.admin.preview")
            .id(runID)
            .scaleEffect(0.3, anchor: .topLeading)
            .frame(width: 393*0.3, height: 852*0.3, alignment: .topLeading)
            .clipShape(RoundedRectangle(cornerRadius: 62*0.3))
            HStack(spacing: 24) {
                Button { play(forward: true) } label: { Label("Проиграть", systemImage: "play.fill") }
                Button { play(forward: false) } label: { Label("Обратно", systemImage: "arrow.uturn.backward") }
            }.buttonStyle(.plain).font(.caption)
            VStack(spacing: 2) {
                HStack {
                    Text("Позиция волны")
                    Spacer()
                    Text(manual ? "\(Int((scrub*100).rounded()))%" : "Проигрывается…").monospacedDigit()
                }.font(.caption).foregroundStyle(.secondary)
                Slider(value: Binding(get: { scrub }, set: {
                    kickoff?.cancel()
                    manual = true
                    scrub = $0
                }), in: 0...1)
                .accessibilityLabel("Позиция волны в превью")
            }.padding(.horizontal, 20)
            if reduceMotion {
                Text("Включено «Уменьшение движения»: вместо волны — фейд.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .onChange(of: parameters) { _, _ in
            kickoff?.cancel()
            if !manual { manual = true; scrub = 0.36 }
        }
        .onDisappear { kickoff?.cancel() }
    }

    private func play(forward: Bool) {
        kickoff?.cancel()
        revealed = !forward
        manual = false
        runID = UUID()
        kickoff = Task { @MainActor in
            // Mount the correct starting side and let the kit prewarm first.
            try? await Task.sleep(nanoseconds: 200_000_000)
            guard !Task.isCancelled else { return }
            revealed = forward
        }
    }
}
