import SpriteKit
import UIKit

// Dimensioni logiche della scena (scalata per adattarsi allo schermo)
let W: CGFloat = 360
let H: CGFloat = 760
let arenaBottom: CGFloat = 120
let riverY: CGFloat = 440
let bridgeXs: [CGFloat] = [80, 280]

let teamColors: [UIColor] = [
    UIColor(red: 0.10, green: 0.62, blue: 0.80, alpha: 1),   // tu
    UIColor(red: 1.00, green: 0.36, blue: 0.31, alpha: 1)    // bot
]

let rarityColors: [UIColor] = [
    UIColor(red: 0.55, green: 0.70, blue: 0.85, alpha: 1),  // Comune
    UIColor(red: 1.00, green: 0.58, blue: 0.18, alpha: 1),  // Rara
    UIColor(red: 0.66, green: 0.36, blue: 0.92, alpha: 1),  // Epica
    UIColor(red: 1.00, green: 0.82, blue: 0.20, alpha: 1)   // Leggendaria
]
let rarityNames = ["Comune", "Rara", "Epica", "Leggendaria"]

func dist(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
    return hypot(a.x - b.x, a.y - b.y)
}

struct CardDef {
    var id: String
    var name: String
    var cost: Int
    var hp: CGFloat = 100
    var dmg: CGFloat = 0
    var rate: CGFloat = 1
    var range: CGFloat = 14
    var speed: CGFloat = 50
    var radius: CGFloat = 10
    var count: Int = 1
    var flying: Bool = false
    var hitsAir: Bool = false
    var buildingsOnly: Bool = false
    var isBuilding: Bool = false
    var isSpell: Bool = false
    var color: UIColor = .white
    var rarity: Int = 0
    var swims: Bool = false
    var life: CGFloat = 30
    var desc: String = ""
    var splash: CGFloat = 0
    var spawnId: String = ""
    var spawnEvery: CGFloat = 0
    var deathDmg: CGFloat = 0
}

enum Cards {
    static let all: [CardDef] = [
        // Comuni
        CardDef(id: "granchi", name: "Granchi", cost: 2, hp: 70, dmg: 28, rate: 0.8, range: 12, speed: 62, radius: 7, count: 3,
                color: UIColor(red: 0.95, green: 0.42, blue: 0.20, alpha: 1), rarity: 0,
                desc: "Tre granchi veloci: ottimi contro i tank."),
        CardDef(id: "pallone", name: "Pallone", cost: 2, hp: 0, dmg: 75, rate: 0, range: 0, speed: 0, radius: 9,
                isSpell: true, color: UIColor(red: 1.0, green: 0.55, blue: 0.15, alpha: 1), rarity: 0,
                desc: "Rimbalza su 3 nemici vicini."),
        CardDef(id: "bagnino", name: "Bagnino", cost: 3, hp: 650, dmg: 70, rate: 1.2, range: 14, speed: 42, radius: 11,
                color: UIColor(red: 0.88, green: 0.12, blue: 0.15, alpha: 1), rarity: 0,
                desc: "Il primo fischio stordisce il nemico."),
        CardDef(id: "scimmia", name: "Scimmia", cost: 3, hp: 260, dmg: 55, rate: 1.1, range: 95, speed: 45, radius: 9,
                hitsAir: true, color: UIColor(red: 0.55, green: 0.35, blue: 0.20, alpha: 1), rarity: 0,
                desc: "Lancia cocchi da lontano, anche in aria."),
        CardDef(id: "gabbiani", name: "Gabbiani", cost: 3, hp: 90, dmg: 32, rate: 1.0, range: 12, speed: 72, radius: 7, count: 3,
                flying: true, hitsAir: true, color: UIColor(white: 0.97, alpha: 1), rarity: 0,
                desc: "Stormo volante che ignora le passerelle."),
        CardDef(id: "fenicottero", name: "Fenicottero", cost: 3, hp: 1100, dmg: 0, rate: 0, range: 0, speed: 0, radius: 15,
                isBuilding: true, color: UIColor(red: 1.0, green: 0.50, blue: 0.70, alpha: 1), rarity: 0, life: 25,
                desc: "Gonfiabile gigante: attira i nemici e li tiene occupati."),
        // Rare
        CardDef(id: "animatore", name: "Animatore", cost: 3, hp: 340, dmg: 40, rate: 1.0, range: 14, speed: 50, radius: 10,
                color: UIColor(red: 0.20, green: 0.75, blue: 0.40, alpha: 1), rarity: 1,
                desc: "Ballo di gruppo: alleati vicini +30% velocità."),
        CardDef(id: "castello", name: "Castello", cost: 4, hp: 900, dmg: 45, rate: 1.0, range: 105, speed: 0, radius: 16,
                hitsAir: true, isBuilding: true, color: UIColor(red: 0.90, green: 0.76, blue: 0.48, alpha: 1), rarity: 1,
                desc: "Difesa che attira i nemici. Dura 30 s."),
        CardDef(id: "surfista", name: "Surfista", cost: 4, hp: 560, dmg: 95, rate: 1.4, range: 14, speed: 78, radius: 10,
                buildingsOnly: true, color: UIColor(red: 0.98, green: 0.80, blue: 0.20, alpha: 1), rarity: 1,
                desc: "Corre dritto agli edifici. Primo colpo doppio."),
        CardDef(id: "nonna", name: "Nonna", cost: 5, hp: 1500, dmg: 85, rate: 1.6, range: 14, speed: 28, radius: 14,
                buildingsOnly: true, color: UIColor(red: 0.58, green: 0.36, blue: 0.75, alpha: 1), rarity: 1,
                desc: "Tank lento che rallenta chi le sta vicino."),
        CardDef(id: "pedalo", name: "Pedalò", cost: 5, hp: 750, dmg: 60, rate: 1.2, range: 14, speed: 44, radius: 15,
                buildingsOnly: true, color: UIColor(white: 0.96, alpha: 1), rarity: 1, swims: true,
                desc: "Attraversa l'acqua ovunque. Rotto, libera 2 Granchi."),
        CardDef(id: "pescatore", name: "Pescatore", cost: 4, hp: 380, dmg: 75, rate: 1.6, range: 115, speed: 38, radius: 10,
                hitsAir: true, color: UIColor(red: 0.45, green: 0.55, blue: 0.30, alpha: 1), rarity: 1,
                desc: "Lancia l'amo da molto lontano, anche contro chi vola."),
        CardDef(id: "moto", name: "Moto d'acqua", cost: 4, hp: 600, dmg: 110, rate: 1.2, range: 14, speed: 95, radius: 12,
                buildingsOnly: true, color: UIColor(red: 0.95, green: 0.25, blue: 0.20, alpha: 1), rarity: 1, swims: true,
                desc: "Velocissima: sfreccia anche sull'acqua verso gli edifici."),
        // Epiche
        CardDef(id: "onda", name: "Onda", cost: 3, hp: 0, dmg: 150, rate: 0, range: 0, speed: 0, radius: 12,
                isSpell: true, color: UIColor(red: 0.20, green: 0.60, blue: 0.95, alpha: 1), rarity: 2,
                desc: "Danneggia e respinge i nemici nell'area."),
        CardDef(id: "medusa", name: "Medusa", cost: 3, hp: 200, dmg: 190, rate: 0, range: 22, speed: 0, radius: 11,
                isBuilding: true, color: UIColor(red: 1.0, green: 0.55, blue: 0.85, alpha: 1), rarity: 2, life: 40,
                desc: "Trappola nascosta: esplode quando la calpestano."),
        CardDef(id: "carretto", name: "Gelati", cost: 4, hp: 500, dmg: 0, rate: 0, range: 0, speed: 0, radius: 15,
                isBuilding: true, color: UIColor(red: 1.0, green: 0.92, blue: 0.95, alpha: 1), rarity: 2, life: 40,
                desc: "Carretto: +1 ghiacciolo ogni 8 secondi."),
        CardDef(id: "squalo", name: "Squalo", cost: 5, hp: 950, dmg: 150, rate: 1.5, range: 14, speed: 55, radius: 14,
                color: UIColor(red: 0.45, green: 0.55, blue: 0.65, alpha: 1), rarity: 2, swims: true,
                desc: "Nuota ovunque e morde fortissimo."),
        CardDef(id: "crema", name: "Crema solare", cost: 3, hp: 0, dmg: 260, rate: 0, range: 0, speed: 0, radius: 11,
                isSpell: true, color: UIColor(red: 1.0, green: 0.85, blue: 0.25, alpha: 1), rarity: 2,
                desc: "Cura le tue truppe e i tuoi ombrelloni nell'area."),
        CardDef(id: "tromba", name: "Tromba d'aria", cost: 4, hp: 0, dmg: 45, rate: 0, range: 0, speed: 0, radius: 12,
                isSpell: true, color: UIColor(red: 0.60, green: 0.70, blue: 0.80, alpha: 1), rarity: 2,
                desc: "Risucchia i nemici al centro per 3 secondi e li danneggia."),
        // Leggendarie
        CardDef(id: "temporale", name: "Temporale", cost: 6, hp: 0, dmg: 230, rate: 0, range: 0, speed: 0, radius: 12,
                isSpell: true, color: UIColor(red: 0.35, green: 0.38, blue: 0.50, alpha: 1), rarity: 3,
                desc: "Fulmini ad area e sabbia bagnata che rallenta 5 s."),
        CardDef(id: "re", name: "Re del Lido", cost: 7, hp: 2600, dmg: 120, rate: 1.5, range: 16, speed: 32, radius: 17,
                buildingsOnly: true, color: UIColor(red: 0.95, green: 0.55, blue: 0.30, alpha: 1), rarity: 3,
                desc: "Boss che chiama un Bagnino ogni 7 secondi."),
        CardDef(id: "polpo", name: "Polpo", cost: 6, hp: 1300, dmg: 75, rate: 1.1, range: 16, speed: 40, radius: 15,
                color: UIColor(red: 0.80, green: 0.30, blue: 0.45, alpha: 1), rarity: 3, swims: true,
                desc: "Otto tentacoli: colpisce tutti i nemici attorno a sé."),
        // --- Espansione: 20 carte nuove ---
        CardDef(id: "paguro", name: "Paguro", cost: 1, hp: 230, dmg: 40, rate: 1.1, range: 12, speed: 45, radius: 8,
                color: UIColor(red: 0.95, green: 0.60, blue: 0.35, alpha: 1), rarity: 0,
                desc: "Costa solo 1: piccolo ma corazzato dalla conchiglia."),
        CardDef(id: "pistola", name: "Pistola d'acqua", cost: 2, hp: 190, dmg: 34, rate: 0.8, range: 80, speed: 50, radius: 9,
                hitsAir: true, color: UIColor(red: 0.20, green: 0.70, blue: 0.95, alpha: 1), rarity: 0,
                desc: "Spruzzi rapidi da distanza, anche in aria."),
        CardDef(id: "zanzare", name: "Zanzare", cost: 3, hp: 42, dmg: 18, rate: 0.7, range: 10, speed: 88, radius: 5, count: 5,
                flying: true, hitsAir: true, color: UIColor(red: 0.30, green: 0.28, blue: 0.32, alpha: 1), rarity: 0,
                desc: "Sciame di 5 zanzare velocissime e fastidiose."),
        CardDef(id: "secchiata", name: "Secchiata", cost: 2, hp: 0, dmg: 120, rate: 0, range: 0, speed: 0, radius: 10,
                isSpell: true, color: UIColor(red: 0.25, green: 0.55, blue: 0.95, alpha: 1), rarity: 0,
                desc: "Un secchio d'acqua gelata: danno e stordimento breve."),
        CardDef(id: "racchettoni", name: "Racchettoni", cost: 3, hp: 300, dmg: 48, rate: 1.0, range: 14, speed: 55, radius: 9, count: 2,
                color: UIColor(red: 0.95, green: 0.45, blue: 0.20, alpha: 1), rarity: 0,
                desc: "Due giocatori di racchettoni che lavorano in coppia."),
        CardDef(id: "vongole", name: "Vongole", cost: 2, hp: 38, dmg: 16, rate: 0.9, range: 10, speed: 52, radius: 5, count: 6,
                color: UIColor(red: 0.88, green: 0.82, blue: 0.72, alpha: 1), rarity: 0,
                desc: "Sei vongole che mordono tutto quello che incontrano."),
        CardDef(id: "pallavolista", name: "Pallavolista", cost: 4, hp: 420, dmg: 60, rate: 1.3, range: 90, speed: 45, radius: 10,
                hitsAir: true, color: UIColor(red: 0.20, green: 0.45, blue: 0.85, alpha: 1), rarity: 1,
                desc: "Schiacciate ad area: colpisce anche chi sta vicino.", splash: 30),
        CardDef(id: "cabina", name: "Cabina", cost: 5, hp: 850, dmg: 0, rate: 0, range: 0, speed: 0, radius: 15,
                isBuilding: true, color: UIColor(red: 0.30, green: 0.60, blue: 0.95, alpha: 1), rarity: 1, life: 40,
                desc: "Cabina del lido: fa uscire un Bagnino ogni 9 secondi.", spawnId: "bagnino", spawnEvery: 9),
        CardDef(id: "aquilone", name: "Aquilone", cost: 4, hp: 360, dmg: 55, rate: 1.2, range: 70, speed: 50, radius: 10,
                flying: true, hitsAir: true, color: UIColor(red: 0.95, green: 0.30, blue: 0.45, alpha: 1), rarity: 1,
                desc: "Vola e attacca da lontano trascinato dal vento."),
        CardDef(id: "bodybuilder", name: "Bodybuilder", cost: 5, hp: 1400, dmg: 140, rate: 1.5, range: 14, speed: 36, radius: 13,
                color: UIColor(red: 0.85, green: 0.55, blue: 0.35, alpha: 1), rarity: 1,
                desc: "Muscoli da spiaggia: tanta vita e pugni pesanti."),
        CardDef(id: "cuoco", name: "Grigliatore", cost: 4, hp: 700, dmg: 80, rate: 1.2, range: 16, speed: 42, radius: 11,
                color: UIColor(red: 0.95, green: 0.95, blue: 0.95, alpha: 1), rarity: 1,
                desc: "Colpi di paletta ad area sulle truppe vicine.", splash: 26),
        CardDef(id: "sub", name: "Sub", cost: 4, hp: 420, dmg: 85, rate: 1.4, range: 72, speed: 46, radius: 10,
                color: UIColor(red: 0.15, green: 0.20, blue: 0.28, alpha: 1), rarity: 1, swims: true,
                desc: "Nuota ovunque e colpisce con il fucile da sub."),
        CardDef(id: "barbecue", name: "Barbecue", cost: 4, hp: 600, dmg: 55, rate: 1.0, range: 42, speed: 0, radius: 14,
                isBuilding: true, color: UIColor(red: 0.25, green: 0.25, blue: 0.28, alpha: 1), rarity: 2,
                desc: "Brucia tutti i nemici di terra vicini. Dura 30 s.", splash: 40),
        CardDef(id: "granita", name: "Granita", cost: 4, hp: 0, dmg: 45, rate: 0, range: 0, speed: 0, radius: 11,
                isSpell: true, color: UIColor(red: 0.45, green: 0.80, blue: 1.0, alpha: 1), rarity: 2,
                desc: "Congela tutto nell'area per 2,5 secondi."),
        CardDef(id: "fuochi", name: "Fuochi d'artificio", cost: 5, hp: 0, dmg: 420, rate: 0, range: 0, speed: 0, radius: 11,
                isSpell: true, color: UIColor(red: 1.0, green: 0.35, blue: 0.35, alpha: 1), rarity: 2,
                desc: "Il razzo di Ferragosto: danno enorme in un'area piccola."),
        CardDef(id: "delfino", name: "Delfino", cost: 5, hp: 720, dmg: 160, rate: 1.3, range: 14, speed: 82, radius: 13,
                buildingsOnly: true, color: UIColor(red: 0.45, green: 0.65, blue: 0.85, alpha: 1), rarity: 2, swims: true,
                desc: "Salta tra le onde dritto verso gli edifici."),
        CardDef(id: "retata", name: "Retata", cost: 3, hp: 0, dmg: 0, rate: 0, range: 0, speed: 0, radius: 11,
                isSpell: true, color: UIColor(red: 0.55, green: 0.45, blue: 0.30, alpha: 1), rarity: 2,
                desc: "Lancia 3 Granchi ovunque, anche nella metà nemica.", spawnId: "granchi"),
        CardDef(id: "sirena", name: "Sirena", cost: 5, hp: 520, dmg: 55, rate: 1.1, range: 100, speed: 42, radius: 11,
                hitsAir: true, color: UIColor(red: 0.20, green: 0.75, blue: 0.70, alpha: 1), rarity: 3, swims: true,
                desc: "Canta da lontano e ogni 3 s cura gli alleati vicini."),
        CardDef(id: "balena", name: "Balena", cost: 8, hp: 3300, dmg: 150, rate: 1.8, range: 16, speed: 22, radius: 19,
                buildingsOnly: true, color: UIColor(red: 0.30, green: 0.45, blue: 0.70, alpha: 1), rarity: 3, swims: true,
                desc: "Gigantesca. Quando cade, l'onda colpisce tutti attorno.", deathDmg: 320),
        CardDef(id: "dj", name: "DJ del Lido", cost: 5, hp: 900, dmg: 0, rate: 0, range: 0, speed: 0, radius: 15,
                isBuilding: true, color: UIColor(red: 0.55, green: 0.25, blue: 0.85, alpha: 1), rarity: 3, life: 35,
                desc: "La musica carica gli alleati: più veloci e colpi più rapidi.")
    ]

    static let defaultDeck = ["granchi", "bagnino", "scimmia", "gabbiani", "surfista", "nonna", "castello", "onda"]

    static func byId(_ id: String) -> CardDef? {
        return all.first { $0.id == id }
    }
}

final class Entity {
    let team: Int
    var pos: CGPoint
    var hp: CGFloat
    let maxHp: CGFloat
    let radius: CGFloat
    let isTower: Bool
    let isKing: Bool
    let def: CardDef?
    let dmg: CGFloat
    let rate: CGFloat
    let range: CGFloat
    var atkTimer: CGFloat = 0.3
    var active: Bool
    var stun: CGFloat = 0
    var slow: CGFloat = 0
    var tick: CGFloat = 0
    var walk: CGFloat = 0
    var moving = false
    var firstHit = true
    let node = SKNode()
    var art: SKNode?
    let barBg: SKSpriteNode
    let hpFill: SKSpriteNode
    let barWidth: CGFloat

    init(team: Int, pos: CGPoint, hp: CGFloat, radius: CGFloat, isTower: Bool, isKing: Bool,
         def: CardDef?, dmg: CGFloat, rate: CGFloat, range: CGFloat) {
        self.team = team
        self.pos = pos
        self.hp = hp
        self.maxHp = hp
        self.radius = radius
        self.isTower = isTower
        self.isKing = isKing
        self.def = def
        self.dmg = dmg
        self.rate = rate
        self.range = range
        self.active = !isKing
        let bw = max(18, radius * 2 + 4)
        self.barWidth = bw
        self.barBg = SKSpriteNode(color: UIColor(white: 0, alpha: 0.5), size: CGSize(width: bw + 2, height: 6))
        self.hpFill = SKSpriteNode(color: teamColors[team], size: CGSize(width: bw, height: 4))
    }

    var dead: Bool { return hp <= 0 }
    var flying: Bool { return def?.flying ?? false }
    var swims: Bool { return def?.swims ?? false }
    var ignoresWater: Bool { return flying || swims }
    var isStructure: Bool { return isTower || (def?.isBuilding ?? false) }
    var canHitAir: Bool { return def?.hitsAir ?? true }
    var buildingsOnly: Bool { return def?.buildingsOnly ?? false }
    var sourceId: String { return def?.id ?? "torre" }
    var id: String { return def?.id ?? "" }
}

final class Projectile {
    let node: SKNode
    var pos: CGPoint
    weak var target: Entity?
    let dmg: CGFloat
    let source: String
    let team: Int
    var splash: CGFloat = 0
    var hitsAir = false
    var trail: CGFloat = 0

    init(from: CGPoint, target: Entity, dmg: CGFloat, source: String, team: Int, node: SKNode) {
        self.pos = from
        self.target = target
        self.dmg = dmg
        self.source = source
        self.team = team
        self.node = node
        node.position = from
        node.zPosition = 60
    }
}
