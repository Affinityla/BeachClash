import Foundation

// MARK: - Bauli a tempo

struct ChestType {
    let name: String
    let hours: Double
    let copies: Int
    let coins: ClosedRange<Int>
    let icon: String
}

enum Chests {
    static let types: [ChestType] = [
        ChestType(name: "Secchiello", hours: 0.25, copies: 5, coins: 12...25, icon: "🪣"),
        ChestType(name: "Borsa da spiaggia", hours: 0.75, copies: 12, coins: 30...50, icon: "👜"),
        ChestType(name: "Forziere del pirata", hours: 2, copies: 28, coins: 80...120, icon: "🧰"),
        ChestType(name: "Scrigno di Nettuno", hours: 6, copies: 60, coins: 200...300, icon: "🔱")
    ]
    static let slotCount = 4

    /// Ogni posto: tipo e istante in cui si apre (0 = chiuso, non ancora avviato)
    struct Slot { var type: Int; var unlockAt: Double }

    static var slots: [Slot?] {
        get {
            let raw = UserDefaults.standard.array(forKey: "chest_slots") as? [[Double]] ?? []
            var out: [Slot?] = Array(repeating: nil, count: slotCount)
            for (i, r) in raw.prefix(slotCount).enumerated() where r.count == 2 && r[0] >= 0 {
                out[i] = Slot(type: Int(r[0]), unlockAt: r[1])
            }
            return out
        }
        set {
            UserDefaults.standard.set(newValue.map { s -> [Double] in s.map { [Double($0.type), $0.unlockAt] } ?? [-1, 0] }, forKey: "chest_slots")
        }
    }
    static var wonCount: Int {
        get { return UserDefaults.standard.integer(forKey: "chest_won_count") }
        set { UserDefaults.standard.set(newValue, forKey: "chest_won_count") }
    }

    /// Ciclo dei bauli come nei giochi del genere: per lo più piccoli, ogni tanto un forziere, raramente uno scrigno
    static func nextType() -> Int {
        let n = wonCount
        if n > 0 && n % 30 == 0 { return 3 }
        if n > 0 && n % 7 == 0 { return 2 }
        return n % 3 == 2 ? 1 : 0
    }

    /// Dopo una vittoria: mette un baule in un posto libero. nil se i posti sono pieni
    static func award() -> Int? {
        var s = slots
        guard let free = s.firstIndex(where: { $0 == nil }) else { return nil }
        wonCount += 1
        let t = nextType()
        s[free] = Slot(type: t, unlockAt: 0)
        slots = s
        return t
    }

    static var unlocking: Int? {
        return slots.firstIndex { s in
            guard let s = s else { return false }
            return s.unlockAt > 0 && s.unlockAt > Date().timeIntervalSince1970
        }
    }
    static func isReady(_ i: Int) -> Bool {
        guard let s = slots[i] else { return false }
        return s.unlockAt > 0 && s.unlockAt <= Date().timeIntervalSince1970
    }
    static func remaining(_ i: Int) -> Double {
        guard let s = slots[i] else { return 0 }
        if s.unlockAt == 0 { return types[s.type].hours * 3600 }
        return max(0, s.unlockAt - Date().timeIntervalSince1970)
    }
    static func startUnlock(_ i: Int) -> Bool {
        guard unlocking == nil, var s = slots[i], s.unlockAt == 0 else { return false }
        s.unlockAt = Date().timeIntervalSince1970 + types[s.type].hours * 3600
        var all = slots; all[i] = s; slots = all
        return true
    }
    /// Costo in conchiglie per aprirlo subito
    static func rushCost(_ i: Int) -> Int {
        let h = remaining(i) / 3600
        return max(5, Int(ceil(h * 6)))
    }
    static func remainingText(_ i: Int) -> String {
        let r = Int(remaining(i))
        let h = r / 3600, m = (r % 3600) / 60
        return h > 0 ? "\(h)h \(m)m" : "\(max(1, m))m"
    }

    /// Apre il baule: restituisce le carte vinte e le conchiglie
    static func open(type t: Int) -> (cards: [(id: String, n: Int)], coins: Int) {
        let ct = types[t]
        let deck = Profile.deck
        let all = Cards.all.filter { !$0.isSpell || true }.map { $0.id }
        var got: [String: Int] = [:]
        // carte in 2-5 pacchetti, metà circa dal mazzo
        let packs = min(5, 2 + t)
        var left = ct.copies
        for p in 0..<packs {
            let n = p == packs - 1 ? left : max(1, left / (packs - p) + Int.random(in: -1...1))
            left -= n
            let pool = (Double.random(in: 0..<1) < 0.75 && !deck.isEmpty) ? deck : all
            if let id = pool.randomElement() { got[id, default: 0] += max(1, n) }
            if left <= 0 { break }
        }
        // scrigno: una leggendaria garantita
        if t == 3, let leg = Cards.all.filter({ $0.rarity == 3 }).randomElement() { got[leg.id, default: 0] += 2 }
        for (id, n) in got { Levels.addCopies(id, n) }
        let coins = Int.random(in: ct.coins)
        Missions.coins += coins
        return (got.map { ($0.key, $0.value) }.sorted { $0.n > $1.n }, coins)
    }
    static func openSlot(_ i: Int) -> (type: Int, cards: [(id: String, n: Int)], coins: Int)? {
        guard let s = slots[i] else { return nil }
        var all = slots; all[i] = nil; slots = all
        let r = open(type: s.type)
        return (s.type, r.cards, r.coins)
    }
}

// MARK: - Negozio

struct ShopOffer {
    let cardId: String
    let copies: Int
    let price: Int
}

enum Shop {
    static func todayKey() -> String { return Missions.todayKey() }
    static let copyPrice = [3, 8, 25, 60]       // conchiglie per copia, per rarità
    static let copiesPerOffer = [6, 4, 2, 1]
    static let chestPrices = [(1, 70), (2, 180), (3, 450)]   // (tipo baule, prezzo)

    /// 3 offerte del giorno: carte del mazzo vicine al miglioramento + una a sorpresa
    static var offers: [ShopOffer] {
        let key = "shop_offers_" + todayKey()
        if let saved = UserDefaults.standard.array(forKey: key) as? [String], saved.count == 3 {
            return saved.compactMap { make($0) }
        }
        var picks: [String] = []
        let deck = Profile.deck.filter { Levels.nextCost($0) != nil }
        let nearest = deck.sorted { a, b in
            let ca = Levels.nextCost(a)!.copies - Levels.copies(a), cb = Levels.nextCost(b)!.copies - Levels.copies(b)
            return ca < cb
        }
        picks.append(contentsOf: nearest.prefix(2))
        let others = Cards.all.map { $0.id }.filter { !picks.contains($0) }
        while picks.count < 3, let r = others.randomElement() { if !picks.contains(r) { picks.append(r) } }
        UserDefaults.standard.set(picks, forKey: key)
        return picks.compactMap { make($0) }
    }
    static func make(_ id: String) -> ShopOffer? {
        guard let c = Cards.byId(id) else { return nil }
        let n = copiesPerOffer[c.rarity]
        return ShopOffer(cardId: id, copies: n, price: n * copyPrice[c.rarity])
    }
    static func bought(_ i: Int) -> Bool {
        return UserDefaults.standard.bool(forKey: "shop_bought_\(todayKey())_\(i)")
    }
    static func buy(_ i: Int) -> Bool {
        let list = offers
        guard i < list.count, !bought(i), Missions.coins >= list[i].price else { return false }
        Missions.coins -= list[i].price
        Levels.addCopies(list[i].cardId, list[i].copies)
        UserDefaults.standard.set(true, forKey: "shop_bought_\(todayKey())_\(i)")
        return true
    }
    static var giftClaimed: Bool {
        return UserDefaults.standard.bool(forKey: "shop_gift_" + todayKey())
    }
    /// Regalo gratuito del giorno: un giorno conchiglie, un giorno copie
    static func claimGift() -> String? {
        guard !giftClaimed else { return nil }
        UserDefaults.standard.set(true, forKey: "shop_gift_" + todayKey())
        let day = Int(Date().timeIntervalSince1970 / 86400)
        if day % 2 == 0 {
            Missions.coins += 25
            return "+25 🐚"
        }
        let id = Profile.deck.randomElement() ?? "granchi"
        Levels.addCopies(id, 3)
        return "+3 \(Cards.byId(id)?.name ?? id)"
    }
}

// MARK: - Strada dei trofei

struct RoadReward {
    let trophies: Int
    let coins: Int
    let chest: Int?       // tipo di baule
    let copies: Int       // copie casuali del mazzo
    var text: String {
        var parts: [String] = []
        if coins > 0 { parts.append("\(coins) 🐚") }
        if let c = chest { parts.append(Chests.types[c].icon + " " + Chests.types[c].name) }
        if copies > 0 { parts.append("\(copies) copie") }
        return parts.joined(separator: " + ")
    }
}

enum TrophyRoad {
    static let rewards: [RoadReward] = {
        var r: [RoadReward] = []
        var t = 50
        var k = 0
        while t <= 3200 {
            let isArena = Profile.arenas.contains { $0.trophies == t }
            let chest: Int? = isArena ? 2 : (k % 4 == 3 ? 1 : (k % 2 == 1 ? 0 : nil))
            let coins = isArena ? 150 : (k % 2 == 0 ? 20 + t / 40 : 0)
            let copies = k % 3 == 2 ? 6 + t / 200 : 0
            r.append(RoadReward(trophies: t, coins: coins, chest: chest, copies: copies))
            t += t < 1000 ? 50 : 100
            k += 1
        }
        // le soglie delle arene sono sempre incluse
        for a in Profile.arenas where a.trophies > 0 && !r.contains(where: { $0.trophies == a.trophies }) {
            r.append(RoadReward(trophies: a.trophies, coins: 150, chest: 2, copies: 0))
        }
        return r.sorted { $0.trophies < $1.trophies }
    }()
    static var claimed: Set<Int> {
        get { return Set(UserDefaults.standard.array(forKey: "road_claimed") as? [Int] ?? []) }
        set { UserDefaults.standard.set(Array(newValue), forKey: "road_claimed") }
    }
    static var claimable: [RoadReward] {
        let t = Profile.trophies
        let c = claimed
        return rewards.filter { $0.trophies <= t && !c.contains($0.trophies) }
    }
    /// Riscatta un premio: restituisce il testo e, se c'è un baule, il suo contenuto
    static func claim(_ r: RoadReward) -> (text: String, opened: (cards: [(id: String, n: Int)], coins: Int)?)? {
        guard r.trophies <= Profile.trophies, !claimed.contains(r.trophies) else { return nil }
        var c = claimed; c.insert(r.trophies); claimed = c
        Missions.coins += r.coins
        if r.copies > 0, let id = Profile.deck.randomElement() { Levels.addCopies(id, r.copies) }
        var opened: (cards: [(id: String, n: Int)], coins: Int)?
        if let t = r.chest { opened = Chests.open(type: t) }
        return (r.text, opened)
    }
}
