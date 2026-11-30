import Foundation
import CoreGraphics

/// Livelli delle carte da 1 a 10: copie + conchiglie per salire, +10% vita e danni a ogni livello
enum Levels {
    static let maxLevel = 10
    /// copie necessarie per passare dal livello N al N+1 (indice N-1)
    static let copiesNeeded = [2, 3, 5, 8, 12, 18, 25, 35, 50]
    /// conchiglie necessarie per passare dal livello N al N+1
    static let coinsNeeded = [5, 10, 20, 40, 80, 150, 250, 400, 600]

    static func level(_ id: String) -> Int {
        let d = UserDefaults.standard.dictionary(forKey: "card_levels") as? [String: Int] ?? [:]
        return min(maxLevel, max(1, d[id] ?? 1))
    }
    static func copies(_ id: String) -> Int {
        let d = UserDefaults.standard.dictionary(forKey: "card_copies") as? [String: Int] ?? [:]
        return d[id] ?? 0
    }
    static func setLevel(_ id: String, _ v: Int) {
        var d = UserDefaults.standard.dictionary(forKey: "card_levels") as? [String: Int] ?? [:]
        d[id] = v
        UserDefaults.standard.set(d, forKey: "card_levels")
    }
    static func addCopies(_ id: String, _ n: Int) {
        var d = UserDefaults.standard.dictionary(forKey: "card_copies") as? [String: Int] ?? [:]
        d[id] = max(0, (d[id] ?? 0) + n)
        UserDefaults.standard.set(d, forKey: "card_copies")
    }

    static func multiplier(_ level: Int) -> CGFloat {
        return pow(1.1, CGFloat(min(maxLevel, max(1, level)) - 1))
    }
    static func apply(_ c: CardDef, level: Int) -> CardDef {
        let m = multiplier(level)
        if m == 1 { return c }
        var a = c
        a.hp *= m
        a.dmg *= m
        a.deathDmg *= m
        return a
    }

    /// Cosa serve per il prossimo livello (nil se già al massimo)
    static func nextCost(_ id: String) -> (copies: Int, coins: Int)? {
        let l = level(id)
        guard l < maxLevel else { return nil }
        return (copiesNeeded[l - 1], coinsNeeded[l - 1])
    }
    static func canUpgrade(_ id: String) -> Bool {
        guard let c = nextCost(id) else { return false }
        return copies(id) >= c.copies && Missions.coins >= c.coins
    }
    @discardableResult
    static func upgrade(_ id: String) -> Bool {
        guard let c = nextCost(id), copies(id) >= c.copies, Missions.coins >= c.coins else { return false }
        addCopies(id, -c.copies)
        Missions.coins -= c.coins
        setLevel(id, level(id) + 1)
        return true
    }

    /// Migliora da sola le carte che hanno copie e conchiglie sufficienti, prima quelle del mazzo.
    /// Restituisce le carte salite di livello con il nuovo livello.
    @discardableResult
    static func autoUpgrade() -> [(id: String, level: Int)] {
        var done: [String: Int] = [:]
        let deck = Profile.deck
        let order = deck + Cards.all.map { $0.id }.filter { !deck.contains($0) }
        var again = true
        var guardSteps = 0
        while again && guardSteps < 200 {
            again = false
            guardSteps += 1
            for id in order where canUpgrade(id) {
                if upgrade(id) { done[id] = level(id); again = true; break }
            }
        }
        return order.compactMap { id in done[id].map { (id: id, level: $0) } }
    }
    static func upgradeText(_ ups: [(id: String, level: Int)]) -> String {
        return ups.prefix(4).map { "\(Cards.byId($0.id)?.name ?? $0.id) liv \($0.level)" }.joined(separator: " · ") + (ups.count > 4 ? " e altre \(ups.count - 4)" : "")
    }

    /// Livello medio del mazzo (usato anche per l'avversario, così la sfida resta equa)
    static func deckLevel(_ deck: [String]) -> Int {
        guard !deck.isEmpty else { return 1 }
        let s = deck.reduce(0) { $0 + level($1) }
        return max(1, Int((Double(s) / Double(deck.count)).rounded()))
    }

    /// Carte vinte a fine partita: soprattutto quelle del tuo mazzo, a volte altre della collezione
    static func reward(won: Bool, deck: [String]) -> [(id: String, n: Int)] {
        let total = won ? 8 : 3
        var got: [String: Int] = [:]
        let all = Cards.all.map { $0.id }
        for _ in 0..<total {
            let pool = (Double.random(in: 0..<1) < 0.85 && !deck.isEmpty) ? deck : all
            if let id = pool.randomElement() { got[id, default: 0] += 1 }
        }
        for (id, n) in got { addCopies(id, n) }
        return got.map { ($0.key, $0.value) }.sorted { $0.n > $1.n }
    }
}
