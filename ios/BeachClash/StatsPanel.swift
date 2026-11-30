import SpriteKit
import UIKit

func spellAreaRadius(_ id: String) -> CGFloat {
    switch id {
    case "onda": return 60
    case "pallone": return 120
    case "temporale", "crema": return 75
    case "tromba": return 85
    case "secchiata": return 45
    case "granita": return 62
    case "fuochi": return 38
    case "anguria": return 30
    case "maremoto": return 80
    case "cocktail": return 70
    default: return 30
    }
}

/// Scheda con statistiche animate di una carta (centrata in 0,0; 320×210)
func cardStatsPanel(_ c: CardDef) -> SKNode {
    let o = SKNode()
    let panel = SKShapeNode(rectOf: CGSize(width: 320, height: 210), cornerRadius: 18)
    panel.fillColor = UIColor(red: 0.04, green: 0.18, blue: 0.24, alpha: 0.97)
    panel.strokeColor = rarityColors[c.rarity]
    panel.lineWidth = 3
    o.addChild(panel)
    let art = SKSpriteNode(texture: Sprites.unit(c))
    art.size = CGSize(width: 64, height: 64)
    art.position = CGPoint(x: -118, y: 52)
    o.addChild(art)
    art.run(SKAction.repeatForever(SKAction.sequence([SKAction.scale(to: 1.08, duration: 0.5), SKAction.scale(to: 1.0, duration: 0.5)])))
    let title = outlinedLabel(c.name, size: 20, fill: .white, thickness: 1.6)
    title.position = CGPoint(x: 10, y: 78)
    o.addChild(title)
    let m = Balance.mult(c.id)
    let sub = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
    var subText = "\(rarityNames[c.rarity]) · \(c.cost) ghiaccioli"
    if Heroes.abilities[c.id] != nil { subText += " · EROE" }
    if abs(m - 1) >= 0.005 {
        let h = Int(round((Balance.hpMult(c.id) - 1) * 100)), d = Int(round((Balance.dmgMult(c.id) - 1) * 100))
        func f(_ x: Int) -> String { return x == 0 ? "=" : (x > 0 ? "+\(x)%" : "\(x)%") }
        subText += " · ❤️\(f(h)) ⚔️\(f(d))"
    }
    sub.text = subText
    sub.fontSize = 12
    sub.fontColor = rarityColors[c.rarity]
    sub.position = CGPoint(x: 10, y: 54)
    o.addChild(sub)
    let desc = SKLabelNode(fontNamed: "AvenirNext-Medium")
    if let hero = Heroes.abilities[c.id] {
        desc.text = c.desc + " Abilità: " + hero.name + "."
    } else {
        desc.text = c.desc
    }
    desc.fontSize = 11
    desc.fontColor = UIColor(white: 1, alpha: 0.85)
    desc.numberOfLines = 3
    desc.preferredMaxLayoutWidth = 210
    desc.verticalAlignmentMode = .top
    desc.position = CGPoint(x: 18, y: 44)
    o.addChild(desc)

    var rows: [(String, CGFloat, String, UIColor)] = []
    let n = CGFloat(c.count)
    if c.isSpell {
        rows.append(("Attacco", min(1, c.dmg / 420), c.dmg > 0 ? "\(Int(c.dmg)) danni" : "—", UIColor(red: 1, green: 0.4, blue: 0.35, alpha: 1)))
        rows.append(("Area", min(1, spellAreaRadius(c.behavior) / 120), "raggio \(Int(spellAreaRadius(c.behavior)))", UIColor(red: 0.4, green: 0.7, blue: 1, alpha: 1)))
    } else {
        let dps = c.rate > 0 ? c.dmg / c.rate * n : 0
        rows.append(("Attacco", min(1, dps / 220), c.dmg > 0 ? "\(Int(c.dmg))\(c.count > 1 ? " ×\(c.count)" : "") · \(Int(dps))/s" : "—", UIColor(red: 1, green: 0.4, blue: 0.35, alpha: 1)))
        rows.append(("Velocità", min(1, c.speed / 95), c.speed > 0 ? (c.speed >= 70 ? "Molto veloce" : c.speed >= 50 ? "Veloce" : c.speed >= 35 ? "Media" : "Lenta") : "Ferma", UIColor(red: 0.4, green: 0.9, blue: 0.5, alpha: 1)))
        rows.append(("Difesa", min(1, sqrt(c.hp * n / 3300)), "\(Int(c.hp))\(c.count > 1 ? " ×\(c.count)" : "") vita", UIColor(red: 0.4, green: 0.7, blue: 1, alpha: 1)))
        let target = c.buildingsOnly ? "Solo edifici" : (c.hitsAir ? "Terra e aria" : "Solo terra")
        let reach = c.range > 30 ? "Gittata \(Int(c.range))" : "Corpo a corpo"
        rows.append(("Bersagli", min(1, c.range / 160), "\(target) · \(reach)", UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 1)))
    }
    for (k, row) in rows.enumerated() {
        let y = 0 - CGFloat(k) * 25
        let l = SKLabelNode(fontNamed: "AvenirNext-Bold")
        l.text = row.0
        l.fontSize = 12
        l.horizontalAlignmentMode = .left
        l.verticalAlignmentMode = .center
        l.position = CGPoint(x: -146, y: y)
        o.addChild(l)
        let bg = SKShapeNode(rectOf: CGSize(width: 110, height: 10), cornerRadius: 5)
        bg.fillColor = UIColor(white: 1, alpha: 0.12)
        bg.strokeColor = .clear
        bg.position = CGPoint(x: -21, y: y)
        o.addChild(bg)
        let bar = SKSpriteNode(color: row.3, size: CGSize(width: max(2, 108 * row.1), height: 8))
        bar.anchorPoint = CGPoint(x: 0, y: 0.5)
        bar.position = CGPoint(x: -75, y: y)
        bar.xScale = 0
        o.addChild(bar)
        bar.run(SKAction.sequence([SKAction.wait(forDuration: Double(k) * 0.05), SKAction.scaleX(to: 1, duration: 0.25)]))
        let v = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        v.text = row.2
        v.fontSize = 11
        v.horizontalAlignmentMode = .left
        v.verticalAlignmentMode = .center
        v.position = CGPoint(x: 40, y: y)
        o.addChild(v)
    }
    o.setScale(0.7)
    o.alpha = 0
    o.run(SKAction.group([SKAction.scale(to: 1, duration: 0.15), SKAction.fadeIn(withDuration: 0.15)]))
    return o
}
