import SwiftUI
import UIKit

enum Palette {
    static let background = Color(red: 0.063, green: 0.063, blue: 0.071)
    static let panel = Color(red: 0.12, green: 0.12, blue: 0.15)
    static let accent = Color(red: 0.77, green: 0.72, blue: 1.0)
    static let muted = Color(red: 0.59, green: 0.61, blue: 0.65)
    static let colors: [(Color, Color)] = [
        (.init(red: 0.77, green: 0.72, blue: 1.0), .init(red: 0.23, green: 0.16, blue: 0.39)),
        (.init(red: 0.96, green: 0.45, blue: 0.29), .init(red: 0.35, green: 0.10, blue: 0.13)),
        (.init(red: 0.61, green: 0.48, blue: 0.98), .init(red: 0.19, green: 0.12, blue: 0.38)),
        (.init(red: 0.30, green: 0.75, blue: 0.87), .init(red: 0.06, green: 0.23, blue: 0.34)),
        (.init(red: 0.98, green: 0.67, blue: 0.38), .init(red: 0.39, green: 0.20, blue: 0.12)),
        (.init(red: 0.94, green: 0.46, blue: 0.71), .init(red: 0.35, green: 0.10, blue: 0.28))
    ]
}

struct Artwork: View {
    var index: Int = 0
    var data: Data? = nil
    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let colors = Palette.colors[index % Palette.colors.count]
            ZStack {
                if let data, let image = UIImage(data: data) {
                    Image(uiImage: image).resizable().scaledToFill()
                        .frame(width: size.width, height: size.height).clipped()
                } else {
                    LinearGradient(colors: [colors.0, colors.1], startPoint: .topLeading, endPoint: .bottomTrailing)
                    Canvas { context, canvas in
                        let w = canvas.width, h = canvas.height
                        for n in 0..<42 {
                            let t = Double(n) / 41
                            var path = Path()
                            for step in 0...100 {
                                let x = Double(step) / 100
                                let phase = x * 5.7 + t * 2.4 + Double(index) * 0.45
                                let amplitude = 0.12 + 0.10 * sin(t * Double.pi)
                                let y = 0.14 + t * 0.72 + sin(phase) * amplitude
                                let point = CGPoint(x: x * w, y: y * h)
                                if step == 0 { path.move(to: point) } else { path.addLine(to: point) }
                            }
                            context.stroke(path, with: .color(.black.opacity(0.48)), lineWidth: max(0.7, w / 230))
                        }
                    }
                }
            }
        }
        .clipped()
    }
}
