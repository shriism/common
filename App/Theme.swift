import SwiftUI

/// Each subject owns a colour and symbol everywhere in the app.
struct SubjectStyle {
    /// Text, icons and bars. Lighter in dark mode so it stays readable.
    let accent: Color
    /// Filled buttons. Dark enough for white text in both appearances.
    let fill: Color
    let symbol: String
    let short: String

    private init(_ value: UInt32, symbol: String, short: String) {
        fill = .hex(value)
        accent = .adaptive(value)
        self.symbol = symbol
        self.short = short
    }

    static func of(_ subject: String) -> SubjectStyle {
        switch subject {
        case "Arts": .init(0xB3246B, symbol: "paintpalette.fill", short: "Arts")
        case "Biology and health sciences": .init(0x1C7A45, symbol: "leaf.fill", short: "Biology")
        case "Everyday life": .init(0xB4470F, symbol: "house.fill", short: "Everyday")
        case "Geography": .init(0x0B6E8A, symbol: "globe.americas.fill", short: "Geography")
        case "History": .init(0x8A4B1F, symbol: "building.columns.fill", short: "History")
        case "Mathematics": .init(0x3D4FC4, symbol: "function", short: "Math")
        case "People": .init(0xB52D3A, symbol: "person.2.fill", short: "People")
        case "Philosophy and religion": .init(0x6A3FB0, symbol: "sparkles", short: "Beliefs")
        case "Physical sciences": .init(0x27449B, symbol: "atom", short: "Science")
        case "Society and social sciences": .init(0x7A5B00, symbol: "person.3.fill", short: "Society")
        case "Technology": .init(0x44566B, symbol: "cpu.fill", short: "Technology")
        default: .init(0x44566B, symbol: "book.fill", short: subject)
        }
    }
}

extension Color {
    /// Dark enough for white text in both appearances.
    static let brand = Color.hex(0x1A4FC0)

    /// Mixes in white in dark mode.
    static func adaptive(_ value: UInt32) -> Color {
        Color(UIColor { traits in
            let mix: CGFloat = traits.userInterfaceStyle == .dark ? 0.45 : 0
            func channel(_ shift: UInt32) -> CGFloat {
                let base = CGFloat(value >> shift & 255) / 255
                return base + (1 - base) * mix
            }
            return UIColor(red: channel(16), green: channel(8), blue: channel(0), alpha: 1)
        })
    }

    static func hex(_ value: UInt32) -> Color {
        Color(.sRGB, red: Double(value >> 16 & 255) / 255, green: Double(value >> 8 & 255) / 255, blue: Double(value & 255) / 255)
    }
}

struct ActionStyle: ButtonStyle {
    enum Kind {
        /// The main action.
        case filled(Color)
        /// An answer or secondary choice on a neutral surface.
        case row
        /// A quiet way out.
        case plain
    }

    let kind: Kind
    @Environment(\.isEnabled) private var isEnabled

    init(_ kind: Kind) { self.kind = kind }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(isRow ? .medium : .semibold))
            .foregroundStyle(foreground)
            .frame(maxWidth: .infinity, minHeight: isRow ? 54 : 50)
            .padding(.horizontal, 16)
            .background(background, in: .rect(cornerRadius: 14))
            .contentShape(.rect)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }

    private var isRow: Bool { if case .row = kind { true } else { false } }

    private var foreground: Color {
        switch kind {
        case .filled: isEnabled ? .white : .secondary
        case .row: .primary
        case .plain: .secondary
        }
    }

    private var background: Color {
        switch kind {
        case .filled(let color): isEnabled ? color : Color(.tertiarySystemFill)
        case .row: Color(.secondarySystemGroupedBackground)
        case .plain: .clear
        }
    }
}

extension View {
    func panel() -> some View {
        padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 20))
    }

    /// Centres the title on the same line as the back arrow and toolbar buttons.
    func screenTitle(_ title: String) -> some View {
        navigationTitle(title).toolbarTitleDisplayMode(.inline)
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
