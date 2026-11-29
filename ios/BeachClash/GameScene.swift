import SpriteKit
import UIKit

final class GameScene: SKScene {
    enum Phase { case menu, playing, over }

    var phase: Phase = .menu
    var entities: [Entity] = []
    var projectiles: [Projectile] = []
    var elixir: [CGFloat] = [5, 5]
    var crowns: [Int] = [0, 0]
    var timeLeft: CGFloat = 180
    var overtime = false
    var pendingEnd = false
    var hands: [[CardDef]] = [[], []]
    var queues: [[CardDef]] = [[], []]
    var botTimer: CGFloat = 2
    var lastTime: TimeInterval = 0

    // Statistiche per il coach
    var leak: CGFloat = 0
    var played: [String: Int] = [:]
    var damageBy: [String: CGFloat] = [:]
    var lostLeft = false
    var lostRight = false

    let arena = SKNode()
    let world = SKNode()
    let fx = SKNode()
    let ui = SKNode()
    var overlay: SKNode?
    var cardSlots: [SKNode] = []
    let nextSlot = SKNode()
    let elixirFill = SKSpriteNode(color: UIColor(red: 1, green: 0.35, blue: 0.65, alpha: 1), size: CGSize(width: 270, height: 14))
    let elixirLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    let timeLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    let scoreLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    var selected: Int?
    var ghost: SKNode?
    var zone: SKNode?

    // MARK: - Setup

    override func didMove(to view: SKView) {
        addChild(arena)
        addChild(world)
        addChild(fx)
        addChild(ui)
        buildArena()
        buildUI()
        showMenu()
    }

    func buildArena() {
        let sand = SKSpriteNode(color: UIColor(red: 0.97, green: 0.87, blue: 0.64, alpha: 1),
                                size: CGSize(width: W, height: H - arenaBottom))
        sand.position = CGPoint(x: W / 2, y: arenaBottom + (H - arenaBottom) / 2)
        arena.addChild(sand)

        let dark = SKSpriteNode(color: UIColor(red: 0.93, green: 0.80, blue: 0.55, alpha: 1),
                                size: CGSize(width: W, height: riverY - arenaBottom - 13))
        dark.position = CGPoint(x: W / 2, y: arenaBottom + (riverY - arenaBottom - 13) / 2)
        dark.alpha = 0.35
        arena.addChild(dark)

        for _ in 0..<140 {
            let dot = Art.circle(CGFloat.random(in: 0.8...1.8), fill: UIColor(red: 0.80, green: 0.64, blue: 0.38, alpha: 0.35))
            dot.position = CGPoint(x: CGFloat.random(in: 0...W), y: CGFloat.random(in: arenaBottom...H))
            arena.addChild(dot)
        }

        let water = SKSpriteNode(color: UIColor(red: 0.18, green: 0.68, blue: 0.85, alpha: 1), size: CGSize(width: W, height: 26))
        water.position = CGPoint(x: W / 2, y: riverY)
        arena.addChild(water)
        for dy in [-13.0, 13.0] {
            let foam = SKSpriteNode(color: UIColor(white: 1, alpha: 0.75), size: CGSize(width: W, height: 3))
            foam.position = CGPoint(x: W / 2, y: riverY + CGFloat(dy))
            arena.addChild(foam)
        }
        for bx in bridgeXs {
            let bridge = SKSpriteNode(color: UIColor(red: 0.62, green: 0.42, blue: 0.24, alpha: 1), size: CGSize(width: 40, height: 44))
            bridge.position = CGPoint(x: bx, y: riverY)
            arena.addChild(bridge)
            for k in 0..<5 {
                let plank = SKSpriteNode(color: UIColor(red: 0.48, green: 0.31, blue: 0.16, alpha: 1), size: CGSize(width: 40, height: 1.5))
                plank.position = CGPoint(x: bx, y: riverY - 18 + CGFloat(k) * 9)
                arena.addChild(plank)
            }
        }

        let panel = SKSpriteNode(color: UIColor(red: 0.05, green: 0.27, blue: 0.34, alpha: 1), size: CGSize(width: W, height: arenaBottom))
        panel.position = CGPoint(x: W / 2, y: arenaBottom / 2)
        arena.addChild(panel)
    }

    func buildUI() {
        ui.zPosition = 80

        let pill = SKShapeNode(rectOf: CGSize(width: W - 16, height: 26), cornerRadius: 13)
        pill.fillColor = UIColor(white: 0, alpha: 0.35)
        pill.strokeColor = .clear
        pill.position = CGPoint(x: W / 2, y: H - 16)
        ui.addChild(pill)

        scoreLabel.fontSize = 15
        scoreLabel.horizontalAlignmentMode = .left
        scoreLabel.verticalAlignmentMode = .center
        scoreLabel.position = CGPoint(x: 22, y: H - 16)
        ui.addChild(scoreLabel)

        timeLabel.fontSize = 15
        timeLabel.horizontalAlignmentMode = .right
        timeLabel.verticalAlignmentMode = .center
        timeLabel.position = CGPoint(x: W - 22, y: H - 16)
        ui.addChild(timeLabel)

        let barBg = SKShapeNode(rectOf: CGSize(width: 276, height: 18), cornerRadius: 9)
        barBg.fillColor = UIColor(white: 0, alpha: 0.4)
        barBg.strokeColor = .clear
        barBg.position = CGPoint(x: 70 + 138, y: 106)
        ui.addChild(barBg)
        elixirFill.anchorPoint = CGPoint(x: 0, y: 0.5)
        elixirFill.position = CGPoint(x: 73, y: 106)
        ui.addChild(elixirFill)
        for i in 1..<10 {
            let tick = SKSpriteNode(color: UIColor(white: 0, alpha: 0.3), size: CGSize(width: 1.5, height: 14))
            tick.position = CGPoint(x: 73 + CGFloat(i) * 27, y: 106)
            ui.addChild(tick)
        }
        let drop = Art.circle(16, fill: UIColor(red: 1, green: 0.35, blue: 0.65, alpha: 1), stroke: .white, width: 2)
        drop.position = CGPoint(x: 44, y: 106)
        ui.addChild(drop)
        elixirLabel.fontSize = 17
        elixirLabel.verticalAlignmentMode = .center
        elixirLabel.position = CGPoint(x: 44, y: 106)
        ui.addChild(elixirLabel)

        nextSlot.position = CGPoint(x: 32, y: 46)
        ui.addChild(nextSlot)
        let nextLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
        nextLabel.text = "Prossima"
        nextLabel.fontSize = 9
        nextLabel.fontColor = UIColor(white: 1, alpha: 0.7)
        nextLabel.position = CGPoint(x: 32, y: 80)
        ui.addChild(nextLabel)

        for i in 0..<4 {
            let slot = SKNode()
            slot.position = CGPoint(x: 98 + CGFloat(i) * 72, y: 48)
            ui.addChild(slot)
            cardSlots.append(slot)
        }
    }

    func cardNode(_ c: CardDef, small: Bool) -> SKNode {
        let n = SKNode()
        let size = small ? CGSize(width: 46, height: 58) : CGSize(width: 66, height: 84)
        let bg = SKShapeNode(rectOf: size, cornerRadius: 10)
        bg.fillColor = UIColor(red: 0.99, green: 0.95, blue: 0.86, alpha: 1)
        bg.strokeColor = UIColor(white: 1, alpha: 0.9)
        bg.lineWidth = 2
        n.addChild(bg)
        let icon = Art.unit(c, team: 0)
        let scale: CGFloat = (small ? 14 : 20) / max(c.radius, 7)
        icon.setScale(min(scale, small ? 1.4 : 2.0))
        icon.position = CGPoint(x: 0, y: small ? 4 : 8)
        n.addChild(icon)
        if !small {
            let name = SKLabelNode(fontNamed: "AvenirNext-Bold")
            name.text = c.name
            name.fontSize = 10
            name.fontColor = UIColor(red: 0.15, green: 0.15, blue: 0.2, alpha: 1)
            name.position = CGPoint(x: 0, y: -36)
            n.addChild(name)
        }
        let badge = Art.circle(small ? 8 : 11, fill: UIColor(red: 1, green: 0.35, blue: 0.65, alpha: 1), stroke: .white, width: 1.5)
        badge.position = CGPoint(x: -size.width / 2 + 6, y: size.height / 2 - 6)
        n.addChild(badge)
        let cost = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        cost.text = "\(c.cost)"
        cost.fontSize = small ? 10 : 13
        cost.verticalAlignmentMode = .center
        cost.position = badge.position
        n.addChild(cost)
        return n
    }

    func refreshHand() {
        for (i, slot) in cardSlots.enumerated() {
            slot.removeAllChildren()
            guard i < hands[0].count else { continue }
            let node = cardNode(hands[0][i], small: false)
            node.name = "card"
            slot.addChild(node)
            slot.setScale(selected == i ? 1.08 : 1.0)
        }
        nextSlot.removeAllChildren()
        if let n = queues[0].first { nextSlot.addChild(cardNode(n, small: true)) }
    }

    // MARK: - Overlay

    func showOverlay(title: String, subtitle: String, body: String, button: String) {
        overlay?.removeFromParent()
        let o = SKNode()
        o.zPosition = 100
        let dim = SKSpriteNode(color: UIColor(white: 0, alpha: 0.55), size: CGSize(width: W, height: H))
        dim.position = CGPoint(x: W / 2, y: H / 2)
        o.addChild(dim)
        let panel = SKShapeNode(rectOf: CGSize(width: 318, height: 500), cornerRadius: 24)
        panel.fillColor = UIColor(red: 0.05, green: 0.27, blue: 0.34, alpha: 0.97)
        panel.strokeColor = UIColor(red: 0.97, green: 0.87, blue: 0.64, alpha: 1)
        panel.lineWidth = 3
        panel.position = CGPoint(x: W / 2, y: H / 2)
        o.addChild(panel)

        let umb = Art.umbrella(radius: 30, color: teamColors[1])
        umb.position = CGPoint(x: W / 2, y: H / 2 + 200)
        o.addChild(umb)

        let t = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        t.text = title
        t.fontSize = 34
        t.fontColor = UIColor(red: 0.97, green: 0.87, blue: 0.64, alpha: 1)
        t.position = CGPoint(x: W / 2, y: H / 2 + 135)
        o.addChild(t)

        let s = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        s.text = subtitle
        s.fontSize = 15
        s.fontColor = .white
        s.position = CGPoint(x: W / 2, y: H / 2 + 110)
        o.addChild(s)

        let b = SKLabelNode(fontNamed: "AvenirNext-Medium")
        b.text = body
        b.fontSize = 13
        b.fontColor = UIColor(white: 1, alpha: 0.9)
        b.numberOfLines = 0
        b.preferredMaxLayoutWidth = 280
        b.verticalAlignmentMode = .top
        b.horizontalAlignmentMode = .center
        b.position = CGPoint(x: W / 2, y: H / 2 + 90)
        o.addChild(b)

        let btn = SKShapeNode(rectOf: CGSize(width: 200, height: 54), cornerRadius: 27)
        btn.fillColor = UIColor(red: 1, green: 0.36, blue: 0.31, alpha: 1)
        btn.strokeColor = .white
        btn.lineWidth = 2
        btn.position = CGPoint(x: W / 2, y: H / 2 - 205)
        btn.name = "btn"
        o.addChild(btn)
        let bl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        bl.text = button
        bl.fontSize = 20
        bl.verticalAlignmentMode = .center
        bl.position = btn.position
        bl.name = "btn"
        o.addChild(bl)

        addChild(o)
        overlay = o
    }

    func showMenu() {
        phase = .menu
        showOverlay(title: "BEACH CLASH",
                    subtitle: "Abbatti gli ombrelloni del bot",
                    body: "Trascina una carta sulla tua metà di spiaggia. I ghiaccioli si ricaricano da soli e nell'ultimo minuto vanno al doppio.\n\nOgni ombrellone abbattuto vale una corona. Se cade il chiosco vinci subito.",
                    button: "GIOCA")
    }

    // MARK: - Partita

    func startGame() {
        overlay?.removeFromParent()
        overlay = nil
        world.removeAllChildren()
        fx.removeAllChildren()
        entities = []
        projectiles = []
        elixir = [5, 5]
        crowns = [0, 0]
        timeLeft = 180
        overtime = false
        pendingEnd = false
        leak = 0
        played = [:]
        damageBy = [:]
        lostLeft = false
        lostRight = false
        selected = nil
        botTimer = 2.5
        lastTime = 0

        for team in 0..<2 {
            let deck = Cards.all.shuffled()
            hands[team] = Array(deck.prefix(4))
            queues[team] = Array(deck.dropFirst(4))
        }
        makeTower(team: 0, x: 80, y: 220, king: false)
        makeTower(team: 0, x: 280, y: 220, king: false)
        makeTower(team: 0, x: 180, y: 160, king: true)
        makeTower(team: 1, x: 80, y: 640, king: false)
        makeTower(team: 1, x: 280, y: 640, king: false)
        makeTower(team: 1, x: 180, y: 690, king: true)

        refreshHand()
        phase = .playing
    }

    func makeTower(team: Int, x: CGFloat, y: CGFloat, king: Bool) {
        let e = Entity(team: team, pos: CGPoint(x: x, y: y), hp: king ? 2200 : 1400, radius: king ? 23 : 19,
                       isTower: true, isKing: king, def: nil, dmg: king ? 60 : 50, rate: king ? 1.0 : 0.8, range: king ? 120 : 115)
        let art = king ? Art.kiosk(color: teamColors[team]) : Art.umbrella(radius: 19, color: teamColors[team])
        e.node.addChild(art)
        attachBar(e, alwaysVisible: true)
        add(e)
    }

    func attachBar(_ e: Entity, alwaysVisible: Bool) {
        let y = e.radius + 8
        e.barBg.position = CGPoint(x: 0, y: y)
        e.hpFill.anchorPoint = CGPoint(x: 0, y: 0.5)
        e.hpFill.position = CGPoint(x: -e.barWidth / 2, y: y)
        e.barBg.isHidden = !alwaysVisible
        e.hpFill.isHidden = !alwaysVisible
        e.node.addChild(e.barBg)
        e.node.addChild(e.hpFill)
    }

    func add(_ e: Entity) {
        e.node.position = e.pos
        world.addChild(e.node)
        entities.append(e)
    }

    func spawn(_ c: CardDef, team: Int, at p: CGPoint) {
        for i in 0..<c.count {
            var pos = p
            if c.count > 1 {
                let a = CGFloat(i) / CGFloat(c.count) * .pi * 2
                pos = CGPoint(x: p.x + cos(a) * 11, y: p.y + sin(a) * 11)
            }
            let e = Entity(team: team, pos: pos, hp: c.hp, radius: c.radius, isTower: false, isKing: false,
                           def: c, dmg: c.dmg, rate: c.rate, range: c.range)
            e.stun = 0.7
            e.node.addChild(Art.unit(c, team: team))
            attachBar(e, alwaysVisible: c.isBuilding)
            e.node.setScale(0.2)
            e.node.run(SKAction.scale(to: 1, duration: 0.25))
            add(e)
        }
    }

    func play(team: Int, index: Int, at p: CGPoint) {
        guard index < hands[team].count, !queues[team].isEmpty else { return }
        let card = hands[team][index]
        guard elixir[team] >= CGFloat(card.cost) else { return }
        elixir[team] -= CGFloat(card.cost)
        hands[team][index] = queues[team].removeFirst()
        queues[team].append(card)
        if team == 0 {
            played[card.id, default: 0] += 1
        }
        if card.isSpell {
            castWave(card, team: team, at: p)
        } else {
            spawn(card, team: team, at: p)
        }
        if team == 0 { refreshHand() }
    }

    func castWave(_ c: CardDef, team: Int, at p: CGPoint) {
        let wave = SKShapeNode(ellipseOf: CGSize(width: 140, height: 100))
        wave.fillColor = UIColor(red: 0.2, green: 0.6, blue: 0.95, alpha: 0.45)
        wave.strokeColor = .white
        wave.lineWidth = 3
        wave.position = p
        wave.zPosition = 70
        wave.setScale(0.3)
        fx.addChild(wave)
        wave.run(SKAction.sequence([
            SKAction.group([SKAction.scale(to: 1.05, duration: 0.3), SKAction.fadeAlpha(to: 0.2, duration: 0.5)]),
            SKAction.removeFromParent()
        ]))
        for e in entities where e.team != team && !e.dead {
            if abs(e.pos.x - p.x) < 70 && abs(e.pos.y - p.y) < 50 {
                applyDamage(e, e.isTower ? c.dmg * 0.4 : c.dmg, source: c.id)
                if !e.isStructure {
                    let dy: CGFloat = e.team == 0 ? -40 : 40
                    var np = CGPoint(x: e.pos.x, y: min(max(e.pos.y + dy, arenaBottom + 10), H - 10))
                    if !e.flying && illegalRiver(np) {
                        np.y = riverY + (dy > 0 ? 18 : -18)
                    }
                    e.pos = np
                    e.stun = max(e.stun, 0.3)
                }
            }
        }
    }

    // MARK: - Loop

    override func update(_ currentTime: TimeInterval) {
        if lastTime == 0 { lastTime = currentTime }
        var dt = CGFloat(currentTime - lastTime)
        lastTime = currentTime
        dt = min(max(dt, 0), 1.0 / 20.0)
        guard phase == .playing else { return }

        timeLeft -= dt
        if timeLeft <= 0 {
            if !overtime && crowns[0] == crowns[1] {
                overtime = true
                timeLeft = 60
                flash("Supplementari: vince il prossimo ombrellone!")
            } else {
                endGame()
                return
            }
        }

        let mult: CGFloat = (overtime || timeLeft < 60) ? 2 : 1
        for t in 0..<2 {
            elixir[t] = min(10, elixir[t] + dt * mult / 2.8)
        }
        if elixir[0] >= 10 { leak += dt }

        botTimer -= dt
        if botTimer <= 0 {
            botThink()
            botTimer = CGFloat.random(in: 0.6...1.3)
        }

        for e in entities where !e.dead {
            updateEntity(e, dt: dt)
        }
        updateProjectiles(dt: dt)
        separate()
        cleanup()
        if pendingEnd {
            endGame()
            return
        }
        updateUI()
    }

    func updateEntity(_ e: Entity, dt: CGFloat) {
        if e.isKing && !e.active { return }
        if e.def?.isBuilding == true {
            e.hp -= e.maxHp / 30 * dt
            if e.hp <= 0 { return }
        }
        if e.stun > 0 {
            e.stun -= dt
            return
        }
        guard let t = findTarget(e) else { return }
        let gap = dist(e.pos, t.pos) - t.radius - e.radius
        if gap <= e.range {
            e.atkTimer -= dt
            if e.atkTimer <= 0 {
                e.atkTimer = e.rate
                attack(e, t)
            }
        } else if let speed = e.def?.speed, speed > 0 {
            move(e, toward: t.pos, speed: speed * slowFactor(e), dt: dt)
        }
    }

    func findTarget(_ u: Entity) -> Entity? {
        let sight: CGFloat = max(u.range + 30, 120)
        var best: Entity?
        var bestD = CGFloat.greatestFiniteMagnitude
        for e in entities where e.team != u.team && !e.dead {
            if e.flying && !u.canHitAir { continue }
            if u.buildingsOnly && !e.isStructure { continue }
            let d = dist(u.pos, e.pos) - e.radius - u.radius
            if u.isStructure {
                if d > u.range { continue }
            } else if d > sight {
                continue
            }
            if d < bestD {
                bestD = d
                best = e
            }
        }
        if best != nil || u.isStructure { return best }

        // Nessun nemico vicino: punta all'ombrellone della propria corsia
        let uLeft = u.pos.x < W / 2
        var bestTower: Entity?
        var bestScore = CGFloat.greatestFiniteMagnitude
        for e in entities where e.team != u.team && e.isTower && !e.dead {
            var score = dist(u.pos, e.pos)
            if !e.isKing && (e.pos.x < W / 2) != uLeft { score += 400 }
            if score < bestScore {
                bestScore = score
                bestTower = e
            }
        }
        return bestTower
    }

    func illegalRiver(_ p: CGPoint) -> Bool {
        return abs(p.y - riverY) < 15 && bridgeXs.allSatisfy { abs(p.x - $0) > 17 }
    }

    func move(_ e: Entity, toward t: CGPoint, speed: CGFloat, dt: CGFloat) {
        var dest = t
        if !e.flying {
            let eTop = e.pos.y > riverY
            let tTop = t.y > riverY
            if eTop != tTop {
                let bx = abs(e.pos.x - bridgeXs[0]) < abs(e.pos.x - bridgeXs[1]) ? bridgeXs[0] : bridgeXs[1]
                let side: CGFloat = eTop ? 1 : -1
                if abs(e.pos.x - bx) > 6 {
                    dest = CGPoint(x: bx, y: riverY + side * 24)
                } else {
                    dest = CGPoint(x: bx, y: riverY - side * 40)
                }
            }
        }
        let dx = dest.x - e.pos.x
        let dy = dest.y - e.pos.y
        let d = hypot(dx, dy)
        if d < 0.01 { return }
        let step = min(speed * dt, d)
        let np = CGPoint(x: e.pos.x + dx / d * step, y: e.pos.y + dy / d * step)
        if e.flying || !illegalRiver(np) {
            e.pos = np
        }
    }

    func slowFactor(_ e: Entity) -> CGFloat {
        if e.flying { return 1 }
        for o in entities where o.team != e.team && !o.dead && o.def?.id == "nonna" {
            if dist(o.pos, e.pos) < 50 { return 0.6 }
        }
        return 1
    }

    func attack(_ a: Entity, _ t: Entity) {
        if a.range > 30 {
            let color: UIColor = a.isTower ? teamColors[a.team] : (a.def?.id == "castello"
                ? UIColor(red: 0.85, green: 0.70, blue: 0.40, alpha: 1)
                : UIColor(red: 0.40, green: 0.25, blue: 0.12, alpha: 1))
            let p = Projectile(from: a.pos, target: t, dmg: a.dmg, source: a.sourceId, team: a.team, color: color)
            fx.addChild(p.node)
            projectiles.append(p)
        } else {
            var dmg = a.dmg
            if a.firstHit {
                if a.def?.id == "surfista" { dmg *= 2 }
                if a.def?.id == "bagnino" && !t.isStructure { t.stun = max(t.stun, 0.8) }
                a.firstHit = false
            }
            applyDamage(t, dmg, source: a.sourceId)
            a.node.run(SKAction.sequence([SKAction.scale(to: 1.18, duration: 0.07), SKAction.scale(to: 1.0, duration: 0.1)]))
        }
    }

    func applyDamage(_ t: Entity, _ amount: CGFloat, source: String) {
        guard !t.dead else { return }
        t.hp -= amount
        if t.isKing { t.active = true }
        if t.team == 0 && t.isTower {
            damageBy[source, default: 0] += amount
        }
        t.barBg.isHidden = false
        t.hpFill.isHidden = false
    }

    func updateProjectiles(dt: CGFloat) {
        var keep: [Projectile] = []
        for p in projectiles {
            guard let t = p.target, !t.dead else {
                p.node.removeFromParent()
                continue
            }
            let dx = t.pos.x - p.pos.x
            let dy = t.pos.y - p.pos.y
            let d = hypot(dx, dy)
            let step: CGFloat = 320 * dt
            if d <= max(step, 6) {
                applyDamage(t, p.dmg, source: p.source)
                p.node.removeFromParent()
                continue
            }
            p.pos = CGPoint(x: p.pos.x + dx / d * step, y: p.pos.y + dy / d * step)
            p.node.position = p.pos
            keep.append(p)
        }
        projectiles = keep
    }

    func separate() {
        let movers = entities.filter { !$0.dead && !$0.isStructure }
        let structures = entities.filter { !$0.dead && $0.isStructure }
        if movers.count > 1 {
            for i in 0..<(movers.count - 1) {
                for j in (i + 1)..<movers.count {
                    let a = movers[i], b = movers[j]
                    if a.flying != b.flying { continue }
                    let dx = b.pos.x - a.pos.x
                    let dy = b.pos.y - a.pos.y
                    let d = max(hypot(dx, dy), 0.01)
                    let minD = a.radius + b.radius
                    if d < minD {
                        let push = (minD - d) / 2
                        shift(a, -dx / d * push, -dy / d * push)
                        shift(b, dx / d * push, dy / d * push)
                    }
                }
            }
        }
        for m in movers where !m.flying {
            for s in structures {
                let dx = m.pos.x - s.pos.x
                let dy = m.pos.y - s.pos.y
                let d = max(hypot(dx, dy), 0.01)
                let minD = m.radius + s.radius
                if d < minD {
                    shift(m, dx / d * (minD - d), dy / d * (minD - d))
                }
            }
        }
    }

    func shift(_ e: Entity, _ dx: CGFloat, _ dy: CGFloat) {
        let np = CGPoint(x: min(max(e.pos.x + dx, 8), W - 8), y: min(max(e.pos.y + dy, arenaBottom + 8), H - 8))
        if e.flying || !illegalRiver(np) { e.pos = np }
    }

    func cleanup() {
        for e in entities {
            if e.dead {
                if e.isTower { towerDestroyed(e) }
                poof(at: e.pos, big: e.isTower)
                e.node.removeFromParent()
            } else {
                e.node.position = e.pos
                e.node.zPosition = e.flying ? 50 : 10 + (H - e.pos.y) * 0.01
                let ratio = max(0, e.hp / e.maxHp)
                e.hpFill.size = CGSize(width: e.barWidth * ratio, height: 4)
            }
        }
        entities.removeAll { $0.dead }
    }

    func towerDestroyed(_ t: Entity) {
        let winner = 1 - t.team
        if t.isKing {
            crowns[winner] = 3
            pendingEnd = true
            return
        }
        crowns[winner] = min(3, crowns[winner] + 1)
        for k in entities where k.team == t.team && k.isKing { k.active = true }
        if t.team == 0 {
            if t.pos.x < W / 2 { lostLeft = true } else { lostRight = true }
        }
        if overtime { pendingEnd = true }
    }

    func poof(at p: CGPoint, big: Bool) {
        for _ in 0..<(big ? 14 : 6) {
            let s = Art.circle(CGFloat.random(in: 2...(big ? 6 : 3.5)), fill: UIColor(red: 0.95, green: 0.85, blue: 0.6, alpha: 0.9))
            s.position = p
            s.zPosition = 70
            fx.addChild(s)
            let a = CGFloat.random(in: 0...(2 * .pi))
            let r = CGFloat.random(in: 12...(big ? 46 : 22))
            s.run(SKAction.sequence([
                SKAction.group([SKAction.moveBy(x: cos(a) * r, y: sin(a) * r, duration: 0.4), SKAction.fadeOut(withDuration: 0.45)]),
                SKAction.removeFromParent()
            ]))
        }
    }

    func updateUI() {
        let w = 270 * elixir[0] / 10
        elixirFill.size = CGSize(width: max(w, 0.1), height: 14)
        elixirLabel.text = "\(Int(elixir[0]))"
        let secs = max(0, Int(ceil(timeLeft)))
        timeLabel.text = (overtime ? "SUPPL. " : "") + String(format: "%d:%02d", secs / 60, secs % 60)
        timeLabel.fontColor = (overtime || timeLeft < 60) ? UIColor(red: 1, green: 0.8, blue: 0.3, alpha: 1) : .white
        scoreLabel.text = "Tu \(crowns[0])  –  \(crowns[1]) Bot"
        for (i, slot) in cardSlots.enumerated() where i < hands[0].count {
            slot.alpha = elixir[0] >= CGFloat(hands[0][i].cost) ? 1.0 : 0.45
        }
    }

    func flash(_ text: String) {
        let l = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        l.text = text
        l.fontSize = 15
        l.fontColor = .white
        l.position = CGPoint(x: W / 2, y: riverY + 40)
        l.zPosition = 90
        let bg = SKShapeNode(rectOf: CGSize(width: 330, height: 30), cornerRadius: 15)
        bg.fillColor = UIColor(white: 0, alpha: 0.5)
        bg.strokeColor = .clear
        bg.position = CGPoint(x: 0, y: 5)
        bg.zPosition = -1
        l.addChild(bg)
        fx.addChild(l)
        l.run(SKAction.sequence([SKAction.wait(forDuration: 1.6), SKAction.fadeOut(withDuration: 0.4), SKAction.removeFromParent()]))
    }

    // MARK: - Bot

    func botThink() {
        let hand = hands[1]
        func afford(_ c: CardDef) -> Bool { return CGFloat(c.cost) <= elixir[1] }
        func find(_ ids: [String]) -> Int? {
            for id in ids {
                if let i = hand.firstIndex(where: { $0.id == id && afford($0) }) { return i }
            }
            return nil
        }

        let threats = entities.filter { $0.team == 0 && !$0.dead && !$0.isStructure && $0.pos.y > riverY - 60 }
        if let th = threats.max(by: { $0.pos.y < $1.pos.y }) {
            let near = threats.filter { dist($0.pos, th.pos) < 60 }
            var pick: Int?
            if near.count >= 3 { pick = find(["onda", "scimmia", "bagnino"]) }
            if pick == nil && th.flying { pick = find(["scimmia", "gabbiani", "castello"]) }
            if pick == nil && th.maxHp > 500 { pick = find(["granchi", "castello", "bagnino", "gabbiani"]) }
            if pick == nil { pick = find(["bagnino", "scimmia", "granchi", "gabbiani", "castello"]) }
            guard let i = pick else { return }
            let c = hand[i]
            var p: CGPoint
            if c.isSpell {
                p = th.pos
            } else if c.isBuilding {
                p = CGPoint(x: W / 2 + (th.pos.x < W / 2 ? -40 : 40), y: 600)
            } else {
                p = CGPoint(x: th.pos.x + CGFloat.random(in: -20...20), y: th.pos.y + 50)
            }
            play(team: 1, index: i, at: clampBot(p, c))
            return
        }

        if elixir[1] >= 8.5 || (elixir[1] >= 6 && Int.random(in: 0..<5) == 0) {
            let order = ["nonna", "surfista", "bagnino", "gabbiani", "granchi", "scimmia"].shuffled()
            guard let i = find(order) else { return }
            let c = hand[i]
            let towers = entities.filter { $0.team == 0 && $0.isTower && !$0.isKing && !$0.dead }
            var laneX: CGFloat = Bool.random() ? bridgeXs[0] : bridgeXs[1]
            if let soft = towers.min(by: { $0.hp < $1.hp }), soft.hp < soft.maxHp * 0.8 {
                laneX = soft.pos.x < W / 2 ? bridgeXs[0] : bridgeXs[1]
            }
            let y: CGFloat = c.id == "nonna" ? H - 70 : riverY + 70
            play(team: 1, index: i, at: clampBot(CGPoint(x: laneX, y: y), c))
        }
    }

    func clampBot(_ p: CGPoint, _ c: CardDef) -> CGPoint {
        if c.isSpell { return CGPoint(x: min(max(p.x, 10), W - 10), y: min(max(p.y, arenaBottom + 10), H - 10)) }
        return CGPoint(x: min(max(p.x, 12), W - 12), y: min(max(p.y, riverY + 22), H - 14))
    }

    // MARK: - Input

    func validDeploy(_ c: CardDef, _ p: CGPoint) -> Bool {
        if p.x < 6 || p.x > W - 6 || p.y < arenaBottom + 8 || p.y > H - 40 { return false }
        if c.isSpell { return true }
        if p.y <= riverY - 20 { return true }
        // Tasca: se hai abbattuto l'ombrellone di una corsia puoi schierare più avanti
        let left = p.x < W / 2
        let laneDown = !entities.contains { $0.team == 1 && $0.isTower && !$0.isKing && !$0.dead && ($0.pos.x < W / 2) == left }
        return laneDown && p.y <= riverY + 120 && !illegalRiver(p)
    }

    func showZone(for c: CardDef) {
        zone?.removeFromParent()
        let z = SKNode()
        z.zPosition = 5
        if c.isSpell {
            let r = SKSpriteNode(color: UIColor(white: 1, alpha: 0.12), size: CGSize(width: W, height: H - arenaBottom - 40))
            r.position = CGPoint(x: W / 2, y: arenaBottom + (H - arenaBottom - 40) / 2)
            z.addChild(r)
        } else {
            let h = riverY - 20 - arenaBottom
            let r = SKSpriteNode(color: UIColor(white: 1, alpha: 0.18), size: CGSize(width: W, height: h))
            r.position = CGPoint(x: W / 2, y: arenaBottom + h / 2)
            z.addChild(r)
            for left in [true, false] {
                let laneDown = !entities.contains { $0.team == 1 && $0.isTower && !$0.isKing && !$0.dead && ($0.pos.x < W / 2) == left }
                if laneDown {
                    let pocket = SKSpriteNode(color: UIColor(white: 1, alpha: 0.18), size: CGSize(width: W / 2, height: 140))
                    pocket.position = CGPoint(x: left ? W / 4 : W * 0.75, y: riverY + 50)
                    z.addChild(pocket)
                }
            }
        }
        world.addChild(z)
        zone = z
    }

    func clearSelection() {
        selected = nil
        ghost?.removeFromParent()
        ghost = nil
        zone?.removeFromParent()
        zone = nil
        refreshHand()
    }

    func cardIndex(at p: CGPoint) -> Int? {
        guard p.y < arenaBottom - 8 else { return nil }
        for (i, slot) in cardSlots.enumerated() where abs(p.x - slot.position.x) < 36 && i < hands[0].count {
            return i
        }
        return nil
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let p = touch.location(in: self)
        if phase != .playing {
            if nodes(at: p).contains(where: { $0.name == "btn" }) { startGame() }
            return
        }
        if let i = cardIndex(at: p) {
            ghost?.removeFromParent()
            selected = i
            let c = hands[0][i]
            let g = Art.unit(c, team: 0)
            g.alpha = 0.6
            g.zPosition = 75
            g.position = p
            g.isHidden = true
            fx.addChild(g)
            ghost = g
            showZone(for: c)
            refreshHand()
        } else if let i = selected, p.y >= arenaBottom {
            tryDeploy(i, at: p)
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard phase == .playing, let touch = touches.first, let i = selected, let g = ghost, i < hands[0].count else { return }
        let p = touch.location(in: self)
        g.position = CGPoint(x: p.x, y: p.y + 24)
        g.isHidden = p.y < arenaBottom
        g.alpha = validDeploy(hands[0][i], g.position) ? 0.7 : 0.25
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard phase == .playing, let touch = touches.first, let i = selected else { return }
        let p = touch.location(in: self)
        if p.y >= arenaBottom, let g = ghost, !g.isHidden {
            tryDeploy(i, at: g.position)
        } else {
            ghost?.isHidden = true
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        ghost?.isHidden = true
    }

    func tryDeploy(_ i: Int, at p: CGPoint) {
        guard i < hands[0].count else { return }
        let c = hands[0][i]
        if elixir[0] < CGFloat(c.cost) {
            flash("Ghiaccioli insufficienti")
            return
        }
        if !validDeploy(c, p) {
            flash("Schiera sulla tua metà di spiaggia")
            return
        }
        play(team: 0, index: i, at: p)
        clearSelection()
    }

    // MARK: - Fine partita e coach

    func endGame() {
        phase = .over
        clearSelection()
        let title: String
        if crowns[0] > crowns[1] { title = "VITTORIA!" }
        else if crowns[0] < crowns[1] { title = "SCONFITTA" }
        else { title = "PAREGGIO" }
        let tips = coachTips().map { "• " + $0 }.joined(separator: "\n")
        showOverlay(title: title,
                    subtitle: "Corone: tu \(crowns[0]) – bot \(crowns[1])",
                    body: "Il coach dice:\n" + tips,
                    button: "RIVINCITA")
    }

    func coachTips() -> [String] {
        var tips: [String] = []
        if leak > 6 {
            tips.append("Sei rimasto a 10 ghiaccioli per \(Int(leak)) secondi: circa \(Int(leak / 2.8)) ghiaccioli sprecati. Gioca prima che la barra sia piena.")
        }
        let advice: [String: String] = [
            "nonna": "Contro la Nonna usa i Granchi: tanti colpi piccoli battono un tank lento.",
            "surfista": "Il Surfista punta solo gli edifici: un Castello di sabbia al centro lo devia.",
            "gabbiani": "I Gabbiani volano: rispondi con la Scimmia dei cocchi o con un Castello.",
            "granchi": "Contro i Granchi l'Onda li spazza via tutti insieme.",
            "bagnino": "Il Bagnino stordisce al primo colpo: fermalo con i Granchi.",
            "scimmia": "La Scimmia ha pochi punti vita: i Gabbiani la raggiungono in fretta.",
            "onda": "L'Onda fa poco danno alle torri: non serve difendersi, ma non ammassare le truppe.",
            "castello": "Il Castello si sgretola da solo in 30 secondi: a volte basta aspettare."
        ]
        if let worst = damageBy.max(by: { $0.value < $1.value }), let def = Cards.byId(worst.key), let a = advice[worst.key] {
            tips.append("La carta che ti ha fatto più danni è \(def.name). " + a)
        }
        if (played["nonna"] ?? 0) + (played["bagnino"] ?? 0) == 0 {
            tips.append("Non hai giocato tank: metti la Nonna davanti e la Scimmia dietro per una spinta solida.")
        }
        if lostLeft != lostRight {
            tips.append("Hai perso il lettino \(lostLeft ? "sinistro" : "destro"): tieni sempre 3 ghiaccioli per difendere quella corsia.")
        }
        if tips.isEmpty {
            tips.append("Ottima partita! Prova a spingere su una corsia sola subito dopo che il bot ha speso molti ghiaccioli.")
        }
        return Array(tips.prefix(3))
    }
}
