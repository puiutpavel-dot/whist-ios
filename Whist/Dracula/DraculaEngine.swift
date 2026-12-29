import Foundation
import SwiftUI

/// Dracula — Noaptea la Bran. Aventură de mister cu explorare cameră cu cameră (capitolul 1).
///
/// Jucătorul rămâne închis peste noapte în castel. Atinge obiectele din fiecare cameră, adună indicii
/// și obiecte, deschide două încuietori (un cod de patru cifre și trei peceți rotative) și ajunge
/// la scara secretă din spatele șemineului. Obiectele se folosesc singure în locul potrivit.
///
/// Lanțul de rezolvare: felinar + chibrituri → placa din curte (1377) → sertarul paznicului (cheia de fier)
/// → biblioteca (caietul, manivela din spatele tabloului) → fântâna (cheia de alamă) → cufărul (pecetea)
/// → șemineul (corb, lună, lup) → scara secretă → ceasul.

enum DRRoom: String, Codable, CaseIterable {
    case courtyard, guardRoom, hall, library, bedroom, stair
    var title: String { L("dr.room.\(rawValue)") }
}

enum DRItem: String, Codable, CaseIterable {
    case lantern, matches, ironKey, crank, brassKey, disc

    var icon: String {
        switch self {
        case .lantern: return "lamp.table.fill"
        case .matches: return "flame"
        case .ironKey: return "key.fill"
        case .crank: return "wrench.adjustable.fill"
        case .brassKey: return "key.horizontal.fill"
        case .disc: return "circle.hexagongrid.circle.fill"
        }
    }
}

/// Locurile care pot fi atinse. Cele care se termină în „Exit”, ușile și scările mută jucătorul în altă cameră.
enum DRSpot: String, CaseIterable {
    case gate, well, plaque, lanternHook, doorGuard, doorHall
    case drawer, matches, register, phone, keyBoard, guardExit
    case fireplace, clock, portrait, doorLibrary, stairsUp, hallExit
    case journal, painting, shelf, libraryExit
    case trunk, mirror, window, bedroomExit
    case candle, footprints, watch, stairExit
}

enum DRFlag: String, Codable {
    case lanternLit, matchesTaken, plaqueRead, drawerOpen, registerRead, libraryOpen, journalRead
    case paintingMoved, wellRaised, trunkOpen, discPlaced, fireplaceOpen, mirrorSeen, finished
}

enum DRPuzzle: String {
    case code, emblems
}

/// Ce se deschide peste scenă: o încuietoare sau un text de citit.
enum DRSheet: Identifiable, Equatable {
    case code, emblems, doc(String)
    var id: String {
        switch self {
        case .code: return "code"
        case .emblems: return "emblems"
        case .doc(let d): return "doc." + d
        }
    }
}

struct DRState: Codable, Equatable {
    var room: DRRoom = .courtyard
    var items: [DRItem] = []
    var flags: Set<DRFlag> = []
    /// Semnul arătat de fiecare pecete: 0 corb, 1 lună, 2 lup, 3 coroană.
    var discs: [Int] = [1, 3, 0]
    /// Ce s-a citit până acum, în ordinea găsirii (id-urile textelor din carnet).
    var clues: [String] = []
    var hints = 0
    var seconds = 0
}

/// Ce se întâmplă după o atingere: textul de arătat și, eventual, o încuietoare sau un document de deschis.
struct DROutcome {
    enum Feel { case none, pickup, unlock, locked, scare, move }
    var text: String
    var feel: Feel = .none
    var puzzle: DRPuzzle? = nil
    var doc: String? = nil
}

/// Regulile jocului, fără interfață: se pot rula și în testul de anduranță.
struct DRGame {
    static let code = [1, 3, 7, 7]
    static let solution = [0, 1, 2]
    static let symbols = 4

    var state = DRState()

    func has(_ item: DRItem) -> Bool { state.items.contains(item) }
    func flag(_ f: DRFlag) -> Bool { state.flags.contains(f) }
    var finished: Bool { flag(.finished) }

    private mutating func set(_ f: DRFlag) { state.flags.insert(f) }
    private mutating func take(_ item: DRItem) { if !state.items.contains(item) { state.items.append(item) } }
    private mutating func drop(_ item: DRItem) { state.items.removeAll { $0 == item } }
    private mutating func clue(_ id: String) { if !state.clues.contains(id) { state.clues.append(id) } }
    private mutating func go(_ room: DRRoom) -> DROutcome {
        state.room = room
        return DROutcome(text: "dr.enter.\(room.rawValue)", feel: .move)
    }

    /// Locurile care pot fi atinse acum, în camera curentă.
    var spots: [DRSpot] {
        switch state.room {
        case .courtyard:
            var s: [DRSpot] = [.gate, .plaque, .well, .doorHall, .doorGuard]
            if !has(.lantern) { s.append(.lanternHook) }
            return s
        case .guardRoom:
            var s: [DRSpot] = [.keyBoard, .phone, .register, .drawer, .guardExit]
            if !flag(.matchesTaken) { s.append(.matches) }
            return s
        case .hall: return [.doorLibrary, .clock, .portrait, .fireplace, .stairsUp, .hallExit]
        case .library: return [.shelf, .painting, .journal, .libraryExit]
        case .bedroom: return [.window, .mirror, .trunk, .bedroomExit]
        case .stair: return [.candle, .footprints, .watch, .stairExit]
        }
    }

    /// Camera în care duce un loc de trecere (nil pentru obiecte).
    static func destination(of spot: DRSpot) -> DRRoom? {
        switch spot {
        case .doorGuard: return .guardRoom
        case .doorHall, .libraryExit, .bedroomExit, .stairExit: return .hall
        case .guardExit, .hallExit: return .courtyard
        case .doorLibrary: return .library
        case .stairsUp: return .bedroom
        default: return nil
        }
    }

    mutating func tap(_ spot: DRSpot) -> DROutcome {
        guard !finished, spots.contains(spot) else { return DROutcome(text: "dr.enter.\(state.room.rawValue)") }
        switch spot {
        // Curtea
        case .gate:
            return DROutcome(text: "dr.gate", feel: .locked)
        case .plaque:
            set(.plaqueRead); clue("plaque")
            return DROutcome(text: "dr.plaque")
        case .lanternHook:
            take(.lantern)
            if has(.matches) {
                drop(.matches); set(.lanternLit)
                return DROutcome(text: "dr.lantern.takeLit", feel: .pickup)
            }
            return DROutcome(text: "dr.lantern.take", feel: .pickup)
        case .well:
            if flag(.wellRaised) { return DROutcome(text: "dr.well.done") }
            guard has(.crank) else { return DROutcome(text: "dr.well.noCrank", feel: .locked) }
            drop(.crank); set(.wellRaised); take(.brassKey)
            return DROutcome(text: "dr.well.use", feel: .unlock)
        case .doorGuard:
            return go(.guardRoom)
        case .doorHall:
            guard flag(.lanternLit) else {
                return DROutcome(text: has(.lantern) ? "dr.hall.darkLantern" : "dr.hall.dark", feel: .locked)
            }
            return go(.hall)

        // Camera paznicului
        case .matches:
            set(.matchesTaken)
            if has(.lantern) {
                set(.lanternLit)
                return DROutcome(text: "dr.matches.takeLit", feel: .pickup)
            }
            take(.matches)
            return DROutcome(text: "dr.matches.take", feel: .pickup)
        case .drawer:
            if flag(.drawerOpen) { return DROutcome(text: "dr.drawer.empty") }
            return DROutcome(text: "dr.drawer.locked", puzzle: .code)
        case .register:
            set(.registerRead); clue("register")
            return DROutcome(text: "dr.register", doc: "register")
        case .phone:
            return DROutcome(text: "dr.phone", feel: .scare)
        case .keyBoard:
            return DROutcome(text: "dr.keyboard")
        case .guardExit:
            return go(.courtyard)

        // Sala mare
        case .fireplace:
            if flag(.fireplaceOpen) { return go(.stair) }
            if !flag(.discPlaced) {
                guard has(.disc) else { return DROutcome(text: "dr.fire.missing", feel: .locked) }
                drop(.disc); set(.discPlaced)
                return DROutcome(text: "dr.fire.place", feel: .unlock)
            }
            return DROutcome(text: "dr.fire.discs", puzzle: .emblems)
        case .clock:
            return DROutcome(text: flag(.fireplaceOpen) ? "dr.clock.ticking" : "dr.clock")
        case .portrait:
            return DROutcome(text: "dr.portrait")
        case .doorLibrary:
            if flag(.libraryOpen) { return go(.library) }
            guard has(.ironKey) else { return DROutcome(text: "dr.library.locked", feel: .locked) }
            drop(.ironKey); set(.libraryOpen)
            state.room = .library
            return DROutcome(text: "dr.library.unlock", feel: .unlock)
        case .stairsUp:
            return go(.bedroom)
        case .hallExit:
            return go(.courtyard)

        // Biblioteca
        case .journal:
            set(.journalRead); clue("journal")
            return DROutcome(text: "dr.journal", doc: "journal")
        case .painting:
            if flag(.paintingMoved) { return DROutcome(text: "dr.painting.done") }
            set(.paintingMoved); take(.crank)
            return DROutcome(text: "dr.painting.move", feel: .pickup)
        case .shelf:
            return DROutcome(text: "dr.shelf")
        case .libraryExit:
            return go(.hall)

        // Odaia de sus
        case .trunk:
            if flag(.trunkOpen) { return DROutcome(text: "dr.trunk.done") }
            guard has(.brassKey) else { return DROutcome(text: "dr.trunk.locked", feel: .locked) }
            drop(.brassKey); set(.trunkOpen); take(.disc); clue("letter")
            return DROutcome(text: "dr.trunk.open", feel: .unlock, doc: "letter")
        case .mirror:
            if flag(.mirrorSeen) { return DROutcome(text: "dr.mirror.again") }
            set(.mirrorSeen)
            return DROutcome(text: "dr.mirror", feel: .scare)
        case .window:
            return DROutcome(text: "dr.window")
        case .bedroomExit:
            return go(.hall)

        // Scara secretă
        case .candle:
            return DROutcome(text: "dr.candle")
        case .footprints:
            return DROutcome(text: "dr.footprints", feel: .scare)
        case .watch:
            set(.finished)
            return DROutcome(text: "dr.end.text", feel: .unlock)
        case .stairExit:
            return go(.hall)
        }
    }

    /// Încercarea unui cod la sertar. nil = cod greșit.
    mutating func tryCode(_ digits: [Int]) -> DROutcome? {
        guard state.room == .guardRoom, !flag(.drawerOpen), digits == Self.code else { return nil }
        set(.drawerOpen); take(.ironKey); clue("note")
        return DROutcome(text: "dr.drawer.open", feel: .unlock, doc: "note")
    }

    /// Rotește o pecete la semnul următor. Întoarce rezultatul doar când ordinea e cea bună.
    mutating func rotate(_ disc: Int) -> DROutcome? {
        guard state.room == .hall, flag(.discPlaced), !flag(.fireplaceOpen), state.discs.indices.contains(disc) else { return nil }
        state.discs[disc] = (state.discs[disc] + 1) % Self.symbols
        guard state.discs == Self.solution else { return nil }
        set(.fireplaceOpen)
        return DROutcome(text: "dr.fire.open", feel: .unlock)
    }

    /// Pasul următor, pentru butonul de indiciu.
    var hint: String {
        if !has(.lantern) { return "dr.hint.lantern" }
        if !flag(.lanternLit) { return "dr.hint.matches" }
        if !flag(.drawerOpen) { return flag(.plaqueRead) ? "dr.hint.code" : "dr.hint.plaque" }
        if !flag(.libraryOpen) { return "dr.hint.library" }
        if !flag(.journalRead) { return "dr.hint.journal" }
        if !flag(.paintingMoved) { return "dr.hint.painting" }
        if !flag(.wellRaised) { return "dr.hint.well" }
        if !flag(.trunkOpen) { return "dr.hint.trunk" }
        if !flag(.discPlaced) { return "dr.hint.disc" }
        if !flag(.fireplaceOpen) { return "dr.hint.order" }
        return "dr.hint.stair"
    }

    /// Drumul complet, pas cu pas (folosit de testul de anduranță). Întoarce false dacă jocul nu se termină.
    mutating func playThrough() -> Bool {
        let first: [DRSpot] = [.gate, .plaque, .lanternHook, .doorGuard, .matches, .register, .phone, .keyBoard, .drawer]
        for s in first { _ = tap(s) }
        guard tryCode(Self.code) != nil else { return false }
        let second: [DRSpot] = [.guardExit, .doorHall, .clock, .portrait, .fireplace, .doorLibrary, .journal, .shelf, .painting,
                                .libraryExit, .hallExit, .well, .doorHall, .stairsUp, .mirror, .window, .trunk, .bedroomExit, .fireplace]
        for s in second { _ = tap(s) }
        var turns = 0
        while !flag(.fireplaceOpen), turns < 40 {
            let i = (0..<3).first { state.discs[$0] != Self.solution[$0] } ?? 0
            _ = rotate(i)
            turns += 1
        }
        for s in [DRSpot.clock, .fireplace, .candle, .footprints, .watch] { _ = tap(s) }
        return finished && state.items == [.lantern]
    }
}

// MARK: - Motorul pentru interfață

@MainActor
final class DraculaEngine: ObservableObject {
    static let saveKey = "dr.save.v1"

    @Published private(set) var game: DRGame
    /// Textul de sub scenă (cheie de traducere).
    @Published private(set) var message: String
    @Published var sheet: DRSheet?
    /// Crește la fiecare cod greșit, ca încuietoarea să se scuture.
    @Published private(set) var wrongCode = 0
    private let persist: Bool

    var state: DRState { game.state }

    init(resume: Bool = true, persist: Bool = true) {
        self.persist = persist
        if resume, persist, let saved = Self.load() {
            game = DRGame(state: saved)
            message = "dr.enter.\(saved.room.rawValue)"
        } else {
            game = DRGame()
            message = "dr.start"
            if persist { sheet = .doc("intro") }
            save()
        }
    }

    static func load() -> DRState? {
        guard let data = UserDefaults.standard.data(forKey: saveKey),
              let s = try? JSONDecoder().decode(DRState.self, from: data),
              s.discs.count == 3, !s.flags.contains(.finished) else { return nil }
        return s
    }

    static var hasSave: Bool { load() != nil }

    static func clearSave() { UserDefaults.standard.removeObject(forKey: saveKey) }

    private func save() {
        guard persist else { return }
        if game.finished { Self.clearSave(); return }
        if let data = try? JSONEncoder().encode(game.state) { UserDefaults.standard.set(data, forKey: Self.saveKey) }
    }

    private func apply(_ out: DROutcome) {
        message = out.text
        if let id = out.doc {
            sheet = .doc(id)
        } else if let p = out.puzzle {
            sheet = p == .code ? .code : .emblems
        } else if !game.flag(.fireplaceOpen) || sheet != .emblems {
            // la peceți, foaia rămâne o clipă deschisă după rezolvare și se închide singură
            sheet = nil
        }
        switch out.feel {
        case .pickup, .move: Haptics.tap()
        case .unlock: Haptics.success()
        case .locked, .scare: Haptics.warning()
        case .none: break
        }
        save()
    }

    func tap(_ spot: DRSpot) {
        guard !game.finished else { return }
        apply(game.tap(spot))
    }

    func tryCode(_ digits: [Int]) {
        if let out = game.tryCode(digits) {
            apply(out)
        } else {
            wrongCode += 1
            Haptics.warning()
        }
    }

    func rotate(_ disc: Int) {
        if let out = game.rotate(disc) {
            apply(out)
        } else {
            Haptics.tap()
            save()
        }
    }

    func useHint() {
        game.state.hints += 1
        message = game.hint
        Haptics.tap()
        save()
    }

    func show(item: DRItem) {
        let lit = item == .lantern && game.flag(.lanternLit)
        message = lit ? "dr.item.lanternLit.x" : "dr.item.\(item.rawValue).x"
    }

    func tick() {
        guard !game.finished else { return }
        game.state.seconds += 1
        if game.state.seconds % 10 == 0 { save() }
    }

    func pause() { save() }

    /// Pentru capturi: sala mare, cu felinarul aprins și pecetea în mână.
    static func demo(room: DRRoom = .hall) -> DraculaEngine {
        let e = DraculaEngine(resume: false, persist: false)
        var g = DRGame()
        g.state.room = room
        g.state.items = [.lantern, .disc]
        g.state.flags = [.lanternLit, .matchesTaken, .plaqueRead, .drawerOpen, .libraryOpen, .journalRead, .paintingMoved, .wellRaised, .trunkOpen]
        g.state.clues = ["plaque", "register", "note", "journal", "letter"]
        g.state.seconds = 754
        e.game = g
        e.message = "dr.enter.\(room.rawValue)"
        return e
    }
}

/// Un text de citit pe tot ecranul (bilet, caiet, scrisoare).
struct DRDoc: Identifiable {
    let id: String
    var title: String { L("dr.clue.\(id).t") }
    var text: String { L("dr.clue.\(id).x") }
}

func drTime(_ seconds: Int) -> String {
    String(format: "%d:%02d", seconds / 60, seconds % 60)
}
