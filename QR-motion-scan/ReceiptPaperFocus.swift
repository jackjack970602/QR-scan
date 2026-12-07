import SwiftUI
import CoreGraphics

// Figma 7193:2295: the 830 x 1106 photo, with the original 475.5 x 743
// SVG paper mask at (141.5, 206.5). The app's ReceiptPhoto is the same
// full-resolution photo at exactly twice the Figma frame's dimensions.
nonisolated struct ReceiptPaperFocusLayout {
    static let canvas = CGSize(width: 830, height: 1106)
    static let paper = CGRect(x: 141.5, y: 206.5, width: 475.5, height: 743)

    let viewport: CGSize
    var scale: CGFloat { max(viewport.width/Self.canvas.width, viewport.height/Self.canvas.height) }
    var paperFrame: CGRect {
        let origin = CGPoint(x: (viewport.width-Self.canvas.width*scale)/2,
                             y: (viewport.height-Self.canvas.height*scale)/2)
        return CGRect(x: origin.x+Self.paper.minX*scale, y: origin.y+Self.paper.minY*scale,
                      width: Self.paper.width*scale, height: Self.paper.height*scale)
    }
}

struct ReceiptPaperFocus: View {
    var receiptImage = Image("ReceiptPhoto")
    var paperMask = Image("ReceiptPaperMask")

    var body: some View {
        GeometryReader { geo in
            let layout = ReceiptPaperFocusLayout(viewport: geo.size)
            let paper = layout.paperFrame
            ZStack {
                photo(in: geo.size)
                Color.black.opacity(0.8)
                photo(in: geo.size)
                    .mask {
                        paperMask.resizable()
                            .frame(width: paper.width, height: paper.height)
                            .position(x: paper.midX, y: paper.midY)
                    }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
        }
        .accessibilityLabel("Чек Эстетика, пять позиций, итого 17 142 рубля")
    }

    private func photo(in size: CGSize) -> some View {
        receiptImage.resizable().scaledToFill()
            .frame(width: size.width, height: size.height).clipped()
    }
}
