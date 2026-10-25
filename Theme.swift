import SwiftUI

/// Vizuální identita: modrá až tyrkysová z ikony, vlnka hladiny a „prošitý“ okraj jako na štítku.
extension Color {
    static let brandDeep = Color(red: 0.08, green: 0.40, blue: 0.75)
    static let brandBlue = Color(red: 0.12, green: 0.53, blue: 0.90)
    static let brandTeal = Color(red: 0.15, green: 0.78, blue: 0.85)
}

extension LinearGradient {
    static let brand = LinearGradient(colors: [.brandDeep, .brandBlue, .brandTeal],
                                      startPoint: .topLeading, endPoint: .bottomTrailing)
}

/// Karta s čárkovaným švem po obvodu.
struct StitchedCard: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22))
            .overlay {
                RoundedRectangle(cornerRadius: 17)
                    .strokeBorder(Color.brandBlue.opacity(0.35), style: StrokeStyle(lineWidth: 1.5, dash: [6, 5]))
                    .padding(5)
            }
            .shadow(color: .brandDeep.opacity(0.12), radius: 12, y: 6)
    }
}

extension View {
    func stitchedCard() -> some View { modifier(StitchedCard()) }
}

/// Spodní okraj hlavičky ve tvaru hladiny.
struct WaveEdge: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let base = rect.maxY - 22
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: base))
        let step = rect.width / 3
        for index in 0..<3 {
            let start = rect.maxX - CGFloat(index) * step
            path.addQuadCurve(to: CGPoint(x: start - step / 2, y: base),
                              control: CGPoint(x: start - step / 4, y: base + 30))
            path.addQuadCurve(to: CGPoint(x: start - step, y: base),
                              control: CGPoint(x: start - step * 3 / 4, y: base - 30))
        }
        path.closeSubpath()
        return path
    }
}
