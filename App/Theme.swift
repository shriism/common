import SwiftUI

/// Each subject owns a colour and symbol everywhere in the app. Colours are dark
/// enough for white text in both appearances.
struct SubjectStyle {
    let color: Color
    let symbol: String
    let short: String

    static func of(_ subject: String) -> SubjectStyle {
        switch subject {
        case "Arts": .init(color: .hex(0xB3246B), symbol: "paintpalette.fill", short: "Arts")
        case "Biology and health sciences": .init(color: .hex(0x1C7A45), symbol: "leaf.fill", short: "Life & health")
        case "Everyday life": .init(color: .hex(0xB4470F), symbol: "house.fill", short: "Everyday life")
        case "Geography": .init(color: .hex(0x0B6E8A), symbol: "globe.americas.fill", short: "Geography")
        case "History": .init(color: .hex(0x8A4B1F), symbol: "building.columns.fill", short: "History")
        case "Mathematics": .init(color: .hex(0x3D4FC4), symbol: "function", short: "Math")
        case "People": .init(color: .hex(0xB52D3A), symbol: "person.2.fill", short: "People")
        case "Philosophy and religion": .init(color: .hex(0x6A3FB0), symbol: "sparkles", short: "Beliefs & ideas")
        case "Physical sciences": .init(color: .hex(0x27449B), symbol: "atom", short: "Physical science")
        case "Society and social sciences": .init(color: .hex(0x7A5B00), symbol: "person.3.fill", short: "Society")
        case "Technology": .init(color: .hex(0x44566B), symbol: "cpu.fill", short: "Technology")
        default: .init(color: .hex(0x44566B), symbol: "book.fill", short: subject)
        }
    }
}

extension Color {
    /// Dark enough for white text in both appearances.
    static let brand = Color.hex(0x1A4FC0)

    static func hex(_ value: UInt32) -> Color {
        Color(.sRGB, red: Double(value >> 16 & 255) / 255, green: Double(value >> 8 & 255) / 255, blue: Double(value & 255) / 255)
    }
}

/// A wide button that sits on a subject's colour.
struct TileButtonStyle: ButtonStyle {
    var tint: Color
    var prominent = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .multilineTextAlignment(.center)
            .foregroundStyle(prominent ? tint : .white)
            .frame(maxWidth: .infinity, minHeight: 56)
            .padding(.horizontal, 16)
            .background(prominent ? Color.white : Color.white.opacity(0.16), in: .rect(cornerRadius: 16))
            .contentShape(.rect)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

extension View {
    func panel() -> some View {
        padding(18).frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 22))
    }
}

/// Lays items out in rows, wrapping as needed.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        let frames = arrange(subviews, width: width)
        return CGSize(width: proposal.width ?? frames.map(\.maxX).max() ?? 0, height: frames.map(\.maxY).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (view, frame) in zip(subviews, arrange(subviews, width: bounds.width)) {
            view.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY), proposal: ProposedViewSize(frame.size))
        }
    }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> [CGRect] {
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0
        return subviews.map { view in
            let size = view.sizeThatFits(ProposedViewSize(width: width, height: nil))
            if x > 0, x + size.width > width { x = 0; y += rowHeight + spacing; rowHeight = 0 }
            defer { x += size.width + spacing; rowHeight = max(rowHeight, size.height) }
            return CGRect(origin: CGPoint(x: x, y: y), size: size)
        }
    }
}
