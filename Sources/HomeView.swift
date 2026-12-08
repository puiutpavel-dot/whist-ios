import SwiftUI

/// Un meci de jucat, cu felul în care a fost pornit (campanie sau meciul zilei).
struct WallPlay: Identifiable {
    let match: WallMatch
    let daily: Bool
    var id: String { (daily ? "d-" : "c-") + match.key }
}

// MARK: - Ecranul principal

struct HomeView: View {
    @State private var stars = WallProgress.stars
    @State private var playing: WallPlay?
    @State private var showRules = false
    @State private var dailyWon = WallDaily.wonToday
    @State private var streak = WallDaily.streak

    private var current: Int { WallProgress.currentEdition(in: stars) }
    private var upNext: WallMatch? { WallProgress.nextMatch(in: current, stars: stars) }
    private var won: Int { stars.values.filter { $0 > 0 }.count }
    private var today: WallMatch { WallDaily.match() }

    var body: some View {
        ZStack {
            Theme.backdrop
            ScrollView {
                VStack(spacing: 18) {
                    hero
                    if let m = upNext { continueCard(m) }
                    dailyCard
                    HStack(spacing: 10) {
                        stat("\(won)", L("wb.stat.levels"))
                        stat("\(stars.values.reduce(0, +))", L("wb.stat.stars"))
                        stat("\(WallProgress.editionsCompleted(in: stars))", L("wb.stat.editions"))
                    }
                    editions
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 24)
            }
        }
        .navigationTitle("")
        .toolbar(.hidden, for: .navigationBar)
        .onAppear(perform: refresh)
        .fullScreenCover(item: $playing, onDismiss: refresh) { p in
            WallGameView(match: p.match, daily: p.daily)
        }
        .sheet(isPresented: $showRules) { WallRulesView() }
    }

    private func refresh() {
        stars = WallProgress.stars
        dailyWon = WallDaily.wonToday
        streak = WallDaily.streak
    }

    private var hero: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(LinearGradient(colors: Theme.wallGradient, startPoint: .topTrailing, endPoint: .bottomLeading))
            WallArt(cell: 26)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                .padding(.trailing, 28).padding(.top, 30)
            VStack(alignment: .leading, spacing: 6) {
                Text(verbatim: L("wb.title")).font(Theme.display(52)).foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.35), radius: 6, y: 3)
                    .lineLimit(1).minimumScaleFactor(0.6)
                Text(L("wb.menu.tagline")).font(Theme.font(15, .semibold)).foregroundStyle(.white.opacity(0.85))
                    .frame(maxWidth: 250, alignment: .leading)
            }
            .padding(20)
            Button { showRules = true } label: {
                Image(systemName: "book.closed")
                    .font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(.black.opacity(0.3)))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L("w.menu.rules"))
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(14)
        }
        .frame(height: 230)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .padding(.top, 8)
    }

    private func fixture(_ m: WallMatch, caption: String) -> some View {
        HStack(spacing: 10) {
            WallFlag(code: m.home, size: 34)
            VStack(spacing: 2) {
                Text(verbatim: "\(WallText.team(m.home)) – \(WallText.team(m.away))")
                    .font(Theme.font(15, .bold)).foregroundStyle(Theme.ink)
                    .lineLimit(1).minimumScaleFactor(0.6)
                Text(verbatim: caption)
                    .font(Theme.font(12, .medium)).foregroundStyle(Theme.muted)
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
            WallFlag(code: m.away, size: 34)
        }
    }

    private func continueCard(_ m: WallMatch) -> some View {
        VStack(spacing: 12) {
            fixture(m, caption: "\(m.year) · \(WallText.stage(m))")
            Button(L("wb.menu.play")) { playing = WallPlay(match: m, daily: false) }
                .buttonStyle(PrimaryButtonStyle())
        }
        .panel(padding: 16)
    }

    private var dailyCard: some View {
        let m = today
        return VStack(spacing: 12) {
            HStack {
                GoldTag(text: L("wd.title"))
                Spacer()
                if streak > 0 {
                    Label(L("wd.streak", streak), systemImage: "flame.fill")
                        .font(Theme.font(12, .bold)).foregroundStyle(Theme.gold)
                }
            }
            fixture(m, caption: "\(m.year) · \(WallText.stage(m))")
            if dailyWon {
                Label(L("wd.done"), systemImage: "checkmark.seal.fill")
                    .font(Theme.font(14, .bold)).foregroundStyle(Theme.primary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Capsule().fill(Theme.raised))
            } else {
                Button(L("wd.play")) { playing = WallPlay(match: m, daily: true) }
                    .buttonStyle(SecondaryButtonStyle())
            }
        }
        .panel(padding: 16)
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(Theme.display(28)).foregroundStyle(Theme.ink)
                .lineLimit(1).minimumScaleFactor(0.6)
            Text(label.uppercased()).font(.system(size: 10, weight: .bold)).foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
                .lineLimit(2).minimumScaleFactor(0.7)
                .frame(height: 26, alignment: .top)
        }
        .frame(maxWidth: .infinity)
        .panel(padding: 12)
    }

    /// Edițiile, de la cea mai nouă spre 1930. Cele încă închise au lacăt.
    private var editions: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L("wb.menu.editions")).font(Theme.display(22)).foregroundStyle(Theme.ink)
            Text(L("wb.menu.back")).font(Theme.font(13, .medium)).foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                ForEach(Array((0..<WallEdition.all.count).reversed()), id: \.self) { i in
                    let list = WallMatches.byEdition[i]
                    let open = WallProgress.isEditionUnlocked(i, in: stars)
                    NavigationLink {
                        WallEditionView(edition: i)
                    } label: {
                        WallEditionCell(edition: WallEdition.all[i],
                                        done: list.filter { WallProgress.won($0, in: stars) }.count,
                                        total: list.count, open: open, current: i == current)
                    }
                    .buttonStyle(.plain)
                    .disabled(!open)
                }
            }
            .padding(.top, 4)
        }
        .panel(padding: 16)
    }
}

private struct WallEditionCell: View {
    let edition: WallEdition
    let done: Int
    let total: Int
    let open: Bool
    let current: Bool

    var body: some View {
        VStack(spacing: 4) {
            Text(verbatim: String(edition.year)).font(Theme.display(26)).foregroundStyle(open ? Theme.ink : Theme.muted)
            Text(verbatim: WallText.hostFlags(edition)).font(.system(size: 16))
                .lineLimit(1).minimumScaleFactor(0.6)
                .opacity(open ? 1 : 0.35)
            if open {
                Text(verbatim: "\(done)/\(total)").font(Theme.font(12, .bold))
                    .foregroundStyle(done == total ? Theme.gold : Theme.muted)
            } else {
                Image(systemName: "lock.fill").font(.system(size: 11, weight: .bold)).foregroundStyle(Theme.muted)
                    .frame(height: 15)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(open ? Theme.raised : Theme.surface))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .strokeBorder(current ? Theme.primary : (done == total ? Theme.gold.opacity(0.7) : Theme.line), lineWidth: current ? 2 : 1))
        .accessibilityLabel(Text(verbatim: "\(edition.year), \(WallText.hosts(edition)), \(done)/\(total)"))
    }
}

// MARK: - Meciurile unei ediții

struct WallEditionView: View {
    let edition: Int
    @State private var stars = WallProgress.stars
    @State private var playing: WallPlay?

    private var info: WallEdition { WallEdition.all[edition] }
    private var matches: [WallMatch] { WallMatches.byEdition[edition] }

    /// Meciurile, împărțite pe faze, în ordinea în care s-au jucat.
    private var sections: [WallSection] {
        var out: [WallSection] = []
        for m in matches {
            let title = WallText.section(m)
            if let last = out.last, last.title == title {
                out[out.count - 1].matches.append(m)
            } else {
                out.append(WallSection(id: out.count, title: title, matches: [m]))
            }
        }
        return out
    }

    var body: some View {
        ZStack {
            Theme.backdrop
            ScrollView {
                LazyVStack(spacing: 10) {
                    VStack(spacing: 6) {
                        Text(verbatim: String(info.year)).font(Theme.display(54)).foregroundStyle(Theme.ink)
                        Text(verbatim: "\(WallText.hostFlags(info))  \(WallText.hosts(info))")
                            .font(Theme.font(15, .semibold)).foregroundStyle(Theme.muted)
                            .multilineTextAlignment(.center)
                        Text(L("wb.ed.progress", matches.filter { WallProgress.won($0, in: stars) }.count, matches.count))
                            .font(Theme.font(13, .bold)).foregroundStyle(Theme.gold)
                    }
                    .padding(.bottom, 8)

                    ForEach(sections) { section in
                        Text(section.title.uppercased())
                            .font(.system(size: 12, weight: .bold)).foregroundStyle(Theme.muted)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 10)
                        ForEach(section.matches) { m in
                            let open = WallProgress.isUnlocked(m, in: stars)
                            Button {
                                playing = WallPlay(match: m, daily: false)
                            } label: {
                                WallMatchRow(match: m, stars: stars[m.key] ?? 0, open: open)
                            }
                            .buttonStyle(.plain)
                            .disabled(!open)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .onAppear { stars = WallProgress.stars }
        .fullScreenCover(item: $playing, onDismiss: { stars = WallProgress.stars }) { p in
            WallGameView(match: p.match, daily: p.daily)
        }
    }
}

private struct WallSection: Identifiable {
    let id: Int
    let title: String
    var matches: [WallMatch]
}

/// Un meci în listă: steaguri, echipe și, după ce l-ai câștigat, scorul.
private struct WallMatchRow: View {
    let match: WallMatch
    let stars: Int
    let open: Bool

    var body: some View {
        HStack(spacing: 8) {
            WallFlag(code: match.home, size: 30)
            Text(WallText.team(match.home)).font(Theme.font(14, .bold)).foregroundStyle(Theme.ink)
                .lineLimit(2).minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .leading)
            VStack(spacing: 2) {
                if match.stage == .group || match.stage == .secondGroup, !match.group.isEmpty {
                    Text(verbatim: match.group).font(.system(size: 10, weight: .heavy)).foregroundStyle(Theme.muted)
                }
                if stars > 0 {
                    Text(verbatim: "\(match.homeGoals) – \(match.awayGoals)")
                        .font(Theme.display(22)).foregroundStyle(Theme.ink)
                    WallStars(count: stars, size: 9)
                } else if open {
                    Image(systemName: "play.circle.fill").font(.system(size: 24)).foregroundStyle(Theme.primary)
                } else {
                    Image(systemName: "lock.fill").font(.system(size: 14, weight: .bold)).foregroundStyle(Theme.muted)
                        .frame(height: 24)
                }
            }
            .frame(width: 64)
            Text(WallText.team(match.away)).font(Theme.font(14, .bold)).foregroundStyle(Theme.ink)
                .multilineTextAlignment(.trailing)
                .lineLimit(2).minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .trailing)
            WallFlag(code: match.away, size: 30)
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.surface))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(stars > 0 ? Theme.gold.opacity(0.55) : Theme.line, lineWidth: 1))
        .opacity(open ? 1 : 0.45)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(WallText.team(match.home)) – \(WallText.team(match.away))"))
    }
}

// MARK: - Regulile

struct WallRulesView: View {
    var body: some View {
        RulesSheet(title: L("wb.r.title"), color: Theme.wall, rules: [
            ("scope", L("wb.r.aim.t"), L("wb.r.aim.x")),
            ("square.grid.3x3.fill", L("wb.r.wall.t"), L("wb.r.wall.x")),
            ("plus.circle.fill", L("wb.r.bonus.t"), L("wb.r.bonus.x")),
            ("sportscourt.fill", L("wb.r.match.t"), L("wb.r.match.x")),
            ("trophy.fill", L("wb.r.end.t"), L("wb.r.end.x")),
            ("calendar", L("wb.r.daily.t"), L("wb.r.daily.x")),
            ("info.circle.fill", L("wb.r.data.t"), L("wb.r.data.x")),
        ])
    }
}
