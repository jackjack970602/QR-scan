import SwiftUI

// Two independent demos with explicit entry points. The demo itself is mounted
// full-screen, outside NavigationStack, so its camera geometry is unchanged.
struct DemoGalleryView: View {
    @State private var activeDemo: DemoVariant?

    var body: some View {
        if let demo = activeDemo {
            ContentView(variant: demo, onExitDemo: { activeDemo = nil })
                .id(demo)
        } else {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Выбери демку. У каждой свои настройки и свой результат.")
                            .font(.subheadline).foregroundStyle(.secondary)
                            .padding(.bottom, 8)
                        entry(.original, number: "01", symbol: "sparkles",
                              detail: "Цветная волна из камеры в готовые карточки.")
                        entry(.cameraToReceipt, number: "02", symbol: "doc.text",
                              detail: "После волны — светлый чек на затемнённом фоне. Подготовка к морфингу в плашки.")
                    }.padding(20)
                }
                .navigationTitle("Демки")
                #if os(iOS) || os(visionOS)
                .navigationBarTitleDisplayMode(.large)
                #endif
                .background(Color(red: 0.045, green: 0.05, blue: 0.065))
            }
            .preferredColorScheme(.dark)
        }
    }

    private func entry(_ demo: DemoVariant, number: String, symbol: String, detail: String) -> some View {
        Button { activeDemo = demo } label: {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Image(systemName: symbol).font(.system(size: 24))
                        .frame(width: 52, height: 52)
                        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
                    Spacer()
                    Text(number).font(.caption.monospaced()).foregroundStyle(.secondary)
                }
                VStack(alignment: .leading, spacing: 7) {
                    Text(demo.title).font(.title3.weight(.semibold)).foregroundStyle(.white)
                    Text(detail).font(.subheadline).foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
                HStack {
                    Text("Открыть демо").font(.subheadline.weight(.semibold))
                    Spacer()
                    Image(systemName: "arrow.right")
                }.foregroundStyle(Color(red: 0.57, green: 0.69, blue: 1))
            }
            .padding(22).frame(maxWidth: .infinity, alignment: .leading)
            .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 24))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Открыть демо «\(demo.title)»")
    }
}
