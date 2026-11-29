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
}

enum Cards {
    static let all: [CardDef] = [
        CardDef(id: "granchi", name: "Granchi", cost: 2, hp: 70, dmg: 28, rate: 0.8, range: 12, speed: 62, radius: 7, count: 3,
                color: UIColor(red: 0.95, green: 0.42, blue: 0.20, alpha: 1)),
        CardDef(id: "bagnino", name: "Bagnino", cost: 3, hp: 650, dmg: 70, rate: 1.2, range: 14, speed: 42, radius: 11,
                color: UIColor(red: 0.88, green: 0.12, blue: 0.15, alpha: 1)),
        CardDef(id: "scimmia", name: "Scimmia", cost: 3, hp: 260, dmg: 55, rate: 1.1, range: 95, speed: 45, radius: 9,
                hitsAir: true, color: UIColor(red: 0.55, green: 0.35, blue: 0.20, alpha: 1)),
        CardDef(id: "gabbiani", name: "Gabbiani", cost: 3, hp: 90, dmg: 32, rate: 1.0, range: 12, speed: 72, radius: 7, count: 3,
                flying: true, hitsAir: true, color: UIColor(white: 0.97, alpha: 1)),
        CardDef(id: "surfista", name: "Surfista", cost: 4, hp: 560, dmg: 95, rate: 1.4, range: 14, speed: 78, radius: 10,
                buildingsOnly: true, color: UIColor(red: 0.98, green: 0.80, blue: 0.20, alpha: 1)),
        CardDef(id: "nonna", name: "Nonna", cost: 5, hp: 1500, dmg: 85, rate: 1.6, range: 14, speed: 28, radius: 14,
                buildingsOnly: true, color: UIColor(red: 0.58, green: 0.36, blue: 0.75, alpha: 1)),
        CardDef(id: "castello", name: "Castello", cost: 4, hp: 900, dmg: 45, rate: 1.0, range: 105, speed: 0, radius: 16,
                hitsAir: true, isBuilding: true, color: UIColor(red: 0.90, green: 0.76, blue: 0.48, alpha: 1)),
        CardDef(id: "onda", name: "Onda", cost: 3, hp: 0, dmg: 150, rate: 0, range: 0, speed: 0, radius: 12,
                isSpell: true, color: UIColor(red: 0.20, green: 0.60, blue: 0.95, alpha: 1))
    ]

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
    var firstHit = true
    let node = SKNode()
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
        self.barBg = SKSpriteNode(color: UIColor(white: 0, alpha: 0.45), size: CGSize(width: bw + 2, height: 6))
        self.hpFill = SKSpriteNode(color: teamColors[team], size: CGSize(width: bw, height: 4))
    }

    var dead: Bool { return hp <= 0 }
    var flying: Bool { return def?.flying ?? false }
    var isStructure: Bool { return isTower || (def?.isBuilding ?? false) }
    var canHitAir: Bool { return def?.hitsAir ?? true }
    var buildingsOnly: Bool { return def?.buildingsOnly ?? false }
    var sourceId: String { return def?.id ?? "torre" }
}

final class Projectile {
    let node: SKShapeNode
    var pos: CGPoint
    weak var target: Entity?
    let dmg: CGFloat
    let source: String
    let team: Int

    init(from: CGPoint, target: Entity, dmg: CGFloat, source: String, team: Int, color: UIColor) {
        self.pos = from
        self.target = target
        self.dmg = dmg
        self.source = source
        self.team = team
        self.node = SKShapeNode(circleOfRadius: 3.5)
        node.fillColor = color
        node.strokeColor = UIColor(white: 0, alpha: 0.3)
        node.lineWidth = 1
        node.position = from
        node.zPosition = 60
    }
}
