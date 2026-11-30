import Foundation
import UIKit

// MARK: - Stile del giocatore (per il bot che impara)

enum Style {
    private static let key = "player_style"
    /// [sinistra, destra, attacco, difesa, partite, resa, secondiTotali, primoSchieramentoTotale]
    static var raw: [Double] {
        get { return (UserDefaults.standard.array(forKey: key) as? [Double]) ?? [0, 0, 0, 0, 0, 0, 0, 0] }
        set { UserDefaults.standard.set(newValue, forKey: key) }
    }

    static func record(left: Int, right: Int, attack: Int, defense: Int, surrendered: Bool, seconds: Double, firstDeploy: Double) {
        var r = raw
        while r.count < 8 { r.append(0) }
        r[0] += Double(left); r[1] += Double(right); r[2] += Double(attack); r[3] += Double(defense)
        r[4] += 1; r[5] += surrendered ? 1 : 0; r[6] += seconds; r[7] += firstDeploy
        raw = r
    }

    static var games: Int { return Int(raw[4]) }
    static var prefersLeft: Bool { return raw[0] >= raw[1] }
    /// 0 = molto difensivo, 1 = molto aggressivo
    static var aggression: Double {
        let a = raw[2], d = raw[3]
        return (a + d) > 0 ? a / (a + d) : 0.5
    }
    static func favoriteCards(_ n: Int) -> [String] {
        return Missions.cardUse.sorted { $0.value > $1.value }.prefix(n).map { $0.key }
    }
}

// MARK: - Profilo del bot (calcolato in locale o scritto da Aehtra)

struct BotProfile: Codable {
    var attackLeft: Bool
    var aggression: Double      // soglia di spinta: più alto = attacca prima
    var counters: [String]
    var note: String
    var byAehtra: Bool
}

enum BotBrain {
    static var profile: BotProfile? {
        get {
            guard let d = UserDefaults.standard.data(forKey: "bot_profile") else { return nil }
            return try? JSONDecoder().decode(BotProfile.self, from: d)
        }
        set {
            if let p = newValue, let d = try? JSONEncoder().encode(p) { UserDefaults.standard.set(d, forKey: "bot_profile") }
        }
    }

    /// Profilo locale: attacca dove difendi meno, adatta l'aggressività e porta le contromisure alle tue carte preferite
    static func localProfile() -> BotProfile {
        let fav = Style.favoriteCards(3).compactMap { Cards.byId($0) }
        var counters: [String] = []
        if fav.contains(where: { $0.flying }) { counters += ["scimmia", "pescatore"] }
        if fav.contains(where: { $0.count >= 3 }) { counters += ["pallone", "pallavolista"] }
        if fav.contains(where: { $0.hp * CGFloat($0.count) >= 900 }) { counters += ["granchi", "zanzare", "medusa"] }
        if fav.contains(where: { $0.buildingsOnly }) { counters += ["castello", "fenicottero"] }
        if counters.isEmpty { counters = ["bagnino", "pallone"] }
        let aggr = Style.aggression
        let note = Style.games < 2 ? "" : (aggr > 0.6 ? "Il bot ha notato che attacchi molto: difenderà e contrattaccherà."
                                          : aggr < 0.4 ? "Il bot ha notato che giochi in difesa: spingerà più spesso."
                                          : "Il bot ha studiato le tue carte preferite.")
        return BotProfile(attackLeft: !Style.prefersLeft, aggression: aggr < 0.4 ? 0.8 : (aggr > 0.6 ? 0.3 : 0.5),
                          counters: Array(Set(counters)), note: note, byAehtra: false)
    }

    static var current: BotProfile {
        if let p = profile, p.byAehtra { return p }
        return localProfile()
    }

    static func askAehtra() {
        guard Aehtra.online, Style.games >= 2 else { return }
        let dati: [String: Any] = [
            "partite": Style.games,
            "schieramenti_corsia_sinistra": Int(Style.raw[0]), "schieramenti_corsia_destra": Int(Style.raw[1]),
            "giocate_in_attacco": Int(Style.raw[2]), "giocate_in_difesa": Int(Style.raw[3]),
            "carte_preferite": Style.favoriteCards(5).compactMap { Cards.byId($0)?.name },
            "carteDisponibili": Cards.all.map { ["id": $0.id, "nome": $0.name] }
        ]
        Aehtra.ask("profilo", dati: dati) { j in
            guard let j = j else { return }
            let lane = (j["corsia_da_attaccare"] as? String ?? "").lowercased()
            let aggr = (j["aggressivita"] as? Double) ?? 0.5
            let counters = ((j["carte_counter"] as? [String]) ?? []).filter { Cards.byId($0) != nil }
            profile = BotProfile(attackLeft: lane.contains("sinistr"), aggression: max(0, min(1, aggr)),
                                 counters: Array(counters.prefix(4)), note: String(((j["frase"] as? String) ?? "Aehtra ha studiato il tuo stile.").prefix(80)),
                                 byAehtra: true)
        }
    }
}

// MARK: - Battute dei personaggi

enum Lines {
    static let base: [String: [String]] = [
        "granchi": ["Chele in posizione!", "Di lato, marsch!"], "pallone": ["Palla!"], "bagnino": ["Fuori dall'acqua!", "Fiiii!"],
        "scimmia": ["Cocco in arrivo!", "Uh uh!"], "gabbiani": ["Cra cra!", "Patatine?!"], "fenicottero": ["Sono gonfiabile ma fiero"],
        "animatore": ["Tutti a ballare!", "Braccia in alto!"], "castello": ["Nessuno passa!"], "surfista": ["Che onda, fratello!", "Si surfa!"],
        "nonna": ["Ai miei tempi...", "Mettiti la crema!"], "pedalo": ["Pedalare, pedalare!"], "pescatore": ["Ha abboccato!", "Silenzio, pesco"],
        "moto": ["Brum brum!", "Largo!"], "onda": ["Splash!"], "medusa": ["..."], "carretto": ["Gelati freschi!"],
        "squalo": ["Ho fame...", "Pinna in vista!"], "crema": ["Protezione 50!"], "tromba": ["Si alza il vento!"],
        "temporale": ["Tuoni e fulmini!"], "re": ["Inchinatevi al Re!", "Il lido è mio!"], "polpo": ["Otto braccia, otto schiaffi!"],
        "paguro": ["Casa mia, regole mie"], "pistola": ["Spruzzo!"], "zanzare": ["Bzzzz!"], "secchiata": ["Acqua gelata!"],
        "racchettoni": ["Tic! Toc!", "Palleggio!"], "vongole": ["Clac clac!"], "pallavolista": ["Schiacciata!"],
        "cabina": ["Cambio turno!"], "aquilone": ["Vola alto!"], "bodybuilder": ["Guardate questi muscoli!", "Un'altra serie!"],
        "cuoco": ["La grigliata è pronta!"], "sub": ["Immersione!"], "barbecue": ["Sfrigola!"], "granita": ["Brrr!"],
        "fuochi": ["Buon Ferragosto!"], "delfino": ["Iiih iiih!"], "retata": ["Rete piena!"], "sirena": ["Ascoltate il mio canto"],
        "balena": ["Fate largo..."], "dj": ["Alziamo il volume!"], "anguria": ["Rotolaaa!"], "bagnanti": ["Che acqua fresca!"],
        "tartaruga": ["Piano piano..."], "riccio": ["..."], "pellicano": ["Ho il becco pieno"], "fotografo": ["Sorridete!", "Click!"],
        "granchione": ["Chi è il più grande?"], "cocktail": ["Salute!"], "faro": ["Vi vedo tutti"], "maremoto": ["Tutti a riva!"],
        "stelle": ["Brilliamo insieme!"], "foca": ["Arf arf!"], "ciclista": ["Din din, largo!"], "bagnina": ["Tutti fuori dall'acqua!"],
        "gelataio": ["Gelato al gusto sconfitta!"], "cavalluccio": ["Blub blub!"], "aragosta": ["Chele affilate!"],
        "pirata": ["All'arrembaggio!", "Arrr!"], "capitano": ["Fuoco ai cannoni!"], "orca": ["Il mare è mio."]
    ]

    static var fromAehtra: [String: [String]] {
        get { return UserDefaults.standard.dictionary(forKey: "lines_aehtra") as? [String: [String]] ?? [:] }
        set { UserDefaults.standard.set(newValue, forKey: "lines_aehtra") }
    }

    static func line(for id: String) -> String? {
        let all = (fromAehtra[id] ?? []) + (base[id] ?? [])
        if all.isEmpty, let b = Cards.byId(id)?.base, !b.isEmpty { return line(for: b) }
        return all.randomElement()
    }

    /// Aehtra scrive nuove battute (una volta al giorno, poi restano salvate anche a lei spenta)
    static func refresh() {
        guard Aehtra.online, UserDefaults.standard.string(forKey: "lines_day") != Missions.todayKey() else { return }
        UserDefaults.standard.set(Missions.todayKey(), forKey: "lines_day")
        let pick = Cards.all.shuffled().prefix(14)
        let dati: [String: Any] = ["carte": pick.map { ["id": $0.id, "nome": $0.name, "descrizione": $0.desc] }]
        Aehtra.ask("battute", dati: dati) { j in
            guard let list = j?["battute"] as? [String: Any] else { return }
            var cur = fromAehtra
            for (id, v) in list where Cards.byId(id) != nil {
                let arr = ((v as? [String]) ?? [v as? String].compactMap { $0 }).map { String($0.prefix(34)) }.filter { !$0.isEmpty }
                if !arr.isEmpty { cur[id] = Array(arr.prefix(3)) }
            }
            fromAehtra = cur
        }
    }
}

// MARK: - Voto del mazzo

struct DeckVerdict {
    var score: Double
    var comment: String
    var remove: String?
    var add: String?
    var reason: String
    var byAehtra: Bool
}

enum DeckAdvisor {
    static func evaluate(_ ids: [String]) -> DeckVerdict {
        let cards = ids.compactMap { Cards.byId($0) }
        let avg = Double(cards.map { $0.cost }.reduce(0, +)) / Double(max(1, cards.count))
        let antiAir = cards.contains { $0.hitsAir && !$0.isSpell }
        let spell = cards.contains { $0.isSpell }
        let tank = cards.contains { !$0.isSpell && !$0.isBuilding && $0.hp * CGFloat($0.count) >= 900 }
        let cheap = cards.filter { $0.cost <= 2 }.count
        let win = cards.contains { $0.buildingsOnly }
        var score = 10.0
        var issues: [(String, [String])] = []
        if !antiAir { score -= 2; issues.append(("Non hai difese contro chi vola", ["scimmia", "pistola", "pescatore", "gabbiani"])) }
        if !spell { score -= 1.5; issues.append(("Manca un incantesimo", ["pallone", "onda", "secchiata", "granita"])) }
        if !tank { score -= 1.5; issues.append(("Manca una truppa resistente", ["nonna", "tartaruga", "bodybuilder", "pedalo"])) }
        if !win { score -= 1; issues.append(("Manca una carta che punti dritta alle torri", ["surfista", "moto", "delfino", "nonna"])) }
        if cheap == 0 { score -= 1; issues.append(("Nessuna carta economica per rispondere in fretta", ["paguro", "granchi", "vongole", "pistola"])) }
        if avg > 4.5 { score -= 1.5; issues.append(("Il mazzo è troppo costoso", ["paguro", "granchi", "pistola", "secchiata"])) }
        if avg < 2.8 { score -= 1; issues.append(("Il mazzo è troppo leggero", ["bodybuilder", "squalo", "nonna"])) }
        score = max(1, min(10, score))
        guard let first = issues.first else {
            return DeckVerdict(score: score, comment: "Mazzo equilibrato: costo medio \(String(format: "%.1f", avg)), difese e attacco ci sono.",
                               remove: nil, add: nil, reason: "", byAehtra: false)
        }
        let add = first.1.first { !ids.contains($0) }
        // togli la carta più costosa che non copre un ruolo chiave
        let removable = cards.filter { c in
            !(c.hitsAir && !antiAirCount(cards, excluding: c)) && !(c.isSpell && cards.filter { $0.isSpell }.count == 1)
        }.sorted { $0.cost > $1.cost }
        let remove = (avg < 2.8 ? removable.last : removable.first)?.id
        return DeckVerdict(score: score, comment: first.0 + ".", remove: remove, add: add,
                           reason: add.flatMap { Cards.byId($0)?.desc } ?? "", byAehtra: false)
    }

    private static func antiAirCount(_ cards: [CardDef], excluding c: CardDef) -> Bool {
        return cards.contains { $0.id != c.id && $0.hitsAir && !$0.isSpell }
    }

    /// Mazzo completo costruito in locale: prova tante combinazioni e tiene la migliore,
    /// preferendo le carte di livello più alto e quelle che usi di più.
    static func buildLocal() -> [String] {
        let all = Cards.all
        let use = Missions.cardUse
        func weight(_ c: CardDef) -> Double { return Double(Levels.level(c.id)) * 1.5 + Double(min(20, use[c.id] ?? 0)) * 0.15 + Double.random(in: 0..<2) }
        func pick(_ pool: [CardDef], _ taken: [String]) -> CardDef? {
            return pool.filter { !taken.contains($0.id) }.max { weight($0) < weight($1) }
        }
        var best: [String] = Profile.deck, bestScore = -1.0
        for _ in 0..<40 {
            var d: [String] = []
            let roles: [[CardDef]] = [
                all.filter { !$0.isSpell && !$0.isBuilding && $0.hp * CGFloat($0.count) >= 900 },          // truppa resistente
                all.filter { $0.buildingsOnly },                                                               // punta alle torri
                all.filter { $0.hitsAir && !$0.isSpell },                                                      // difesa aerea
                all.filter { $0.isSpell && $0.cost <= 3 },                                                     // magia leggera
                all.filter { $0.isSpell && $0.cost >= 4 },                                                     // magia pesante
                all.filter { $0.cost <= 2 && !$0.isSpell },                                                    // carta economica
                all.filter { $0.cost <= 3 && !$0.isSpell },
                all.filter { !$0.isSpell }]
            for pool in roles { if let c = pick(pool, d) { d.append(c.id) } }
            while d.count < 8, let c = pick(all, d) { d.append(c.id) }
            let v = evaluate(d)
            let avg = Double(d.compactMap { Cards.byId($0)?.cost }.reduce(0, +)) / 8
            let s = v.score - (avg > 4.2 ? 1 : 0) - (avg < 3 ? 1 : 0) + Double(d.reduce(0) { $0 + Levels.level($1) }) * 0.02
            if s > bestScore { bestScore = s; best = d }
        }
        return best
    }

    /// Aehtra costruisce un mazzo completo per te (con nome e strategia); se è spenta usa quello locale
    static func buildWithAehtra(done: @escaping (_ deck: [String], _ name: String, _ plan: String, _ byAehtra: Bool) -> Void) {
        let local = buildLocal()
        guard Aehtra.online else { done(local, "Mazzo del lido", "Costruito in base ai livelli delle tue carte e a quelle che usi di più.", false); return }
        let use = Missions.cardUse
        let dati: [String: Any] = [
            "carte": Cards.all.map { ["id": $0.id, "nome": $0.name, "costo": $0.cost, "livello": Levels.level($0.id), "volte_usata": use[$0.id] ?? 0,
                                      "vola": $0.flying, "colpisce_in_aria": $0.hitsAir, "magia": $0.isSpell, "punta_alle_torri": $0.buildingsOnly, "descrizione": $0.desc] },
            "mazzo_attuale": Profile.deck, "vittorie": Profile.wins, "sconfitte": Profile.losses, "arena": Profile.arenas[min(max(0, Profile.arenaIndex), Profile.arenas.count - 1)].name]
        Aehtra.ask("costruisci_mazzo", dati: dati) { j in
            var ids: [String] = []
            for id in (j?["mazzo"] as? [String]) ?? [] where Cards.byId(id) != nil && !ids.contains(id) && ids.count < 8 { ids.append(id) }
            guard ids.count >= 5 else { done(local, "Mazzo del lido", "Aehtra non ha risposto: l'ho costruito io con i tuoi livelli.", false); return }
            for id in local where ids.count < 8 && !ids.contains(id) { ids.append(id) }
            done(ids, (j?["nome"] as? String) ?? "Mazzo di Aehtra", (j?["strategia"] as? String) ?? "", true)
        }
    }

    static func askAehtra(_ ids: [String], done: @escaping (DeckVerdict?) -> Void) {
        let dati: [String: Any] = ["mazzo": ids.compactMap { c in Cards.byId(c).map { ["id": $0.id, "nome": $0.name, "costo": $0.cost, "descrizione": $0.desc] } },
                                   "carteDisponibili": Cards.all.filter { !ids.contains($0.id) }.map { ["id": $0.id, "nome": $0.name, "costo": $0.cost] }]
        Aehtra.ask("voto_mazzo", dati: dati) { j in
            guard let j = j else { done(nil); return }
            let voto = (j["voto"] as? Double) ?? 6
            let rem = (j["togli"] as? String).flatMap { ids.contains($0) ? $0 : nil }
            let add = (j["metti"] as? String).flatMap { Cards.byId($0) != nil && !ids.contains($0) ? $0 : nil }
            done(DeckVerdict(score: max(1, min(10, voto)), comment: String(((j["commento"] as? String) ?? "").prefix(140)),
                             remove: rem, add: add, reason: String(((j["motivo"] as? String) ?? "").prefix(120)), byAehtra: true))
        }
    }
}

// MARK: - Statistiche per Gazzetta e Rapporto

enum Chronicle {
    static var streak: Int {
        var n = 0
        for r in Missions.recentResults.reversed() { if r { n += 1 } else { break } }
        return n
    }
    static var bestTrophies: Int {
        get { return max(UserDefaults.standard.integer(forKey: "best_trophies"), Profile.trophies) }
        set { UserDefaults.standard.set(newValue, forKey: "best_trophies") }
    }

    static func localArticles() -> [(String, String)] {
        var out: [(String, String)] = []
        let fav = Style.favoriteCards(1).first.flatMap { Cards.byId($0) }
        if streak >= 2 {
            out.append(("\(streak) vittorie di fila!", "Il campione del lido non si ferma: \(streak) partite vinte consecutive. Gli avversari tremano sotto gli ombrelloni."))
        } else if Profile.losses > Profile.wins {
            out.append(("Tempo di riscossa", "Le ultime partite sono state dure, ma ogni grande campione è caduto prima di vincere. Il coach consiglia di provare un mazzo nuovo."))
        } else {
            out.append(("Il lido è in fermento", "Si gioca sotto il sole: \(Profile.wins) vittorie e \(Profile.losses) sconfitte in totale, con \(Profile.trophies) trofei in bacheca."))
        }
        if let f = fav {
            out.append(("La star della settimana: \(f.name)", "È la carta più giocata da Andrei. \(f.desc)"))
        }
        if let last = Balance.log.last {
            out.append(("Ultime dal bilanciamento", last + "."))
        }
        out.append(("Record", "Record di trofei: \(bestTrophies). Arena attuale: \(Profile.arenas[min(max(0, Profile.arenaIndex), Profile.arenas.count - 1)].name)."))
        return out
    }

    static var aehtraIssue: [(String, String)] {
        get {
            // un'edizione vecchia non vale più: il giorno dopo Aehtra ne scrive una nuova
            guard UserDefaults.standard.string(forKey: "gazzetta_aehtra_day") == Missions.todayKey(),
                  let arr = UserDefaults.standard.array(forKey: "gazzetta_aehtra") as? [[String]] else { return [] }
            return arr.compactMap { $0.count == 2 ? ($0[0], $0[1]) : nil }
        }
        set {
            UserDefaults.standard.set(newValue.map { [$0.0, $0.1] }, forKey: "gazzetta_aehtra")
            UserDefaults.standard.set(Missions.todayKey(), forKey: "gazzetta_aehtra_day")
        }
    }

    static func refreshGazzetta(done: @escaping (Bool) -> Void) {
        guard Aehtra.online, UserDefaults.standard.string(forKey: "gazzetta_day") != Missions.todayKey() else { done(false); return }
        UserDefaults.standard.set(Missions.todayKey(), forKey: "gazzetta_day")
        let dati: [String: Any] = ["vittorie": Profile.wins, "sconfitte": Profile.losses, "serie_vittorie": streak,
                                   "trofei": Profile.trophies, "record_trofei": bestTrophies, "arena": Profile.arenas[min(max(0, Profile.arenaIndex), Profile.arenas.count - 1)].name,
                                   "carte_preferite": Style.favoriteCards(3).compactMap { Cards.byId($0)?.name },
                                   "modifiche_bilanciamento": Array(Balance.log.suffix(4))]
        Aehtra.ask("gazzetta", dati: dati) { j in
            guard let arts = j?["articoli"] as? [[String: Any]] else {
                UserDefaults.standard.removeObject(forKey: "gazzetta_day")   // riprova alla prossima apertura
                done(false); return
            }
            let list = arts.prefix(4).compactMap { a -> (String, String)? in
                guard let t = a["titolo"] as? String, let x = a["testo"] as? String else { return nil }
                return (String(t.prefix(50)), String(x.prefix(260)))
            }
            if !list.isEmpty { aehtraIssue = list } else { UserDefaults.standard.removeObject(forKey: "gazzetta_day") }
            done(!list.isEmpty)
        }
    }

    /// Rapporto per il creatore: carte mai usate, tassi di vittoria, rese e durata delle partite
    static func localReport() -> [String] {
        var out: [String] = []
        let st = Balance.stats
        let use = Missions.cardUse
        let never = Cards.all.filter { (use[$0.id] ?? 0) == 0 && (st[$0.id]?[0] ?? 0) == 0 }
        out.append("Carte mai giocate da nessuno: \(never.count) su \(Cards.all.count)" + (never.isEmpty ? "." : " (" + never.prefix(5).map { $0.name }.joined(separator: ", ") + (never.count > 5 ? "…" : "") + ")."))
        let rated = st.compactMap { (id, v) -> (String, Double, Int)? in
            guard v[0] >= 3, let c = Cards.byId(id) else { return nil }
            return (c.name, v[1] / v[0] * 100, Int(v[0]))
        }
        if let best = rated.max(by: { $0.1 < $1.1 }) { out.append("Carta che vince di più: \(best.0) (\(Int(best.1))% su \(best.2) giocate).") }
        if let worst = rated.min(by: { $0.1 < $1.1 }) { out.append("Carta che vince di meno: \(worst.0) (\(Int(worst.1))%).") }
        let g = max(1, Style.raw[4])
        out.append("Partite registrate: \(Int(Style.raw[4])). Durata media: \(Int(Style.raw[6] / g)) s. Rese: \(Int(Style.raw[5])) (\(Int(Style.raw[5] / g * 100))%).")
        out.append("Primo schieramento in media dopo \(Int(Style.raw[7] / g)) s. Stile: \(Style.aggression > 0.6 ? "aggressivo" : Style.aggression < 0.4 ? "difensivo" : "equilibrato"), corsia preferita \(Style.prefersLeft ? "sinistra" : "destra").")
        out.append("Modifiche del bilanciatore finora: \(Balance.log.count).")
        return out
    }

    static func reportData() -> [String: Any] {
        return ["rapporto_locale": localReport(),
                "statistiche_carte": Balance.stats.map { ["id": $0.key, "giocate": Int($0.value[0]), "vittorie": Int($0.value[1])] },
                "uso_carte_giocatore": Missions.cardUse]
    }
}
