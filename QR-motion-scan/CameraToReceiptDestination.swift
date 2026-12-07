import SwiftUI

// Copy-only destination, matching Figma 7193:2295. This intermediate state
// intentionally stays on screen; the later morph into 7193:2319 is separate.
struct CameraToReceiptDestination: View {
    let safeTop: CGFloat
    let safeBottom: CGFloat
    let goBack: () -> Void
    let openSettings: () -> Void

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                Color.black
                ReceiptPaperFocus()
                    .frame(width: geo.size.width, height: geo.size.height*(722.0/812.0))
                // Prototype navigation stays above the paper, never over the
                // names/prices. No result cards or extra transition are shown yet.
                HStack {
                    Button(action: goBack) {
                        Image(systemName: "xmark").frame(width: 44, height: 44)
                            .background(.black.opacity(0.3), in: Circle())
                    }.accessibilityLabel("Вернуться к камере")
                    Spacer()
                    Button(action: openSettings) {
                        Image(systemName: "slider.horizontal.3").frame(width: 44, height: 44)
                            .background(.black.opacity(0.3), in: Circle())
                    }.accessibilityLabel("Настройки копии прототипа")
                }
                .buttonStyle(.plain).foregroundStyle(.white)
                .padding(.horizontal, 12).padding(.top, safeTop+8)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .background(.black)
        .environment(\.colorScheme, .dark)
    }
}
