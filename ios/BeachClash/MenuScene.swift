import SpriteKit
import UIKit

// Progressi del giocatore salvati sul telefono
enum Profile {
    static let arenas: [(name: String, trophies: Int)] = [
        ("Lido di Paese", 0), ("Pineta", 300), ("Scogliera", 600), ("Porto", 1000),
        ("Spiaggia Libera", 1400), ("Isola", 1800), ("Lido VIP", 2300), ("Costa Smeralda", 3000)
    ]
    static var trophies: Int {
        get { return UserDefaults.standard.integer(forKey: "trophies") }
        set { UserDefaults.standard.set(max(0, newValue), forKey: "trophies") }
    }
    static var wins: Int {
        get { return UserDefaults.standard.integer(forKey: "wins") }
        set { UserDefaults.standard.set(newValue, forKey: "wins") }
    }
    static var losses: Int {
        get { return UserDefaults.standard.integer(forKey: "losses") }
        set { UserDefaults.standard.set(newValue, forKey: "losses") }
    }
    static var deck: [String] {
        get {
            if let saved = UserDefaults.standard.stringArray(forKey: "deck"), saved.count == 8,
               saved.allSatisfy({ Cards.byId($0) != nil }) { return saved }
            return Cards.defaultDeck
        }
        set { UserDefaults.standard.set(newValue, forKey: "deck") }
    }
    static var arenaIndex: Int {
        var idx = 0
        for (i, a) in arenas.enumerated() where trophies >= a.trophies { idx = i }
        return idx
    }
}

// Testo con contorno spesso, stile "cartoon"
func outlinedLabel(_ text: String, size: CGFloat, fill: UIColor, stroke: UIColor = UIColor(red: 0.13, green: 0.10, blue: 0.12, alpha: 1),
                   thickness: CGFloat = 2.5) -> SKNode {
    let n = SKNode()
    let offsets: [CGPoint] = [CGPoint(x: -1, y: 0), CGPoint(x: 1, y: 0), CGPoint(x: 0, y: -1), CGPoint(x: 0, y: 1),
                              CGPoint(x: -0.7, y: -0.7), CGPoint(x: 0.7, y: -0.7), CGPoint(x: -0.7, y: 0.7), CGPoint(x: 0.7, y: 0.7)]
    let drop = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    drop.text = text
    drop.fontSize = size
    drop.fontColor = stroke
    drop.verticalAlignmentMode = .center
    drop.position = CGPoint(x: 0, y: -thickness * 1.4)
    n.addChild(drop)
    for o in offsets {
        let l = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        l.text = text
        l.fontSize = size
        l.fontColor = stroke
        l.verticalAlignmentMode = .center
        l.position = CGPoint(x: o.x * thickness, y: o.y * thickness)
        n.addChild(l)
    }
    let main = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    main.text = text
    main.fontSize = size
    main.fontColor = fill
    main.verticalAlignmentMode = .center
    main.name = "main"
    n.addChild(main)
    // sfumatura: parte alta più chiara, come le scritte dei giochi
    if size >= 22 {
        let crop = SKCropNode()
        let mask = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        mask.text = text
        mask.fontSize = size
        mask.verticalAlignmentMode = .center
        crop.maskNode = mask
        let top = SKSpriteNode(color: UIColor(white: 1, alpha: 0.45), size: CGSize(width: size * CGFloat(text.count), height: size * 0.42))
        top.anchorPoint = CGPoint(x: 0.5, y: 0)
        top.position = CGPoint(x: 0, y: size * 0.02)
        crop.addChild(top)
        let bottom = SKSpriteNode(color: UIColor(white: 0, alpha: 0.18), size: CGSize(width: size * CGFloat(text.count), height: size * 0.5))
        bottom.anchorPoint = CGPoint(x: 0.5, y: 1)
        bottom.position = CGPoint(x: 0, y: -size * 0.12)
        crop.addChild(bottom)
        n.addChild(crop)
    }
    return n
}

func chunkyButton(_ text: String, name: String, color: UIColor, size: CGSize, fontSize: CGFloat = 20) -> SKNode {
    let n = SKNode()
    n.name = name
    let base = SKShapeNode(rectOf: size, cornerRadius: size.height * 0.32)
    base.fillColor = color.darker(0.55)
    base.strokeColor = UIColor(red: 0.13, green: 0.10, blue: 0.12, alpha: 1)
    base.lineWidth = 2
    base.position = CGPoint(x: 0, y: -5)
    base.name = name
    n.addChild(base)
    let top = SKShapeNode(rectOf: size, cornerRadius: size.height * 0.32)
    top.fillColor = color
    top.strokeColor = UIColor(red: 0.13, green: 0.10, blue: 0.12, alpha: 1)
    top.lineWidth = 2
    top.name = name
    n.addChild(top)
    let gloss = SKShapeNode(rectOf: CGSize(width: size.width - 14, height: size.height * 0.36), cornerRadius: size.height * 0.18)
    gloss.fillColor = UIColor(white: 1, alpha: 0.3)
    gloss.strokeColor = .clear
    gloss.position = CGPoint(x: 0, y: size.height * 0.2)
    gloss.name = name
    n.addChild(gloss)
    let l = outlinedLabel(text, size: fontSize, fill: .white, thickness: 1.8)
    l.position = CGPoint(x: 0, y: 1)
    l.name = name
    for c in l.children { c.name = name }
    n.addChild(l)
    return n
}

func pressAnimation(_ node: SKNode?) {
    node?.run(SKAction.sequence([SKAction.scale(to: 0.92, duration: 0.06), SKAction.scale(to: 1.0, duration: 0.1)]))
}

final class MenuScene: SKScene {
    enum Tab { case deck, battle, missions, rules }
    var tab: Tab = .battle
    let content = SKNode()
    var navButtons: [Tab: SKNode] = [:]
    var deckIds: [String] = Profile.deck
    var deckInfo = ""
    var page = 0
    let perPage = 20

    override func didMove(to view: SKView) {
        backgroundColor = UIColor(red: 0.05, green: 0.27, blue: 0.34, alpha: 1)
        buildBackground()
        addChild(content)
        content.zPosition = 20
        buildTopBar()
        buildNav()
        show(.battle, animated: false)
    }

    // MARK: Sfondo animato

    func buildBackground() {
        let sky = SKSpriteNode(texture: Sprites.make("menu-sky", CGSize(width: W, height: 330)) { g, s in
            if let gr = Sprites.gradient([UIColor(red: 0.30, green: 0.68, blue: 0.95, alpha: 1),
                                          UIColor(red: 0.62, green: 0.87, blue: 0.98, alpha: 1),
                                          UIColor(red: 1.0, green: 0.90, blue: 0.75, alpha: 1)], [0, 0.65, 1]) {
                g.drawLinearGradient(gr, start: .zero, end: CGPoint(x: 0, y: s.height), options: [])
            }
        }, size: CGSize(width: W, height: 330))
        sky.anchorPoint = CGPoint(x: 0.5, y: 0)
        sky.position = CGPoint(x: W / 2, y: H - 330)
        addChild(sky)

        // sole con raggi che girano
        let sun = SKNode()
        sun.position = CGPoint(x: 292, y: 640)
        for k in 0..<12 {
            let ray = SKShapeNode(rectOf: CGSize(width: 6, height: 70), cornerRadius: 3)
            ray.fillColor = UIColor(red: 1, green: 0.95, blue: 0.6, alpha: 0.35)
            ray.strokeColor = .clear
            ray.zRotation = CGFloat(k) * .pi / 6
            sun.addChild(ray)
        }
        sun.run(SKAction.repeatForever(SKAction.rotate(byAngle: .pi * 2, duration: 30)))
        let disc = Art.circle(26, fill: UIColor(red: 1, green: 0.88, blue: 0.35, alpha: 1), stroke: UIColor(red: 1, green: 0.7, blue: 0.2, alpha: 1), width: 3)
        disc.position = sun.position
        addChild(sun)
        addChild(disc)

        // nuvole
        for (i, y) in [600.0, 660.0].enumerated() {
            let cloud = SKNode()
            for (dx, r) in [(-18.0, 14.0), (0.0, 20.0), (20.0, 15.0), (36.0, 10.0)] {
                let puffNode = Art.circle(CGFloat(r), fill: UIColor(white: 1, alpha: 0.9))
                puffNode.position = CGPoint(x: CGFloat(dx), y: 0)
                cloud.addChild(puffNode)
            }
            cloud.position = CGPoint(x: CGFloat(i) * 200 - 60, y: CGFloat(y))
            addChild(cloud)
            let dur = Double(40 + i * 15)
            cloud.run(SKAction.repeatForever(SKAction.sequence([
                SKAction.moveTo(x: W + 80, duration: dur * Double(W + 80 - cloud.position.x) / Double(W + 160)),
                SKAction.moveTo(x: -80, duration: 0),
                SKAction.moveTo(x: W + 80, duration: dur)])))
        }

        // mare a strati
        let seaColors = [UIColor(red: 0.12, green: 0.55, blue: 0.80, alpha: 1), UIColor(red: 0.16, green: 0.66, blue: 0.86, alpha: 1),
                         UIColor(red: 0.30, green: 0.80, blue: 0.90, alpha: 1)]
        for (i, col) in seaColors.enumerated() {
            let y = 520 - CGFloat(i) * 26
            let p = CGMutablePath()
            p.move(to: CGPoint(x: -40, y: 0))
            var x: CGFloat = -40
            while x < W + 40 {
                p.addQuadCurve(to: CGPoint(x: x + 40, y: 0), control: CGPoint(x: x + 20, y: 7))
                x += 40
            }
            p.addLine(to: CGPoint(x: W + 40, y: -120))
            p.addLine(to: CGPoint(x: -40, y: -120))
            p.closeSubpath()
            let wave = SKShapeNode(path: p)
            wave.fillColor = col
            wave.strokeColor = UIColor(white: 1, alpha: 0.7)
            wave.lineWidth = 2
            wave.position = CGPoint(x: 0, y: y)
            wave.zPosition = CGFloat(i)
            addChild(wave)
            let dx: CGFloat = i % 2 == 0 ? 20 : -20
            wave.run(SKAction.repeatForever(SKAction.sequence([
                SKAction.moveBy(x: dx, y: 3, duration: 2.0 + Double(i) * 0.4),
                SKAction.moveBy(x: -dx, y: -3, duration: 2.0 + Double(i) * 0.4)])))
        }

        // spiaggia
        let sand = SKSpriteNode(texture: Sprites.make("menu-sand", CGSize(width: W, height: 470)) { g, s in
            if let gr = Sprites.gradient([UIColor(red: 0.99, green: 0.90, blue: 0.68, alpha: 1),
                                          UIColor(red: 0.93, green: 0.78, blue: 0.52, alpha: 1)], [0, 1]) {
                g.drawLinearGradient(gr, start: .zero, end: CGPoint(x: 0, y: s.height), options: [])
            }
            UIColor(red: 0.85, green: 0.70, blue: 0.46, alpha: 0.5).setStroke()
            for _ in 0..<70 {
                let x = CGFloat.random(in: 0...s.width), y = CGFloat.random(in: 10...s.height)
                let p = UIBezierPath()
                p.move(to: CGPoint(x: x, y: y))
                p.addQuadCurve(to: CGPoint(x: x + 16, y: y), controlPoint: CGPoint(x: x + 8, y: y - 3))
                p.lineWidth = 1.2
                p.stroke()
            }
        }, size: CGSize(width: W, height: 470))
        sand.anchorPoint = CGPoint(x: 0.5, y: 0)
        sand.position = CGPoint(x: W / 2, y: 0)
        sand.zPosition = 5
        addChild(sand)
        let foam = SKShapeNode(rectOf: CGSize(width: W, height: 6), cornerRadius: 3)
        foam.fillColor = UIColor(white: 1, alpha: 0.8)
        foam.strokeColor = .clear
        foam.position = CGPoint(x: W / 2, y: 470)
        foam.zPosition = 6
        addChild(foam)
        foam.run(SKAction.repeatForever(SKAction.sequence([SKAction.moveBy(x: 0, y: 5, duration: 1.6), SKAction.moveBy(x: 0, y: -5, duration: 1.6)])))

        // palme che oscillano
        for (x, flip) in [(CGFloat(18), CGFloat(1)), (CGFloat(W - 18), CGFloat(-1))] {
            let palm = SKSpriteNode(texture: Sprites.palm())
            palm.size = CGSize(width: 130, height: 200)
            palm.anchorPoint = CGPoint(x: 0.2, y: 0)
            palm.xScale = flip
            palm.position = CGPoint(x: x, y: 410)
            palm.zPosition = 7
            addChild(palm)
            palm.run(SKAction.repeatForever(SKAction.sequence([
                SKAction.rotate(toAngle: -0.04 * flip, duration: 2.2), SKAction.rotate(toAngle: 0.03 * flip, duration: 2.2)])))
        }

        // gabbiani che attraversano il cielo
        run(SKAction.repeatForever(SKAction.sequence([SKAction.wait(forDuration: 4, withRange: 3), SKAction.run { [weak self] in self?.flyGull() }])))
    }

    func flyGull() {
        guard let d = Cards.byId("gabbiani") else { return }
        let gull = Art.unit(d, team: 0, withBase: false)
        gull.setScale(1.3)
        gull.zRotation = -.pi / 2
        let y = CGFloat.random(in: 560...700)
        gull.position = CGPoint(x: -30, y: y)
        gull.zPosition = 8
        addChild(gull)
        gull.run(SKAction.sequence([SKAction.move(to: CGPoint(x: W + 30, y: y + CGFloat.random(in: -40...40)), duration: 7), SKAction.removeFromParent()]))
    }

    // MARK: Barra in alto e navigazione

    let trophyLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    let coinLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")

    func buildTopBar() {
        let bar = SKShapeNode(rectOf: CGSize(width: W - 20, height: 38), cornerRadius: 19)
        bar.fillColor = UIColor(white: 0, alpha: 0.35)
        bar.strokeColor = UIColor(white: 1, alpha: 0.4)
        bar.position = CGPoint(x: W / 2, y: H - 30)
        bar.zPosition = 30
        addChild(bar)
        let trophy = SKSpriteNode(texture: Sprites.trophy())
        trophy.size = CGSize(width: 24, height: 26)
        trophy.position = CGPoint(x: 34, y: H - 30)
        trophy.zPosition = 31
        addChild(trophy)
        trophyLabel.text = "\(Profile.trophies)"
        trophyLabel.fontSize = 18
        trophyLabel.horizontalAlignmentMode = .left
        trophyLabel.verticalAlignmentMode = .center
        trophyLabel.position = CGPoint(x: 52, y: H - 30)
        trophyLabel.zPosition = 31
        addChild(trophyLabel)
        coinLabel.text = "🐚 \(Missions.coins)"
        coinLabel.fontSize = 16
        coinLabel.verticalAlignmentMode = .center
        coinLabel.position = CGPoint(x: W / 2, y: H - 30)
        coinLabel.zPosition = 31
        addChild(coinLabel)
        let rec = SKLabelNode(fontNamed: "AvenirNext-Bold")
        rec.text = "V \(Profile.wins)  ·  S \(Profile.losses)"
        rec.fontSize = 14
        rec.fontColor = UIColor(white: 1, alpha: 0.9)
        rec.horizontalAlignmentMode = .right
        rec.verticalAlignmentMode = .center
        rec.position = CGPoint(x: W - 28, y: H - 30)
        rec.zPosition = 31
        addChild(rec)
    }

    func buildNav() {
        let bar = SKShapeNode(rectOf: CGSize(width: W, height: 74))
        bar.fillColor = UIColor(red: 0.05, green: 0.22, blue: 0.30, alpha: 0.97)
        bar.strokeColor = .clear
        bar.position = CGPoint(x: W / 2, y: 37)
        bar.zPosition = 30
        addChild(bar)
        let rim = SKSpriteNode(color: UIColor(red: 0.97, green: 0.87, blue: 0.64, alpha: 1), size: CGSize(width: W, height: 3))
        rim.position = CGPoint(x: W / 2, y: 74)
        rim.zPosition = 31
        addChild(rim)
        let items: [(Tab, String, String, CGFloat)] = [(.deck, "Mazzo", "navDeck", 45), (.battle, "Battaglia", "navBattle", 135),
                                                       (.missions, "Missioni", "navMissions", 225), (.rules, "Regole", "navRules", 315)]
        for (t, title, name, x) in items {
            let n = SKNode()
            n.position = CGPoint(x: x, y: 37)
            n.zPosition = 32
            n.name = name
            let bg = SKShapeNode(rectOf: CGSize(width: 84, height: 62), cornerRadius: 14)
            bg.fillColor = UIColor(white: 1, alpha: 0.001)
            bg.strokeColor = .clear
            bg.name = name
            n.addChild(bg)
            let icon: SKNode
            switch t {
            case .deck:
                let c = SKSpriteNode(texture: Sprites.cardBackground(rarity: 1))
                c.size = CGSize(width: 22, height: 28)
                icon = c
            case .battle:
                let c = SKSpriteNode(texture: Sprites.umbrella(team: 1, radius: 19))
                c.size = CGSize(width: 32, height: 32)
                icon = c
            case .missions:
                let c = SKLabelNode(text: "🐚")
                c.fontSize = 24
                c.verticalAlignmentMode = .center
                icon = c
            case .rules:
                let c = SKSpriteNode(texture: Sprites.trophy())
                c.size = CGSize(width: 24, height: 26)
                icon = c
            }
            icon.position = CGPoint(x: 0, y: 9)
            icon.name = name
            n.addChild(icon)
            let l = SKLabelNode(fontNamed: "AvenirNext-Bold")
            l.text = title
            l.fontSize = 12
            l.position = CGPoint(x: 0, y: -24)
            l.name = name
            n.addChild(l)
            addChild(n)
            navButtons[t] = n
        }
    }

    func highlightNav() {
        for (t, n) in navButtons {
            let on = t == tab
            n.run(SKAction.scale(to: on ? 1.12 : 0.95, duration: 0.15))
            n.alpha = on ? 1 : 0.6
            n.childNode(withName: "sel")?.removeFromParent()
            if on {
                let sel = SKShapeNode(rectOf: CGSize(width: 84, height: 62), cornerRadius: 14)
                sel.fillColor = UIColor(white: 1, alpha: 0.12)
                sel.strokeColor = UIColor(red: 0.97, green: 0.87, blue: 0.64, alpha: 0.8)
                sel.lineWidth = 1.5
                sel.name = "sel"
                sel.zPosition = -1
                n.addChild(sel)
            }
        }
    }

    // MARK: Schermate

    func show(_ t: Tab, animated: Bool = true) {
        tab = t
        highlightNav()
        content.removeAllChildren()
        switch t {
        case .battle: buildBattle()
        case .deck: buildDeck()
        case .rules: buildRules()
        case .missions: buildMissions()
        }
        coinLabel.text = "🐚 \(Missions.coins)"
        if animated {
            content.alpha = 0
            content.position = CGPoint(x: 0, y: -12)
            content.run(SKAction.group([SKAction.fadeIn(withDuration: 0.2), SKAction.moveTo(y: 0, duration: 0.2)]))
        }
    }

    func buildBattle() {
        let logo = SKNode()
        logo.position = CGPoint(x: W / 2, y: 610)
        let l1 = outlinedLabel("BEACH", size: 50, fill: UIColor(red: 1, green: 0.85, blue: 0.25, alpha: 1), thickness: 3.5)
        l1.position = CGPoint(x: 0, y: 28)
        let l2 = outlinedLabel("CLASH", size: 58, fill: UIColor(red: 1, green: 0.42, blue: 0.32, alpha: 1), thickness: 3.5)
        l2.position = CGPoint(x: 0, y: -26)
        logo.addChild(l1)
        logo.addChild(l2)
        logo.zRotation = 0.04
        content.addChild(logo)
        content.run(SKAction.repeatForever(SKAction.sequence([SKAction.wait(forDuration: 0.35), SKAction.run { [weak self] in
            guard let self = self, self.tab == .battle else { return }
            let star = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            star.text = "✦"
            star.fontSize = CGFloat.random(in: 10...18)
            star.fontColor = UIColor(red: 1, green: 0.95, blue: 0.6, alpha: 1)
            star.position = CGPoint(x: W / 2 + CGFloat.random(in: -130...130), y: 610 + CGFloat.random(in: -55...60))
            star.setScale(0)
            star.zPosition = 5
            self.content.addChild(star)
            star.run(SKAction.sequence([SKAction.group([SKAction.scale(to: 1, duration: 0.25), SKAction.rotate(byAngle: 1, duration: 0.6)]),
                                        SKAction.group([SKAction.scale(to: 0, duration: 0.35), SKAction.fadeOut(withDuration: 0.35)]), SKAction.removeFromParent()]))
        }])))
        logo.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.group([SKAction.scale(to: 1.04, duration: 1.2), SKAction.rotate(toAngle: -0.03, duration: 1.2)]),
            SKAction.group([SKAction.scale(to: 1.0, duration: 1.2), SKAction.rotate(toAngle: 0.04, duration: 1.2)])])))

        // pannello arena
        let ai = Profile.arenaIndex
        let arena = Profile.arenas[ai]
        let panel = SKShapeNode(rectOf: CGSize(width: 290, height: 190), cornerRadius: 22)
        panel.fillColor = UIColor(red: 0.05, green: 0.27, blue: 0.34, alpha: 0.88)
        panel.strokeColor = UIColor(red: 0.97, green: 0.87, blue: 0.64, alpha: 1)
        panel.lineWidth = 3
        panel.position = CGPoint(x: W / 2, y: 370)
        content.addChild(panel)
        let an = SKLabelNode(fontNamed: "AvenirNext-Bold")
        an.text = "ARENA \(ai + 1)"
        an.fontSize = 13
        an.fontColor = UIColor(red: 0.97, green: 0.87, blue: 0.64, alpha: 1)
        an.position = CGPoint(x: W / 2, y: 438)
        content.addChild(an)
        let name = outlinedLabel(arena.name, size: 24, fill: .white, thickness: 2)
        name.position = CGPoint(x: W / 2, y: 412)
        content.addChild(name)

        // anteprima: ombrelloni e chiosco
        let preview = SKNode()
        preview.position = CGPoint(x: W / 2, y: 352)
        for (dx, team) in [(-70.0, 0), (70.0, 1)] {
            let u = Art.umbrellaIcon(radius: 19, color: teamColors[team])
            u.position = CGPoint(x: CGFloat(dx), y: 0)
            preview.addChild(u)
            u.run(SKAction.repeatForever(SKAction.rotate(byAngle: CGFloat(dx > 0 ? -1 : 1) * .pi * 2, duration: 14)))
        }
        let vs = outlinedLabel("VS", size: 26, fill: UIColor(red: 1, green: 0.85, blue: 0.25, alpha: 1), thickness: 2.2)
        preview.addChild(vs)
        vs.run(SKAction.repeatForever(SKAction.sequence([SKAction.scale(to: 1.15, duration: 0.5), SKAction.scale(to: 1.0, duration: 0.5)])))
        content.addChild(preview)

        // barra verso la prossima arena
        let barW: CGFloat = 230
        let bg = SKShapeNode(rectOf: CGSize(width: barW, height: 14), cornerRadius: 7)
        bg.fillColor = UIColor(white: 0, alpha: 0.4)
        bg.strokeColor = UIColor(white: 1, alpha: 0.3)
        bg.position = CGPoint(x: W / 2, y: 305)
        content.addChild(bg)
        var progress: CGFloat = 1
        var nextText = "Arena massima raggiunta!"
        if ai + 1 < Profile.arenas.count {
            let next = Profile.arenas[ai + 1]
            progress = CGFloat(Profile.trophies - arena.trophies) / CGFloat(next.trophies - arena.trophies)
            nextText = "Prossima: \(next.name) a \(next.trophies)"
        }
        let fill = SKSpriteNode(color: UIColor(red: 1, green: 0.78, blue: 0.15, alpha: 1), size: CGSize(width: max(1, (barW - 4) * min(1, max(0, progress))), height: 10))
        fill.anchorPoint = CGPoint(x: 0, y: 0.5)
        fill.position = CGPoint(x: W / 2 - barW / 2 + 2, y: 305)
        content.addChild(fill)
        let nt = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        nt.text = nextText
        nt.fontSize = 11
        nt.fontColor = UIColor(white: 1, alpha: 0.85)
        nt.position = CGPoint(x: W / 2, y: 282)
        content.addChild(nt)

        // modalità di gioco
        for (k, (title, name)) in [("Classica", "btnModeClassic"), ("Doppio Ghiaccio", "btnModeDouble")].enumerated() {
            let on = (k == 1) == GameScene.doubleMode
            let b = chunkyButton(title, name: name, color: on ? UIColor(red: 0.2, green: 0.75, blue: 0.4, alpha: 1) : UIColor(white: 0.4, alpha: 1),
                                 size: CGSize(width: 130, height: 34), fontSize: 13)
            b.position = CGPoint(x: W / 2 - 70 + CGFloat(k) * 140, y: 245)
            b.alpha = on ? 1 : 0.75
            content.addChild(b)
        }

        // pulsante battaglia
        let btn = chunkyButton("BATTAGLIA", name: "btnBattle", color: UIColor(red: 1, green: 0.74, blue: 0.12, alpha: 1),
                               size: CGSize(width: 250, height: 70), fontSize: 30)
        btn.position = CGPoint(x: W / 2, y: 180)
        content.addChild(btn)
        btn.run(SKAction.repeatForever(SKAction.sequence([SKAction.scale(to: 1.05, duration: 0.7), SKAction.scale(to: 1.0, duration: 0.7)])))

        // mazzo in breve
        for (i, id) in deckIds.enumerated() {
            guard let d = Cards.byId(id) else { continue }
            let mini = SKSpriteNode(texture: Sprites.unit(d))
            mini.size = CGSize(width: 30, height: 30)
            mini.position = CGPoint(x: W / 2 - 133 + CGFloat(i) * 38, y: 105)
            content.addChild(mini)
            mini.run(SKAction.sequence([SKAction.wait(forDuration: Double(i) * 0.08),
                                        SKAction.repeatForever(SKAction.sequence([SKAction.moveBy(x: 0, y: 3, duration: 0.6), SKAction.moveBy(x: 0, y: -3, duration: 0.6)]))]))
        }
    }

    func cardTile(_ c: CardDef) -> SKNode {
        let n = SKNode()
        let bg = SKSpriteNode(texture: Sprites.cardBackground(rarity: c.rarity))
        bg.size = CGSize(width: 70, height: 88)
        n.addChild(bg)
        let art = SKSpriteNode(texture: Sprites.unit(c))
        let side: CGFloat = 52
        art.size = CGSize(width: side, height: side)
        art.position = CGPoint(x: 0, y: 8)
        n.addChild(art)
        let name = SKLabelNode(fontNamed: "AvenirNext-Bold")
        name.text = c.name
        name.fontSize = c.name.count > 9 ? 8.5 : 10
        name.verticalAlignmentMode = .center
        name.position = CGPoint(x: 0, y: -33)
        n.addChild(name)
        let pop = SKSpriteNode(texture: Sprites.popsicle())
        pop.size = CGSize(width: 18, height: 26)
        pop.position = CGPoint(x: -27, y: 33)
        n.addChild(pop)
        let cost = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        cost.text = "\(c.cost)"
        cost.fontSize = 12
        cost.verticalAlignmentMode = .center
        cost.position = CGPoint(x: -27, y: 35)
        n.addChild(cost)
        return n
    }

    func buildDeck() {
        let panel = SKShapeNode(rectOf: CGSize(width: 340, height: 590), cornerRadius: 22)
        panel.fillColor = UIColor(red: 0.05, green: 0.27, blue: 0.34, alpha: 0.93)
        panel.strokeColor = UIColor(red: 0.97, green: 0.87, blue: 0.64, alpha: 1)
        panel.lineWidth = 3
        panel.position = CGPoint(x: W / 2, y: 385)
        content.addChild(panel)
        let title = outlinedLabel("IL TUO MAZZO", size: 24, fill: UIColor(red: 1, green: 0.85, blue: 0.25, alpha: 1), thickness: 2)
        title.position = CGPoint(x: W / 2, y: 655)
        content.addChild(title)
        let avg = deckIds.compactMap { Cards.byId($0)?.cost }.reduce(0, +)
        let sub = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        sub.text = "\(deckIds.count)/8 carte · costo medio \(deckIds.isEmpty ? "0" : String(format: "%.1f", Double(avg) / Double(deckIds.count)))"
        sub.fontSize = 13
        sub.fontColor = deckIds.count == 8 ? .white : UIColor(red: 1, green: 0.8, blue: 0.3, alpha: 1)
        sub.position = CGPoint(x: W / 2, y: 627)
        content.addChild(sub)

        let pages = (Cards.all.count + perPage - 1) / perPage
        page = min(page, pages - 1)
        let slice = Array(Cards.all.enumerated()).filter { $0.offset / perPage == page }.map { $0.element }
        for (i, c) in slice.enumerated() {
            let col = i % 5, row = i / 5
            let tile = cardTile(c)
            tile.setScale(0.85)
            tile.position = CGPoint(x: W / 2 - 128 + CGFloat(col) * 64, y: 568 - CGFloat(row) * 84)
            let chosen = deckIds.contains(c.id)
            tile.alpha = chosen ? 1 : 0.4
            if chosen {
                let tick = Art.circle(10, fill: UIColor(red: 0.2, green: 0.8, blue: 0.4, alpha: 1), stroke: .white, width: 2)
                tick.position = CGPoint(x: 28, y: 38)
                let t = SKLabelNode(fontNamed: "AvenirNext-Heavy")
                t.text = "✓"
                t.fontSize = 12
                t.verticalAlignmentMode = .center
                tick.addChild(t)
                tile.addChild(tick)
            }
            let hit = SKShapeNode(rectOf: CGSize(width: 72, height: 90), cornerRadius: 10)
            hit.fillColor = UIColor(white: 1, alpha: 0.001)
            hit.strokeColor = .clear
            hit.name = "deck:" + c.id
            hit.zPosition = 5
            tile.addChild(hit)
            content.addChild(tile)
        }
        // pagine
        for (name, x, symbol) in [("btnPrev", W / 2 - 110, "‹"), ("btnNext", W / 2 + 110, "›")] {
            let enabled = name == "btnPrev" ? page > 0 : page < pages - 1
            let b = chunkyButton(symbol, name: name, color: enabled ? UIColor(red: 0.10, green: 0.62, blue: 0.80, alpha: 1) : UIColor(white: 0.45, alpha: 1),
                                 size: CGSize(width: 54, height: 36), fontSize: 26)
            b.position = CGPoint(x: x, y: 228)
            b.alpha = enabled ? 1 : 0.5
            content.addChild(b)
        }
        let pl = SKLabelNode(fontNamed: "AvenirNext-Bold")
        pl.text = "Pagina \(page + 1) di \(pages) · \(Cards.all.count) carte"
        pl.fontSize = 13
        pl.verticalAlignmentMode = .center
        pl.position = CGPoint(x: W / 2, y: 228)
        content.addChild(pl)

        let info = SKLabelNode(fontNamed: "AvenirNext-Medium")
        info.text = deckInfo.isEmpty ? "Tocca una carta per aggiungerla o toglierla. Il mazzo si salva da solo con 8 carte." : deckInfo
        info.fontSize = 12
        info.fontColor = UIColor(white: 1, alpha: 0.92)
        info.numberOfLines = 0
        info.preferredMaxLayoutWidth = 300
        info.verticalAlignmentMode = .top
        info.position = CGPoint(x: W / 2, y: 196)
        content.addChild(info)
    }

    func buildMissions() {
        let panel = SKShapeNode(rectOf: CGSize(width: 340, height: 590), cornerRadius: 22)
        panel.fillColor = UIColor(red: 0.05, green: 0.27, blue: 0.34, alpha: 0.93)
        panel.strokeColor = UIColor(red: 0.97, green: 0.87, blue: 0.64, alpha: 1)
        panel.lineWidth = 3
        panel.position = CGPoint(x: W / 2, y: 385)
        content.addChild(panel)
        let title = outlinedLabel("MISSIONI DEL GIORNO", size: 22, fill: UIColor(red: 1, green: 0.85, blue: 0.25, alpha: 1), thickness: 2)
        title.position = CGPoint(x: W / 2, y: 655)
        content.addChild(title)
        let sub = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        sub.text = "Scelte dall'IA in base al tuo modo di giocare"
        sub.fontSize = 12
        sub.fontColor = UIColor(red: 0.5, green: 1, blue: 0.8, alpha: 1)
        sub.position = CGPoint(x: W / 2, y: 628)
        content.addChild(sub)
        for (i, m) in Missions.current.enumerated() {
            let y = 580 - CGFloat(i) * 78
            let card = SKShapeNode(rectOf: CGSize(width: 310, height: 66), cornerRadius: 14)
            card.fillColor = UIColor(white: 1, alpha: m.claimed ? 0.05 : 0.12)
            card.strokeColor = m.done ? UIColor(red: 0.4, green: 1, blue: 0.5, alpha: 1) : UIColor(white: 1, alpha: 0.25)
            card.lineWidth = 2
            card.position = CGPoint(x: W / 2, y: y)
            content.addChild(card)
            let t = SKLabelNode(fontNamed: "AvenirNext-Bold")
            t.text = m.text
            t.fontSize = 14
            t.horizontalAlignmentMode = .left
            t.position = CGPoint(x: W / 2 - 142, y: y + 8)
            content.addChild(t)
            let barBg = SKShapeNode(rectOf: CGSize(width: 170, height: 10), cornerRadius: 5)
            barBg.fillColor = UIColor(white: 0, alpha: 0.4)
            barBg.strokeColor = .clear
            barBg.position = CGPoint(x: W / 2 - 57, y: y - 14)
            content.addChild(barBg)
            let fill = SKSpriteNode(color: UIColor(red: 1, green: 0.78, blue: 0.15, alpha: 1),
                                    size: CGSize(width: max(1, 168 * CGFloat(m.progress) / CGFloat(max(1, m.target))), height: 8))
            fill.anchorPoint = CGPoint(x: 0, y: 0.5)
            fill.position = CGPoint(x: W / 2 - 141, y: y - 14)
            content.addChild(fill)
            let pr = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
            pr.text = "\(m.progress)/\(m.target)"
            pr.fontSize = 11
            pr.verticalAlignmentMode = .center
            pr.position = CGPoint(x: W / 2 - 57, y: y - 14)
            content.addChild(pr)
            if m.claimed {
                let ok = SKLabelNode(fontNamed: "AvenirNext-Heavy")
                ok.text = "✓ Fatto"
                ok.fontSize = 14
                ok.fontColor = UIColor(red: 0.4, green: 1, blue: 0.5, alpha: 1)
                ok.verticalAlignmentMode = .center
                ok.position = CGPoint(x: W / 2 + 105, y: y)
                content.addChild(ok)
            } else {
                let b = chunkyButton(m.done ? "+\(m.reward) 🐚" : "\(m.reward) 🐚", name: "btnClaim\(i)",
                                     color: m.done ? UIColor(red: 1, green: 0.74, blue: 0.12, alpha: 1) : UIColor(white: 0.4, alpha: 1),
                                     size: CGSize(width: 88, height: 36), fontSize: 13)
                b.position = CGPoint(x: W / 2 + 105, y: y)
                if m.done { b.run(SKAction.repeatForever(SKAction.sequence([SKAction.scale(to: 1.08, duration: 0.4), SKAction.scale(to: 1, duration: 0.4)]))) }
                content.addChild(b)
            }
        }

        let st = outlinedLabel("ASPETTO TORRETTE", size: 18, fill: .white, thickness: 1.6)
        st.position = CGPoint(x: W / 2, y: 330)
        content.addChild(st)
        let note = SKLabelNode(fontNamed: "AvenirNext-Medium")
        note.text = "Solo estetica: nessun vantaggio in partita"
        note.fontSize = 11
        note.fontColor = UIColor(white: 1, alpha: 0.75)
        note.position = CGPoint(x: W / 2, y: 308)
        content.addChild(note)
        let owned = Missions.ownedSkins
        for (k, sk) in Missions.skins.enumerated() {
            let x = W / 2 - 128 + CGFloat(k) * 64
            let tower = SKSpriteNode(texture: Sprites.lifeguardTower(team: 0, color: sk.color))
            tower.size = CGSize(width: 46, height: 62)
            tower.position = CGPoint(x: x, y: 245)
            content.addChild(tower)
            if Missions.skin == k {
                let sel = SKShapeNode(rectOf: CGSize(width: 58, height: 110), cornerRadius: 10)
                sel.strokeColor = UIColor(red: 1, green: 0.85, blue: 0.25, alpha: 1)
                sel.lineWidth = 2.5
                sel.fillColor = UIColor(white: 1, alpha: 0.08)
                sel.position = CGPoint(x: x, y: 228)
                content.addChild(sel)
            }
            let nm = SKLabelNode(fontNamed: "AvenirNext-Bold")
            nm.text = sk.name
            nm.fontSize = 10
            nm.position = CGPoint(x: x, y: 202)
            content.addChild(nm)
            let pl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            pl.text = owned.contains(k) ? (Missions.skin == k ? "In uso" : "Usa") : "\(sk.price) 🐚"
            pl.fontSize = 11
            pl.fontColor = owned.contains(k) ? UIColor(red: 0.5, green: 1, blue: 0.6, alpha: 1) : UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 1)
            pl.position = CGPoint(x: x, y: 184)
            content.addChild(pl)
            let hit = SKShapeNode(rectOf: CGSize(width: 58, height: 110), cornerRadius: 10)
            hit.fillColor = UIColor(white: 1, alpha: 0.001)
            hit.strokeColor = .clear
            hit.position = CGPoint(x: x, y: 228)
            hit.name = "btnSkin\(k)"
            hit.zPosition = 5
            content.addChild(hit)
        }
        let info = SKLabelNode(fontNamed: "AvenirNext-Medium")
        info.text = "Guadagni conchiglie con le missioni e vincendo le partite."
        info.fontSize = 11
        info.fontColor = UIColor(white: 1, alpha: 0.8)
        info.position = CGPoint(x: W / 2, y: 140)
        content.addChild(info)
    }

    func buildRules() {
        let panel = SKShapeNode(rectOf: CGSize(width: 330, height: 560), cornerRadius: 22)
        panel.fillColor = UIColor(red: 0.05, green: 0.27, blue: 0.34, alpha: 0.93)
        panel.strokeColor = UIColor(red: 0.97, green: 0.87, blue: 0.64, alpha: 1)
        panel.lineWidth = 3
        panel.position = CGPoint(x: W / 2, y: 390)
        content.addChild(panel)
        let title = outlinedLabel("COME SI GIOCA", size: 24, fill: UIColor(red: 1, green: 0.85, blue: 0.25, alpha: 1), thickness: 2)
        title.position = CGPoint(x: W / 2, y: 640)
        content.addChild(title)
        let body = SKLabelNode(fontNamed: "AvenirNext-Medium")
        body.text = """
        • Trascina una carta sulla tua metà di spiaggia per schierarla. Tienila premuta per vedere le statistiche.
        • Le carte costano ghiaccioli: si ricaricano da soli e nell'ultimo minuto vanno al doppio.
        • Ogni torretta abbattuta vale una corona. Se cade il bar vinci subito.
        • Se abbatti una torretta puoi schierare più avanti in quella corsia.
        • Vittoria +30 trofei, sconfitta −20: con i trofei sblocchi arene nuove.
        • Dopo ogni partita il coach ti dà consigli.
        • Eroi (Bagnino, Nonna, Squalo, Sirena, Re del Lido): in campo appare il loro tasto abilità.
        • Bandiera bianca in alto a sinistra per arrenderti, faccina in basso a destra per le emote.
        """
        body.fontSize = 14
        body.fontColor = .white
        body.numberOfLines = 0
        body.preferredMaxLayoutWidth = 290
        body.verticalAlignmentMode = .top
        body.position = CGPoint(x: W / 2, y: 610)
        content.addChild(body)

        let bt = outlinedLabel("BILANCIATORE IA", size: 18, fill: UIColor(red: 0.5, green: 1, blue: 0.8, alpha: 1), thickness: 1.6)
        bt.position = CGPoint(x: W / 2, y: 250)
        content.addChild(bt)
        let logL = SKLabelNode(fontNamed: "AvenirNext-Medium")
        let recent = Balance.log.suffix(4)
        logL.text = recent.isEmpty ? "L'IA osserva ogni partita e corregge le carte troppo forti o troppo deboli. Nessuna modifica finora." : recent.map { "• " + $0 }.joined(separator: "\n")
        logL.fontSize = 12
        logL.fontColor = .white
        logL.numberOfLines = 0
        logL.preferredMaxLayoutWidth = 290
        logL.verticalAlignmentMode = .top
        logL.position = CGPoint(x: W / 2, y: 232)
        content.addChild(logL)
    }

    // MARK: Tocchi

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let p = touches.first?.location(in: self) else { return }
        var name: String?
        for n in nodes(at: p) {
            if let nm = n.name, nm.hasPrefix("btn") || nm.hasPrefix("nav") || nm.hasPrefix("deck:") { name = nm; break }
        }
        // i pulsanti contengono figli con lo stesso nome: prendi quello più specifico
        for n in nodes(at: p) {
            if let nm = n.name, nm.hasPrefix("btnClaim") || nm.hasPrefix("btnSkin") { name = nm; break }
        }
        guard let tapped = name else { return }
        switch tapped {
        case "navDeck": show(.deck)
        case "navBattle": show(.battle)
        case "navRules": show(.rules)
        case "navMissions": show(.missions)
        case "btnModeClassic":
            GameScene.doubleMode = false
            show(.battle, animated: false)
        case "btnModeDouble":
            GameScene.doubleMode = true
            show(.battle, animated: false)
        case "btnPrev":
            if page > 0 { page -= 1; show(.deck, animated: false) }
        case "btnNext":
            if (page + 1) * perPage < Cards.all.count { page += 1; show(.deck, animated: false) }
        case "btnBattle":
            if deckIds.count != 8 {
                show(.deck)
                deckInfo = "Completa il mazzo con 8 carte prima di giocare."
                show(.deck, animated: false)
                return
            }
            pressAnimation(content.childNode(withName: "btnBattle"))
            let game = GameScene(size: size)
            game.scaleMode = scaleMode
            game.backgroundColor = backgroundColor
            view?.presentScene(game, transition: SKTransition.doorsOpenHorizontal(withDuration: 0.7))
        default:
            if tapped.hasPrefix("btnClaim"), let i = Int(tapped.dropFirst(8)) {
                let got = Missions.claim(i)
                if got > 0 {
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    let f = outlinedLabel("+\(got) 🐚", size: 30, fill: UIColor(red: 1, green: 0.85, blue: 0.25, alpha: 1), thickness: 2)
                    f.position = p
                    f.zPosition = 50
                    addChild(f)
                    f.run(SKAction.sequence([SKAction.group([SKAction.moveBy(x: 0, y: 60, duration: 0.8), SKAction.fadeOut(withDuration: 0.8)]), SKAction.removeFromParent()]))
                }
                show(.missions, animated: false)
                return
            }
            if tapped.hasPrefix("btnSkin"), let k = Int(tapped.dropFirst(7)) {
                if Missions.ownedSkins.contains(k) {
                    Missions.skin = k
                } else if Missions.coins >= Missions.skins[k].price {
                    Missions.coins -= Missions.skins[k].price
                    Missions.ownedSkins = Missions.ownedSkins + [k]
                    Missions.skin = k
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                }
                show(.missions, animated: false)
                return
            }
            if tapped.hasPrefix("deck:") {
                let id = String(tapped.dropFirst(5))
                guard let c = Cards.byId(id) else { return }
                if let i = deckIds.firstIndex(of: id) {
                    deckIds.remove(at: i)
                } else if deckIds.count < 8 {
                    deckIds.append(id)
                }
                if deckIds.count == 8 { Profile.deck = deckIds }
                let lc = Balance.adjusted(c)
                let stat = lc.isSpell ? "Danni \(Int(lc.dmg))" : "Vita \(Int(lc.hp))\(lc.count > 1 ? "×\(lc.count)" : "") · Danni \(Int(lc.dmg)) · Velocità \(Int(lc.speed))"
                deckInfo = "\(c.name) · \(c.cost) ghiaccioli · \(rarityNames[c.rarity])\n\(c.desc)\n\(stat)"
                show(.deck, animated: false)
            }
        }
    }
}
