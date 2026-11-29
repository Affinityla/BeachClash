import Foundation
import UIKit

// Missioni giornaliere scelte dall'IA in base a come giochi
struct Mission: Codable {
    var id: String
    var text: String
    var kind: String        // win, towers, deploy, spells, card
    var card: String
    var target: Int
    var progress: Int
    var reward: Int
    var claimed: Bool
    var done: Bool { return progress >= target }
}

struct MatchReport {
    var won: Bool
    var towers: Int
    var deployed: Int
    var spells: Int
    var plays: [String: Int]
}

enum Missions {
    static let skins: [(name: String, color: UIColor, price: Int)] = [
        ("Classico", UIColor(red: 0.10, green: 0.62, blue: 0.80, alpha: 1), 0),
        ("Tropicale", UIColor(red: 0.15, green: 0.75, blue: 0.40, alpha: 1), 150),
        ("Tramonto", UIColor(red: 1.00, green: 0.55, blue: 0.20, alpha: 1), 250),
        ("Notte", UIColor(red: 0.35, green: 0.30, blue: 0.75, alpha: 1), 350),
        ("Oro", UIColor(red: 0.95, green: 0.75, blue: 0.15, alpha: 1), 600)
    ]

    static var coins: Int {
        get { return UserDefaults.standard.integer(forKey: "coins") }
        set { UserDefaults.standard.set(max(0, newValue), forKey: "coins") }
    }
    static var ownedSkins: [Int] {
        get { return (UserDefaults.standard.array(forKey: "skins_owned") as? [Int]) ?? [0] }
        set { UserDefaults.standard.set(newValue, forKey: "skins_owned") }
    }
    static var skin: Int {
        get { return UserDefaults.standard.integer(forKey: "skin") }
        set { UserDefaults.standard.set(newValue, forKey: "skin") }
    }
    static var skinColor: UIColor { return skins[min(max(skin, 0), skins.count - 1)].color }

    static var cardUse: [String: Int] {
        get { return UserDefaults.standard.dictionary(forKey: "card_use") as? [String: Int] ?? [:] }
        set { UserDefaults.standard.set(newValue, forKey: "card_use") }
    }
    static var recentResults: [Bool] {
        get { return UserDefaults.standard.array(forKey: "recent_results") as? [Bool] ?? [] }
        set { UserDefaults.standard.set(Array(newValue.suffix(10)), forKey: "recent_results") }
    }

    static func todayKey() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    static var current: [Mission] {
        get {
            if UserDefaults.standard.string(forKey: "missions_day") != todayKey() {
                let fresh = generate()
                save(fresh)
                return fresh
            }
            guard let data = UserDefaults.standard.data(forKey: "missions"),
                  let list = try? JSONDecoder().decode([Mission].self, from: data) else {
                let fresh = generate()
                save(fresh)
                return fresh
            }
            return list
        }
        set { save(newValue) }
    }

    static func save(_ list: [Mission]) {
        if let data = try? JSONEncoder().encode(list) {
            UserDefaults.standard.set(data, forKey: "missions")
            UserDefaults.standard.set(todayKey(), forKey: "missions_day")
        }
    }

    /// L'IA sceglie le missioni guardando il tuo stile di gioco
    static func generate() -> [Mission] {
        var list: [Mission] = []
        let recent = recentResults
        let losing = recent.suffix(5).filter { !$0 }.count >= 3
        // 1) vittorie, più facili se stai perdendo spesso
        list.append(Mission(id: "win", text: losing ? "Vinci 1 partita" : "Vinci 2 partite", kind: "win", card: "",
                            target: losing ? 1 : 2, progress: 0, reward: losing ? 60 : 100, claimed: false))
        // 2) la carta del tuo mazzo che usi di meno: ti spinge a variare
        let deck = Profile.deck
        let use = cardUse
        if let least = deck.min(by: { (use[$0] ?? 0) < (use[$1] ?? 0) }), let c = Cards.byId(least) {
            list.append(Mission(id: "card", text: "Gioca \(c.name) 4 volte", kind: "card", card: least,
                                target: 4, progress: 0, reward: 80, claimed: false))
        }
        // 3) in base a cosa trascuri: incantesimi o attacco alle torri
        let spellUse = use.filter { Cards.byId($0.key)?.isSpell ?? false }.values.reduce(0, +)
        let total = max(1, use.values.reduce(0, +))
        if Double(spellUse) / Double(total) < 0.15 {
            list.append(Mission(id: "spells", text: "Usa 6 incantesimi", kind: "spells", card: "", target: 6, progress: 0, reward: 70, claimed: false))
        } else if losing {
            list.append(Mission(id: "deploy", text: "Schiera 30 truppe", kind: "deploy", card: "", target: 30, progress: 0, reward: 60, claimed: false))
        } else {
            list.append(Mission(id: "towers", text: "Abbatti 4 torrette", kind: "towers", card: "", target: 4, progress: 0, reward: 90, claimed: false))
        }
        return list
    }

    static func report(_ r: MatchReport) {
        var use = cardUse
        for (id, n) in r.plays { use[id, default: 0] += n }
        cardUse = use
        recentResults = recentResults + [r.won]
        var list = current
        for i in list.indices where !list[i].claimed {
            switch list[i].kind {
            case "win": if r.won { list[i].progress += 1 }
            case "towers": list[i].progress += r.towers
            case "deploy": list[i].progress += r.deployed
            case "spells": list[i].progress += r.spells
            case "card": list[i].progress += r.plays[list[i].card] ?? 0
            default: break
            }
            list[i].progress = min(list[i].progress, list[i].target)
        }
        current = list
    }

    static func claim(_ index: Int) -> Int {
        var list = current
        guard index < list.count, list[index].done, !list[index].claimed else { return 0 }
        list[index].claimed = true
        current = list
        coins += list[index].reward
        return list[index].reward
    }
}

// Eroi: carte con un'abilità da attivare in partita (una volta per eroe in campo)
enum Heroes {
    static let abilities: [String: (name: String, cost: Int, desc: String)] = [
        "bagnino": ("Fischio d'allarme", 2, "Stordisce tutti i nemici vicini per 1,5 s"),
        "nonna": ("Ombrellata", 2, "Colpo ad area che respinge i nemici"),
        "squalo": ("Frenesia", 2, "Attacca il doppio più veloce per 5 s"),
        "sirena": ("Canto curativo", 3, "Cura molto tutti gli alleati vicini"),
        "re": ("Chiamata a raccolta", 3, "Arrivano subito 2 Bagnini")
    ]
}
