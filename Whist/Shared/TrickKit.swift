import SwiftUI

/// Piese comune pentru jocurile de levate cu 24 de cărți (66 și Cruce):
/// As 11, zece 10, popă 4, damă 3, valet 2, nouă 0.
enum TrickKit {
    static let ranks = [9, 11, 12, 13, 10, 14]

    static func deck() -> [Card] {
        Suit.allCases.flatMap { s in ranks.map { Card(suit: s, rank: $0) } }
    }

    static func value(_ c: Card) -> Int {
        switch c.rank {
        case 14: return 11
        case 10: return 10
        case 13: return 4
        case 12: return 3
        case 11: return 2
        default: return 0
        }
    }

    /// Tăria în levată: 9 < valet < damă < popă < zece < as.
    static func strength(_ c: Card) -> Int { ranks.firstIndex(of: c.rank) ?? 0 }

    /// Bate `b` cartea `a`, care e deja pe masă? (`a` e cea care conduce levata)
    static func beats(_ b: Card, _ a: Card, trump: Suit?) -> Bool {
        if b.suit == a.suit { return strength(b) > strength(a) }
        return b.suit == trump
    }

    static func sortHand(_ h: [Card], trump: Suit?) -> [Card] {
        h.sorted { a, b in
            let ka = (a.suit == trump ? 0 : 1, a.suit.rawValue, -strength(a))
            let kb = (b.suit == trump ? 0 : 1, b.suit.rawValue, -strength(b))
            return ka < kb
        }
    }

    /// Are perechea popă–damă de culoarea cărții?
    static func hasMarriage(_ c: Card, in hand: [Card]) -> Bool {
        guard c.rank == 12 || c.rank == 13 else { return false }
        return hand.contains { $0.suit == c.suit && $0.rank == (c.rank == 12 ? 13 : 12) }
    }
}

struct TrickPlay: Identifiable, Equatable {
    let player: Int
    let card: Card
    var id: Int { card.id }
}

/// Cărțile din levată, cu numele celui care le-a pus.
struct TrickRow: View {
    let plays: [TrickPlay]
    let names: [String]
    var winner: Int? = nil
    var width: CGFloat = 60

    var body: some View {
        HStack(spacing: 10) {
            ForEach(plays) { p in
                VStack(spacing: 3) {
                    CardView(card: p.card, width: width, glow: winner == p.player)
                    Text(verbatim: names[p.player]).font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(winner == p.player ? Theme.gold : Theme.muted).lineLimit(1)
                }
                .transition(.scale(scale: 1.3).combined(with: .opacity))
            }
        }
    }
}

/// Culoarea de atu, într-un cerc.
struct TrumpChip: View {
    let suit: Suit?
    var size: CGFloat = 40
    var body: some View {
        ZStack {
            Circle().fill(Theme.cardFace)
            if let s = suit {
                Text(s.symbol).font(.system(size: size * 0.6)).foregroundStyle(s.isRed ? Theme.cardRed : Theme.cardInk)
            } else {
                Text(verbatim: "?").font(.system(size: size * 0.5, weight: .heavy)).foregroundStyle(Theme.muted)
            }
        }
        .frame(width: size, height: size)
        .overlay(Circle().strokeBorder(Theme.gold, lineWidth: 2))
    }
}

/// Mâna ta, cu cărțile permise ridicate.
struct PlayableHand: View {
    let cards: [Card]
    let playable: Set<Card>
    let active: Bool
    let onTap: (Card) -> Void

    var body: some View {
        GeometryReader { geo in
            let count = max(cards.count, 1)
            let w = min(74, (geo.size.width - CGFloat(count - 1) * 6) / CGFloat(count))
            HStack(spacing: 6) {
                ForEach(cards) { c in
                    let ok = active && playable.contains(c)
                    CardView(card: c, width: w, dimmed: active && !ok)
                        .offset(y: ok ? -8 : 0)
                        .onTapGesture { onTap(c) }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .animation(.spring(response: 0.3, dampingFraction: 0.8), value: cards)
        }
        .frame(height: 74 * 1.42 + 12)
    }
}
