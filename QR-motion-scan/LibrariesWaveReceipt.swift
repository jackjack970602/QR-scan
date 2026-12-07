import SwiftUI

// A pure SwiftUI destination: no ScrollView / UIKit-backed layers inside the
// library's shader pass. Data matches the current receipt photo.
struct LibrariesWaveReceipt: View {
    let safeTop: CGFloat
    let safeBottom: CGFloat
    let goBack: () -> Void
    let openSettings: () -> Void
    @State private var notice: String?

    private let items: [(String, String, String)] = [
        ("Стейк рибай", "1 шт.", "4 100 ₽"),
        ("Виски-кола", "1 шт.", "950 ₽"),
        ("Вино бокал в ассортименте", "8 шт.", "7 992 ₽"),
        ("Фруктовый чай", "1 шт.", "1 050 ₽"),
        ("Фруктовая тарелка", "1 шт.", "3 050 ₽")
    ]
    private let panel = Color(red: 0.97, green: 0.9719, blue: 0.9742)
    private let ink = Color(white: 0.2)

    var body: some View {
        GeometryReader { geo in
            let rowHeight = max(40, min(56, (geo.size.height-safeTop-safeBottom-350)/5))
            VStack(spacing: 16) {
                HStack {
                    Button(action: goBack) {
                        Image(systemName: "xmark").frame(width: 44, height: 44)
                    }.accessibilityLabel("Вернуться к камере")
                    Spacer()
                    Text("Чек распознан").font(.headline)
                    Spacer()
                    Button(action: openSettings) {
                        Image(systemName: "slider.horizontal.3").frame(width: 44, height: 44)
                    }.accessibilityLabel("Настройки эффекта")
                }.buttonStyle(.plain)
                VStack(spacing: 0) {
                    ForEach(items.indices, id: \.self) { i in
                        HStack(alignment: .top, spacing: 16) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(items[i].0).font(.system(size: 17)).lineLimit(1)
                                Text(items[i].1).font(.system(size: 13))
                                    .foregroundStyle(Color(red: 146/255, green: 153/255, blue: 162/255))
                            }.frame(maxWidth: .infinity, alignment: .leading)
                            Text(items[i].2).font(.system(size: 17)).lineLimit(1).fixedSize()
                        }
                        .frame(height: rowHeight, alignment: .center)
                    }
                    Button { notice = "Добавление позиций пока не подключено: это демо перехода." } label: {
                        Text("＋ Добавить позицию").font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color(red: 66/255, green: 139/255, blue: 249/255))
                            .padding(.horizontal, 10).frame(height: 30)
                            .background(.black.opacity(0.03), in: Capsule())
                    }.buttonStyle(.plain).padding(.top, 20)
                }
                .padding(.horizontal, 16).padding(.top, 16).padding(.bottom, 20)
                .background(panel, in: RoundedRectangle(cornerRadius: 24))
                HStack {
                    Text("Итого").font(.system(size: 17))
                    Spacer()
                    Text("17 142 ₽").font(.system(size: 30, weight: .bold, design: .rounded))
                }
                .padding(.horizontal, 16).padding(.top, 16).padding(.bottom, 20)
                .background(panel, in: RoundedRectangle(cornerRadius: 20))
                .padding(.top, 4)
                Spacer(minLength: 0)
                Button { notice = "Создание QR пока не подключено: это демо перехода." } label: {
                    Text("Создать QR для оплаты").font(.system(size: 17))
                        .frame(maxWidth: .infinity).frame(height: 56)
                        .background(Color(red: 1, green: 0.86, blue: 0.15), in: RoundedRectangle(cornerRadius: 16))
                }.buttonStyle(.plain)
            }
            .foregroundStyle(ink)
            .padding(.horizontal, 16).padding(.top, safeTop+8).padding(.bottom, safeBottom+12)
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .background(Color.white)
        .environment(\.colorScheme, .light)
        .alert("Демо-прототип", isPresented: Binding(get: { notice != nil }, set: { if !$0 { notice = nil } })) {
            Button("Понятно", role: .cancel) { notice = nil }
        } message: { Text(notice ?? "") }
    }
}
