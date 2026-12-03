import Foundation
import SpriteKit

/// Le avventure di Aehtra: meteo del giorno, colpi di scena, nemesi, campagna dei lidi,
/// giallo della spiaggia, pronostico, mercante e album delle figurine.
/// Ogni cosa ha una versione locale: con Aehtra accesa i testi (e alcune scelte) li scrive lei.

enum Day {
    static var today: String {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "it_IT")
        return f.string(from: Date())
    }
    static var week: String {
        let c = Calendar(identifier: .iso8601)
        let d = Date()
        return "\(c.component(.yearForWeekOfYear, from: d))-W\(c.component(.weekOfYear, from: d))"
    }
    /// numero stabile per un testo (per scegliere cose "a caso" ma uguali per tutto il giorno)
    static func seed(_ s: String) -> Int {
        var h = 5381
        for u in s.unicodeScalars { h = ((h << 5) &+ h) &+ Int(u.value) }
        return abs(h)
    }
}

private let ud = UserDefaults.standard

private func loadJSON<T: Decodable>(_ key: String) -> T? {
    guard let d = ud.data(forKey: key) else { return nil }
    return try? JSONDecoder().decode(T.self, from: d)
}
private func saveJSON<T: Encodable>(_ v: T, _ key: String) {
    if let d = try? JSONEncoder().encode(v) { ud.set(d, forKey: key) }
}

// MARK: - Modalità della partita

enum MatchMode: Equatable {
    case normal, nemesis, lido(Int)
}

// MARK: - Meteo del giorno

enum Meteo {
    enum Kind: String, CaseIterable { case sole, vento, marea, afa, nebbia }

    static func emoji(_ k: Kind) -> String {
        switch k { case .sole: return "☀️"; case .vento: return "🌬️"; case .marea: return "🌊"; case .afa: return "🥵"; case .nebbia: return "🌫️" }
    }
    static func name(_ k: Kind) -> String {
        switch k { case .sole: return "Sole"; case .vento: return "Vento"; case .marea: return "Alta marea"; case .afa: return "Afa"; case .nebbia: return "Nebbia" }
    }
    static func rule(_ k: Kind) -> String {
        switch k {
        case .sole: return "Giornata perfetta: regole normali."
        case .vento: return "Il vento fa deviare tutti i colpi lanciati."
        case .marea: return "Il fiume si allarga: si passa solo dai ponti, più stretti."
        case .afa: return "Fa caldo: i ghiaccioli si ricaricano più lentamente."
        case .nebbia: return "Nebbia: le truppe nemiche nella loro metà quasi non si vedono."
        }
    }

    static var today: Kind {
        if ud.string(forKey: "meteo_day") == Day.today, let r = ud.string(forKey: "meteo_kind"), let k = Kind(rawValue: r) { return k }
        // senza Aehtra: tempo deciso dal giorno (sole un po' più spesso)
        let pool: [Kind] = [.sole, .sole, .vento, .marea, .afa, .nebbia]
        return pool[Day.seed(Day.today) % pool.count]
    }
    static var bulletin: String {
        if ud.string(forKey: "meteo_day") == Day.today, let b = ud.string(forKey: "meteo_text"), !b.isEmpty { return b }
        return emoji(today) + " " + name(today) + ". " + rule(today)
    }

    /// Una volta al giorno Aehtra sceglie il tempo e scrive il bollettino
    static func refresh() {
        guard Aehtra.online, ud.string(forKey: "meteo_asked") != Day.today else { return }
        ud.set(Day.today, forKey: "meteo_asked")
        Aehtra.ask("meteo", dati: ["giorno": Day.today, "tipi": Kind.allCases.map { $0.rawValue },
                                  "regole": Kind.allCases.map { "\($0.rawValue): \(rule($0))" }]) { j in
            guard let t = j?["tipo"] as? String, let k = Kind(rawValue: t.lowercased()) else { return }
            ud.set(Day.today, forKey: "meteo_day")
            ud.set(k.rawValue, forKey: "meteo_kind")
            let b = (j?["bollettino"] as? String).map { String($0.prefix(160)) } ?? ""
            ud.set(emoji(k) + " " + name(k) + ". " + (b.isEmpty ? rule(k) : b), forKey: "meteo_text")
        }
    }
}

// MARK: - La nemesi

enum Nemesis {
    static var name: String { get { ud.string(forKey: "nem_name") ?? "Tony Ombrellone" } set { ud.set(newValue, forKey: "nem_name") } }
    static var title: String { get { ud.string(forKey: "nem_title") ?? "il re dei lettini abusivi" } set { ud.set(newValue, forKey: "nem_title") } }
    static var wins: Int { get { ud.integer(forKey: "nem_w") } set { ud.set(newValue, forKey: "nem_w") } }      // vittorie della nemesi
    static var losses: Int { get { ud.integer(forKey: "nem_l") } set { ud.set(newValue, forKey: "nem_l") } }    // sconfitte della nemesi
    static var laneL: Double { get { ud.double(forKey: "nem_ll") } set { ud.set(newValue, forKey: "nem_ll") } }
    static var laneR: Double { get { ud.double(forKey: "nem_lr") } set { ud.set(newValue, forKey: "nem_lr") } }
    static var usage: [String: Double] {
        get { ud.dictionary(forKey: "nem_use") as? [String: Double] ?? [:] }
        set { ud.set(newValue, forKey: "nem_use") }
    }
    static var lines: [String: [String]] {
        get { ud.dictionary(forKey: "nem_lines") as? [String: [String]] ?? [:] }
        set { ud.set(newValue, forKey: "nem_lines") }
    }
    static let defaultLines: [String: [String]] = [
        "inizio": ["Questo lettino è mio, %@. Anche oggi.", "Ho studiato le tue mosse, %@. Tutte.", "Ancora tu? Porta la crema, scotterà."],
        "vittoria": ["Come previsto. Il lido resta mio!", "Torna quando avrai imparato a difendere.", "Ti lascio l'ombra… del mio ombrellone."],
        "sconfitta": ["Fortuna. Solo fortuna. La prossima è mia.", "Non finisce qui, me la lego al dito!", "Hai vinto una battaglia, non la stagione."]
    ]
    static func line(_ k: String) -> String {
        let l = lines[k] ?? []
        let pool = l.isEmpty ? (defaultLines[k] ?? ["…"]) : l
        return String(format: pool.randomElement() ?? "…", "Andrei")
    }

    /// Impara dalle tue partite normali: corsia preferita e carte più usate
    static func observe(left: Int, right: Int, plays: [String: Int]) {
        laneL = laneL * 0.9 + Double(left)
        laneR = laneR * 0.9 + Double(right)
        var u = usage.mapValues { $0 * 0.9 }
        for (id, n) in plays { u[id, default: 0] += Double(n) }
        usage = u.filter { $0.value > 0.3 }
    }
    static var favorites: [String] { return usage.sorted { $0.value > $1.value }.prefix(3).map { $0.key } }
    /// attacca dove difendi meno: il lato opposto a quello che attacchi di solito
    static var attackLeft: Bool { return laneR > laneL }
    static var habitText: String {
        var parts: [String] = []
        if laneL + laneR > 3 { parts.append(laneL > laneR ? "attacchi quasi sempre a sinistra" : "attacchi quasi sempre a destra") }
        let fav = favorites.compactMap { Cards.byId($0)?.name }
        if !fav.isEmpty { parts.append("ti fidi troppo di " + fav.joined(separator: ", ")) }
        return parts.isEmpty ? "ti sta ancora studiando" : parts.joined(separator: " e ")
    }

    /// Mazzo costruito apposta contro le tue carte preferite
    static func deck() -> [String] {
        var ids: [String] = []
        func add(_ list: [String]) { for id in list where Cards.byId(id) != nil && !ids.contains(id) { ids.append(id); return } }
        for id in favorites {
            guard let c = Cards.byId(id) else { continue }
            if c.flying { add(["scimmia", "gabbiani", "pescatore", "pistola"]) }
            else if c.count > 1 { add(["onda", "pallone", "barbecue", "anguria"]) }
            else if c.hp > 1000 { add(["granchi", "squalo", "stelle", "granita"]) }
            else if c.range > 30 { add(["pallone", "secchiata", "gabbiani", "moto"]) }
            else if c.isBuilding { add(["bodybuilder", "fuochi", "re"]) }
            else { add(["bagnino", "foca", "secchiata"]) }
        }
        add(["orca", "capitano", "pirata", "aragosta", "balena"])
        add(["scimmia", "gabbiani", "pescatore"])
        add(["onda", "pallone", "temporale"])
        for c in Cards.all.shuffled() where ids.count < 8 && !ids.contains(c.id) && c.cost <= 5 { ids.append(c.id) }
        return Array(ids.prefix(8))
    }

    static func record(nemesisWon: Bool?) {
        if nemesisWon == true { wins += 1 } else if nemesisWon == false { losses += 1 }
        refresh(result: nemesisWon == nil ? "pareggio" : (nemesisWon! ? "ha vinto la nemesi" : "ha vinto Andrei"))
    }

    /// Aehtra dà alla nemesi nome, soprannome e battute nuove dopo ogni scontro
    static func refresh(result: String?) {
        let dati: [String: Any] = ["nome_attuale": name, "soprannome": title, "abitudini_di_andrei": habitText,
                                   "bilancio": "nemesi \(wins) vittorie, Andrei \(losses) vittorie", "ultimo_risultato": result ?? "nessuno",
                                   "puo_cambiare_nome": wins + losses == 0]
        Aehtra.ask("nemesi", dati: dati) { j in
            guard let j = j else { return }
            if wins + losses == 0, let n = j["nome"] as? String, !n.isEmpty { name = String(n.prefix(24)) }
            if let t = j["soprannome"] as? String, !t.isEmpty { title = String(t.prefix(40)) }
            if let f = j["frasi"] as? [String: Any] {
                var out: [String: [String]] = [:]
                for k in ["inizio", "vittoria", "sconfitta"] {
                    if let arr = f[k] as? [String] { out[k] = arr.prefix(3).map { String($0.prefix(90)).replacingOccurrences(of: "%", with: "") } }
                }
                if !out.isEmpty { lines = out }
            }
        }
    }
}

// MARK: - Campagna dei lidi

struct Lido {
    let name: String
    let rival: String
    let weather: Meteo.Kind
    let botBonus: Int          // livelli in più per l'avversario
    let elixir: CGFloat        // velocità dei ghiaccioli
    let event: String?         // colpo di scena garantito
    let story: String
    let deck: [String]
}

enum Campaign {
    static let lidi: [Lido] = [
        Lido(name: "Lido Conchiglia", rival: "Gino il bagnino pigro", weather: .sole, botBonus: -1, elixir: 1, event: nil,
             story: "Gino dorme sul seggiolone da tre estati. Svegliarlo è il primo passo per diventare il re della costa.", deck: ["bagnino", "granchi", "scimmia", "onda", "paguro", "foca", "pistola", "nonna"]),
        Lido(name: "Bagni Aurora", rival: "Le gemelle del pedalò", weather: .vento, botBonus: 0, elixir: 1, event: "gabbiano",
             story: "Le gemelle noleggiano pedalò solo a chi le batte. Il vento oggi soffia forte e i gabbiani sono affamati.", deck: ["pedalo", "gabbiani", "surfista", "pallone", "racchettoni", "granchi", "scimmia", "secchiata"]),
        Lido(name: "Spiaggia dei Pini", rival: "Nonna Pina", weather: .afa, botBonus: 0, elixir: 1, event: nil,
             story: "Nonna Pina difende il suo angolo all'ombra dei pini con la ciabatta e le polpette. Con quest'afa è più cattiva del solito.", deck: ["nonna", "bagnanti", "crema", "gelataio", "foca", "pallone", "carretto", "granchi"]),
        Lido(name: "Lido Corallo", rival: "Capitan Sardina", weather: .marea, botBonus: 1, elixir: 1, event: "ondata",
             story: "Il capitano dice che la spiaggia è sua per diritto di naufragio. L'alta marea gli dà ragione: si passa solo dai ponti.", deck: ["capitano", "pirata", "sub", "squalo", "onda", "cavalluccio", "pescatore", "secchiata"]),
        Lido(name: "Bagni Marconi", rival: "DJ Sabbiolino", weather: .sole, botBonus: 1, elixir: 1.4, event: "cocco",
             story: "Festa in spiaggia tutta la notte: qui i ghiaccioli scorrono a fiumi e si gioca a ritmo doppio.", deck: ["dj", "animatore", "moto", "ciclista", "zanzare", "anguria", "racchettoni", "pallone"]),
        Lido(name: "Scogliera Blu", rival: "Polpo Ottavio", weather: .nebbia, botBonus: 1, elixir: 1, event: nil,
             story: "Ottavio si nasconde nella nebbia tra gli scogli. Non lo vedi arrivare finché non è troppo tardi.", deck: ["polpo", "medusa", "riccio", "squalo", "delfino", "sirena", "granita", "stelle"]),
        Lido(name: "Lido del Faro", rival: "La guardiana Lucia", weather: .vento, botBonus: 2, elixir: 1, event: "ondata",
             story: "Lucia accende il faro e acceca chiunque si avvicini. Il vento porta le onde fin sotto la torre.", deck: ["faro", "fotografo", "bagnina", "scimmia", "orca", "onda", "pallone", "gabbiani"]),
        Lido(name: "Costa dei Gelati", rival: "Il Gelataio Mascherato", weather: .afa, botBonus: 2, elixir: 0.9, event: "cocco",
             story: "Nessuno conosce il suo volto, tutti conoscono i suoi coni. Con il caldo che fa, ogni ghiacciolo vale oro.", deck: ["gelataio", "granita", "carretto", "re", "bagnino", "secchiata", "cocktail", "granchi"]),
        Lido(name: "Isola dei Pirati", rival: "Barbarossa Junior", weather: .marea, botBonus: 3, elixir: 1, event: "gabbiano",
             story: "L'isola si raggiunge solo con l'alta marea. Barbarossa Junior ha addestrato i gabbiani a rubare le carte.", deck: ["pirata", "capitano", "aragosta", "orca", "fuochi", "gabbiani", "zanzare", "onda"]),
        Lido(name: "Grand Hotel Riviera", rival: "Il Direttore", weather: .nebbia, botBonus: 4, elixir: 1.2, event: "ondata",
             story: "L'ultimo lido, il più elegante. Il Direttore non ha mai perso una partita sulla sua sabbia privata.", deck: ["balena", "re", "orca", "temporale", "sirena", "bodybuilder", "fuochi", "pellicano"])
    ]
    static var progress: Int { get { ud.integer(forKey: "camp_prog") } set { ud.set(min(lidi.count, newValue), forKey: "camp_prog") } }
    static var stories: [String: String] {
        get { ud.dictionary(forKey: "camp_story") as? [String: String] ?? [:] }
        set { ud.set(newValue, forKey: "camp_story") }
    }
    static func story(_ i: Int) -> String { return stories["\(i)"] ?? lidi[i].story }
    static func reward(_ i: Int) -> (coins: Int, cardId: String, copies: Int) {
        let pool = lidi[i].deck.filter { Cards.byId($0) != nil }
        return (60 + i * 25, pool[Day.seed(lidi[i].name) % max(1, pool.count)], 6 + i * 2)
    }
    /// Aehtra riscrive la storia del prossimo lido con quello che è successo finora
    static func refreshStory(_ i: Int) {
        guard i < lidi.count, stories["\(i)"] == nil else { return }
        let l = lidi[i]
        Aehtra.ask("lido", dati: ["lido": l.name, "rivale": l.rival, "meteo": Meteo.name(l.weather), "trama_base": l.story,
                                  "lidi_conquistati": lidi.prefix(i).map { $0.name }]) { j in
            if let s = j?["storia"] as? String, !s.isEmpty { var st = stories; st["\(i)"] = String(s.prefix(240)); stories = st }
        }
    }
}

// MARK: - Il giallo della spiaggia

struct GialloCase: Codable {
    var week: String
    var title: String
    var story: String
    var suspects: [String]
    var clues: [String]
    var culprit: String
    var unlocked: Int
    var solved: Bool
    var failed: Bool
    var byAehtra: Bool
}

enum Giallo {
    static var current: GialloCase {
        if let c: GialloCase = loadJSON("giallo"), c.week == Day.week { return c }
        let c = generateLocal()
        saveJSON(c, "giallo")
        return c
    }
    static func save(_ c: GialloCase) { saveJSON(c, "giallo") }

    static let crimes = ["la cassa del chiosco", "il pallone d'oro del torneo", "la ricetta segreta della granita", "il trofeo del castello di sabbia",
                         "le chiavi della cabina", "il fischietto d'argento del bagnino", "la collana di conchiglie della sirena", "l'ultimo cocco del venditore"]

    /// Caso risolvibile: gli indizi sono tutti veri per il colpevole ed escludono gli altri uno alla volta
    static func generateLocal() -> GialloCase {
        let troops = Cards.all.filter { card in
            !card.isSpell && !card.isBuilding && Cards.builtin.contains { $0.id == card.id }
        }
        var rng = SeededRandom(seed: UInt64(Day.seed(Day.week)))
        var pool = troops
        var suspects: [CardDef] = []
        while suspects.count < 4 && !pool.isEmpty { suspects.append(pool.remove(at: Int(rng.next() % UInt64(pool.count)))) }
        let culprit = suspects[Int(rng.next() % UInt64(suspects.count))]
        let crime = crimes[Int(rng.next() % UInt64(crimes.count))]
        var clues: [String] = []
        let others = suspects.filter { $0.id != culprit.id }
        // indizi veri per il colpevole, ognuno scarta almeno un innocente se possibile
        var candidates: [(String, (CardDef) -> Bool)] = [
            (culprit.flying ? "Un testimone giura di averlo visto arrivare dal cielo." : "Sulla sabbia ci sono impronte: il colpevole non vola.", { $0.flying == culprit.flying }),
            (culprit.range > 30 ? "Il colpo è partito da lontano." : "Il ladro è arrivato fin sotto il chiosco.", { ($0.range > 30) == (culprit.range > 30) }),
            (culprit.cost >= 4 ? "Era qualcuno di importante: costa almeno 4 ghiaccioli." : "Era qualcuno di poco conto: costa meno di 4 ghiaccioli.", { ($0.cost >= 4) == (culprit.cost >= 4) }),
            (culprit.hp >= 600 ? "Ha sfondato la porta: è uno bello robusto." : "È passato dalla finestrella: è uno mingherlino.", { ($0.hp >= 600) == (culprit.hp >= 600) }),
            ("Il colpevole è di rarità \(rarityNames[culprit.rarity]).", { $0.rarity == culprit.rarity }),
            (culprit.count > 1 ? "Non era solo: erano in gruppo." : "Ha agito da solo.", { ($0.count > 1) == (culprit.count > 1) }),
            ("Sul luogo del delitto c'è un biglietto firmato \"\(culprit.name.prefix(1))…\".", { $0.name.prefix(1) == culprit.name.prefix(1) })
        ]
        // prima gli indizi che scartano qualcuno, l'ultimo è quasi decisivo
        candidates.sort { a, b in others.filter { !a.1($0) }.count > others.filter { !b.1($0) }.count }
        var remaining = others
        for (text, test) in candidates where clues.count < 5 {
            let out = remaining.filter { !test($0) }
            if !out.isEmpty || clues.count < 3 { clues.append(text); remaining = remaining.filter { test($0) } }
        }
        if !remaining.isEmpty, clues.count < 5 { clues.append("Sul luogo del delitto c'è un biglietto firmato \"\(culprit.name.prefix(2))…\".") }
        while clues.count < 5 { clues.append("Un granchio ha visto tutto, ma parla solo granchiese.") }
        let story = "Questa notte qualcuno ha rubato \(crime). Quattro sospettati non hanno un alibi. Ogni partita vinta ti dà un indizio: quando sei sicuro, accusa il colpevole. Hai una sola possibilità."
        return GialloCase(week: Day.week, title: "Il mistero di " + crime, story: story, suspects: suspects.map { $0.id }, clues: clues,
                          culprit: culprit.id, unlocked: 1, solved: false, failed: false, byAehtra: false)
    }

    /// Con Aehtra accesa riscrive il caso (stessi sospettati e stesso colpevole: gli indizi restano verificabili)
    static func refresh() {
        var c = current
        guard !c.byAehtra, !c.solved, !c.failed else { return }
        let suspects = c.suspects.compactMap { Cards.byId($0) }.map { ["id": $0.id, "nome": $0.name, "descrizione": $0.desc] }
        Aehtra.ask("giallo", dati: ["sospettati": suspects, "colpevole": c.culprit, "indizi_veri": c.clues, "titolo": c.title]) { j in
            guard let j = j else { return }
            c = current
            if let t = j["titolo"] as? String, !t.isEmpty { c.title = String(t.prefix(60)) }
            if let s = j["storia"] as? String, !s.isEmpty { c.story = String(s.prefix(300)) + " Ogni partita vinta ti dà un indizio."}
            if let cl = j["indizi"] as? [String], cl.count >= 5 { c.clues = cl.prefix(5).map { String($0.prefix(110)) } }
            c.byAehtra = true
            save(c)
        }
    }

    static func onWin() -> String? {
        var c = current
        guard !c.solved, !c.failed, c.unlocked < c.clues.count else { return nil }
        c.unlocked += 1
        save(c)
        return "🔍 Nuovo indizio nel giallo: \"\(c.clues[c.unlocked - 1])\""
    }

    static func accuse(_ id: String) -> (right: Bool, text: String) {
        var c = current
        guard !c.solved && !c.failed else { return (false, "Il caso è chiuso. Torna lunedì per un nuovo mistero.") }
        let right = id == c.culprit
        if right {
            c.solved = true
            let bonus = 40 * (c.clues.count - c.unlocked + 1)
            Missions.coins += 80 + bonus
            Levels.addCopies(c.culprit, 10)
            save(c)
            return (true, "Caso risolto! +\(80 + bonus) 🐚 e 10 copie di \(Cards.byId(c.culprit)?.name ?? c.culprit). Meno indizi usi, più guadagni.")
        }
        c.failed = true
        save(c)
        return (false, "Sbagliato! Il colpevole era \(Cards.byId(c.culprit)?.name ?? c.culprit). Il prossimo mistero arriva lunedì.")
    }
}

struct SeededRandom {
    var state: UInt64
    init(seed: UInt64) { state = seed == 0 ? 0x9E3779B97F4A7C15 : seed }
    mutating func next() -> UInt64 {
        state ^= state << 13; state ^= state >> 7; state ^= state << 17
        return state
    }
}

// MARK: - Pronostico con scommessa

enum Pronostico {
    enum Kind: String, CaseIterable { case perdiSinistra, perdiDestra, maxUnaCorona, sprechi, sconfitta, nienteTorri }
    static let stake = 20

    static func text(_ k: Kind) -> String {
        switch k {
        case .perdiSinistra: return "Perderai l'ombrellone di sinistra."
        case .perdiDestra: return "Perderai l'ombrellone di destra."
        case .maxUnaCorona: return "Non farai più di una corona."
        case .sprechi: return "Sprecherai più di 8 secondi di ghiaccioli pieni."
        case .sconfitta: return "Perderai questa partita."
        case .nienteTorri: return "Non abbatterai nessun ombrellone."
        }
    }
    static var kind: Kind {
        get { Kind(rawValue: ud.string(forKey: "pron_kind") ?? "") ?? newKind() }
        set { ud.set(newValue.rawValue, forKey: "pron_kind") }
    }
    @discardableResult static func newKind() -> Kind {
        let k = Kind.allCases.randomElement()!
        ud.set(k.rawValue, forKey: "pron_kind")
        ud.removeObject(forKey: "pron_phrase")
        phraseFromAehtra(k)
        return k
    }
    static var phrase: String { return ud.string(forKey: "pron_phrase") ?? ("🔮 " + text(kind)) }
    static var accepted: Bool { get { ud.bool(forKey: "pron_bet") } set { ud.set(newValue, forKey: "pron_bet") } }

    static func phraseFromAehtra(_ k: Kind) {
        Aehtra.ask("pronostico", dati: ["previsione": text(k), "vittorie": Profile.wins, "sconfitte": Profile.losses]) { j in
            if let f = j?["frase"] as? String, !f.isEmpty, ud.string(forKey: "pron_kind") == k.rawValue {
                ud.set("🔮 " + String(f.prefix(110)), forKey: "pron_phrase")
            }
        }
    }

    /// Fatti della partita → la previsione si è avverata?
    static func cameTrue(lostLeft: Bool, lostRight: Bool, myCrowns: Int, leak: CGFloat, won: Bool?) -> Bool {
        switch kind {
        case .perdiSinistra: return lostLeft
        case .perdiDestra: return lostRight
        case .maxUnaCorona: return myCrowns <= 1
        case .sprechi: return leak > 8
        case .sconfitta: return won == false
        case .nienteTorri: return myCrowns == 0
        }
    }
    /// Chiude la scommessa e prepara la prossima previsione
    static func settle(lostLeft: Bool, lostRight: Bool, myCrowns: Int, leak: CGFloat, won: Bool?) -> String? {
        defer { accepted = false; newKind() }
        guard accepted else { return nil }
        if cameTrue(lostLeft: lostLeft, lostRight: lostRight, myCrowns: myCrowns, leak: leak, won: won) {
            return "🔮 Il pronostico si è avverato: hai perso la puntata di \(stake) 🐚."
        }
        Missions.coins += stake * 2
        return "🔮 Hai smentito il pronostico! Vinci \(stake * 2) 🐚."
    }
}

// MARK: - Il mercante contrattatore

struct MerchantOffer: Codable {
    var day: String
    var cardId: String
    var copies: Int
    var price: Int
    var haggles: Int
    var offended: Bool
    var sold: Bool
    var lastLine: String
}

enum Mercante {
    static var name: String { ud.string(forKey: "merc_name") ?? "Salvatore il Mercante" }
    static var today: MerchantOffer {
        if let o: MerchantOffer = loadJSON("merc_offer"), o.day == Day.today { return o }
        let pool = Cards.all.filter { !$0.isSpell || $0.rarity >= 1 }
        let c = pool[Day.seed(Day.today + "m") % max(1, pool.count)]
        let copies = [12, 8, 5, 3][min(3, c.rarity)]
        let price = [140, 220, 320, 480][min(3, c.rarity)]
        let o = MerchantOffer(day: Day.today, cardId: c.id, copies: copies, price: price, haggles: 0, offended: false, sold: false,
                              lastLine: "Guarda che roba, amico! \(copies) copie di \(c.name), solo per te.")
        saveJSON(o, "merc_offer")
        greet()
        return o
    }
    static func save(_ o: MerchantOffer) { saveJSON(o, "merc_offer") }

    static let moves = ["Fammi uno sconto, dai!", "Pago subito, in contanti.", "Più avanti la vendono a metà prezzo."]

    /// Trattativa: ogni mossa ha un rischio diverso. Dopo 3 tentativi il prezzo è quello.
    static func haggle(_ move: Int) -> MerchantOffer {
        var o = today
        guard !o.sold, !o.offended, o.haggles < 3 else { return o }
        o.haggles += 1
        let roll = Int.random(in: 0..<100)
        switch move {
        case 0: // richiesta gentile: sconto piccolo quasi sicuro
            if roll < 80 { o.price = Int(Double(o.price) * 0.92); o.lastLine = "Va bene, va bene… ma solo perché hai la faccia simpatica." }
            else { o.lastLine = "Sconto? Già ti sto regalando tutto!" }
        case 1: // contanti: sconto medio
            if roll < 55 { o.price = Int(Double(o.price) * 0.85); o.lastLine = "Contanti? Allora ci intendiamo. Prezzo speciale." }
            else { o.price = Int(Double(o.price) * 1.05); o.lastLine = "I contanti li vogliono tutti. Anzi, il prezzo sale." }
        default: // bluff: sconto grande o si offende
            if roll < 35 { o.price = Int(Double(o.price) * 0.7); o.lastLine = "Cosa?! Chi te l'ha detto? Va bene, ti batto qualunque prezzo!" }
            else { o.offended = true; o.lastLine = "Mi offendi! Oggi non ti vendo più niente. Torna domani." }
        }
        save(o)
        if Aehtra.online { aehtraLine(move: moves[move], result: o) }
        return o
    }

    static func buy() -> String {
        var o = today
        guard !o.sold, !o.offended else { return o.offended ? "Il mercante oggi non ti parla." : "Hai già comprato l'offerta di oggi." }
        guard Missions.coins >= o.price else { return "Servono \(o.price) 🐚, ne hai \(Missions.coins)." }
        Missions.coins -= o.price
        Levels.addCopies(o.cardId, o.copies)
        o.sold = true
        o.lastLine = "Affare fatto! È stato un piacere."
        save(o)
        return "+\(o.copies) copie di \(Cards.byId(o.cardId)?.name ?? o.cardId)"
    }

    static func greet() {
        guard ud.string(forKey: "merc_greet") != Day.today else { return }
        ud.set(Day.today, forKey: "merc_greet")
        let o: MerchantOffer? = loadJSON("merc_offer")
        guard let off = o else { return }
        Aehtra.ask("mercante", dati: ["situazione": "saluto del mattino", "carta": Cards.byId(off.cardId)?.name ?? off.cardId,
                                     "copie": off.copies, "prezzo": off.price]) { j in
            guard var cur: MerchantOffer = loadJSON("merc_offer"), cur.day == Day.today else { return }
            if let n = j?["nome"] as? String, !n.isEmpty, ud.string(forKey: "merc_name") == nil { ud.set(String(n.prefix(30)), forKey: "merc_name") }
            if let f = j?["frase"] as? String, !f.isEmpty, cur.haggles == 0 { cur.lastLine = String(f.prefix(140)); saveJSON(cur, "merc_offer") }
        }
    }
    static func aehtraLine(move: String, result: MerchantOffer) {
        let esito = result.offended ? "si è offeso e chiude bottega" : "il prezzo ora è \(result.price)"
        Aehtra.ask("mercante", dati: ["situazione": "il cliente dice: \(move)", "esito": esito, "carta": Cards.byId(result.cardId)?.name ?? ""]) { j in
            guard var cur: MerchantOffer = loadJSON("merc_offer"), cur.day == Day.today, cur.haggles == result.haggles else { return }
            if let f = j?["frase"] as? String, !f.isEmpty { cur.lastLine = String(f.prefix(140)); saveJSON(cur, "merc_offer") }
        }
    }
}

// MARK: - Album delle figurine

struct Sticker: Codable {
    var id: String
    var date: String
    var emoji: String
    var title: String
    var desc: String
}

enum Album {
    static var stickers: [Sticker] {
        get { loadJSON("album") ?? [] }
        set { saveJSON(Array(newValue.suffix(60)), "album") }
    }

    /// Decide se la partita merita una figurina
    static func consider(won: Bool?, myCrowns: Int, lostTower: Bool, overtime: Bool, secondsUsed: Double, vsAehtra: Bool, mode: MatchMode, weather: Meteo.Kind) -> Sticker? {
        guard won == true else { return nil }
        var pick: (String, String, String)?
        if case .lido(let i) = mode { pick = ("🏝️", "Conquista di \(Campaign.lidi[i].name)", "Hai battuto \(Campaign.lidi[i].rival).") }
        else if mode == .nemesis { pick = ("😈", "Nemesi battuta", "Hai sconfitto \(Nemesis.name) sulla sua sabbia.") }
        else if myCrowns == 3 && lostTower { pick = ("🔥", "La grande rimonta", "Sotto di un ombrellone, hai vinto con tre corone.") }
        else if myCrowns == 3 && secondsUsed < 90 { pick = ("⚡", "Vittoria lampo", "Tre corone in meno di un minuto e mezzo.") }
        else if myCrowns == 3 { pick = ("👑", "Tris d'ombrelloni", "Tre corone, spiaggia ripulita.") }
        else if lostTower { pick = ("💪", "Rimonta in costume", "Hai perso un ombrellone ma hai vinto lo stesso.") }
        else if overtime { pick = ("⏱️", "All'ultimo tuffo", "Vinta ai supplementari.") }
        else if vsAehtra { pick = ("✦", "Aehtra battuta", "Hai sconfitto il mazzo costruito da Aehtra.") }
        else if weather != .sole { pick = (Meteo.emoji(weather), "Vittoria con \(Meteo.name(weather).lowercased())", Meteo.rule(weather)) }
        guard let p = pick else { return nil }
        // niente doppioni nello stesso giorno
        if stickers.contains(where: { $0.date == Day.today && $0.title == p.1 }) { return nil }
        let s = Sticker(id: UUID().uuidString, date: Day.today, emoji: p.0, title: p.1, desc: p.2)
        stickers = stickers + [s]
        // Aehtra le dà un titolo da prima pagina
        Aehtra.ask("figurina", dati: ["evento": p.1, "dettagli": p.2, "data": Day.today]) { j in
            guard let t = j?["titolo"] as? String, !t.isEmpty else { return }
            var all = stickers
            if let k = all.firstIndex(where: { $0.id == s.id }) {
                all[k].title = String(t.prefix(40))
                if let d = j?["didascalia"] as? String, !d.isEmpty { all[k].desc = String(d.prefix(100)) }
                stickers = all
            }
        }
        return s
    }
}
