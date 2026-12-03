import CardLockerCore
import SwiftUI

/// Colors for cards without an image (virtual cards).
enum CardColor: String, CaseIterable, Identifiable {
    case blue, indigo, purple, pink, red, orange, yellow, green, teal, graphite
    var id: String { rawValue }

    init(named name: String) { self = CardColor(rawValue: name) ?? .blue }

    var color: Color {
        switch self {
        case .blue: .blue
        case .indigo: .indigo
        case .purple: .purple
        case .pink: .pink
        case .red: .red
        case .orange: .orange
        case .yellow: Color(red: 0.85, green: 0.65, blue: 0.1)
        case .green: .green
        case .teal: .teal
        case .graphite: Color(white: 0.3)
        }
    }

    var gradient: LinearGradient {
        LinearGradient(colors: [color, darker], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    private var darker: Color {
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(color).getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        return Color(hue: h, saturation: s, brightness: b * 0.65, opacity: a)
    }
}

/// A card drawn at credit-card proportions: its image, or a colored face with its title and text.
struct CardView: View {
    /// ISO/IEC 7810 ID-1 (credit card) width / height.
    static let aspectRatio: CGFloat = 85.60 / 53.98
    static let cornerRadius: CGFloat = 14

    @Environment(CardStore.self) private var store
    let card: Card
    var side: CardSide = .front

    var body: some View {
        Color.clear
            .aspectRatio(Self.aspectRatio, contentMode: .fit)
            .overlay { face }
            .clipShape(RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
                    .strokeBorder(.white.opacity(0.18), lineWidth: 0.5)
            }
            .shadow(color: .black.opacity(0.22), radius: 5, y: 2)
            .accessibilityElement()
            .accessibilityLabel(card.title)
            .accessibilityHint(card.isVirtual ? "Virtual card" : "Card image")
            .accessibilityIdentifier("card-\(shownSide.rawValue)")
    }

    /// The front, unless the card only has a back.
    private var shownSide: CardSide {
        side == .front && !card.hasFront && card.hasBack ? .back : side
    }

    @ViewBuilder private var face: some View {
        if !card.isVirtual, let image = store.image(for: card, side: shownSide) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        } else {
            TextCardFace(card: card)
        }
    }
}

struct TextCardFace: View {
    let card: Card

    var body: some View {
        CardColor(named: card.color).gradient
            .overlay(alignment: .topLeading) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(card.title.isEmpty ? "Untitled" : card.title)
                        .font(.headline)
                        .lineLimit(1)
                    Text(card.text)
                        .font(.caption.monospaced())
                        .opacity(0.9)
                        .lineLimit(6)
                }
                .foregroundStyle(.white)
                .padding(16)
            }
            .overlay(alignment: .bottomTrailing) {
                Image(systemName: card.isVirtual ? "text.alignleft" : "photo")
                    .foregroundStyle(.white.opacity(0.6))
                    .padding(14)
            }
    }
}

/// Front and back, flipping in 3D around the vertical axis.
struct FlipCardView: View {
    let card: Card
    let showingBack: Bool

    var body: some View {
        ZStack {
            CardView(card: card, side: .front)
                .opacity(showingBack ? 0 : 1)
            CardView(card: card, side: .back)
                .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                .opacity(showingBack ? 1 : 0)
        }
        .rotation3DEffect(.degrees(showingBack ? 180 : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.4)
    }
}

/// Wraps chips onto as many lines as needed.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(width: proposal.width ?? .infinity, subviews: subviews)
        let width = rows.map { $0.width }.max() ?? 0
        let height = rows.map(\.height).reduce(0, +) + spacing * CGFloat(max(rows.count - 1, 0))
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in arrange(width: bounds.width, subviews: subviews) {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row { var indices: [Int] = []; var width: CGFloat = 0; var height: CGFloat = 0 }

    private func arrange(width: CGFloat, subviews: Subviews) -> [Row] {
        var rows = [Row()]
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let extra = rows[rows.count - 1].indices.isEmpty ? size.width : size.width + spacing
            if rows[rows.count - 1].width + extra > width, !rows[rows.count - 1].indices.isEmpty {
                rows.append(Row())
            }
            let isFirst = rows[rows.count - 1].indices.isEmpty
            rows[rows.count - 1].indices.append(index)
            rows[rows.count - 1].width += isFirst ? size.width : size.width + spacing
            rows[rows.count - 1].height = max(rows[rows.count - 1].height, size.height)
        }
        return rows.filter { !$0.indices.isEmpty }
    }
}

struct KeywordChip: View {
    let keyword: String
    var isSelected = false

    var body: some View {
        Text(keyword)
            .font(.subheadline.weight(.medium))
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Capsule().fill(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(Color(.secondarySystemFill))))
            .foregroundStyle(isSelected ? Color.white : .primary)
    }
}
