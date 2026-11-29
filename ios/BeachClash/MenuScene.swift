import SpriteKit
import UIKit

// Progressi del giocatore salvati sul telefono
enum Profile {
    static let arenas: [(name: String, trophies: Int)] = [
        ("Lido di Paese", 0), ("Pineta", 300), ("Scogliera", 600), ("Porto", 1000),
        ("Spiaggia Libera", 1400), ("Isola", 1800), ("Lido VIP", 2300), ("Costa Smeralda", 3000)
    ]
    /// Arena attuale in base ai trofei (0 = Lido di Paese)
    static var arenaIndex: Int {
        let t = trophies
        return arenas.lastIndex(where: { t >= $0.trophies }) ?? 0
    }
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
    static var deckIndex: Int {
        get { return min(2, max(0, UserDefaults.standard.integer(forKey: "deck_index"))) }
        set { UserDefaults.standard.set(newValue, forKey: "deck_index") }
    }
    static var decks: [[String]] {
        get {
            if let saved = UserDefaults.standard.array(forKey: "decks") as? [[String]], saved.count == 3,
               saved.allSatisfy({ $0.count == 8 && $0.allSatisfy { Cards.byId($0) != nil } }) { return saved }
            var first = Cards.defaultDeck
            if let old = UserDefaults.standard.stringArray(forKey: "deck"), old.count == 8, old.allSatisfy({ Cards.byId($0) != nil }) { first = old }
            return [first,
                    ["paguro", "pistola", "bagnino", "pallavolista", "squalo", "secchiata", "cabina", "zanzare"],
                    ["re", "sirena", "granchi", "fenicottero", "pellicano", "crema", "tromba", "pescatore"]]
        }
        set { UserDefaults.standard.set(newValue, forKey: "decks") }
    }
    static var deck: [String] {
        get { return decks[deckIndex] }
        set {
            var d = decks
            d[deckIndex] = newValue
            decks = d
        }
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
    enum Tab { case shop, deck, news, battle, missions, rules }
    var tab: Tab = .battle
    let content = SKNode()
    var navButtons: [Tab: SKNode] = [:]

    static var contentChecked = false
    override func didMove(to view: SKView) {
        backgroundColor = UIColor(red: 0.05, green: 0.27, blue: 0.34, alpha: 1)
        buildBackground()
        addChild(content)
        content.zPosition = 20
        buildTopBar()
        buildNav()
        buildAehtraChip()
        show(.battle, animated: false)
        NotificationCenter.default.addObserver(self, selector: #selector(aehtraChanged), name: Aehtra.statusChanged, object: nil)
        Aehtra.refresh(force: true) { on in if on { Lines.refresh(); BotBrain.askAehtra() } }
        // aggiornamenti dal server AFFINITY (immagini e animazioni nuove senza reinstallare)
        if !MenuScene.contentChecked {
            MenuScene.contentChecked = true
            Content.sync { [weak self] n in
                guard let self = self, n > 0 else { return }
                self.toast("🌊 Contenuti aggiornati: \(n) novità dal server")
                self.show(self.tab, animated: false)
            }
        }
        run(SKAction.repeatForever(SKAction.sequence([SKAction.wait(forDuration: 30), SKAction.run { Aehtra.refresh(force: true) }])))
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

    // MARK: Aehtra

    let aehtraChip = SKNode()

    @objc func aehtraChanged() {
        buildAehtraChip()
        if tab == .battle || tab == .missions { show(tab, animated: false) }
    }

    func buildAehtraChip() {
        aehtraChip.removeAllChildren()
        aehtraChip.removeFromParent()
        aehtraChip.position = CGPoint(x: W - 70, y: H - 64)
        aehtraChip.zPosition = 31
        aehtraChip.name = "btnAehtraInfo"
        let on = Aehtra.online
        let bg = SKShapeNode(rectOf: CGSize(width: 118, height: 24), cornerRadius: 12)
        bg.fillColor = on ? UIColor(red: 0.10, green: 0.15, blue: 0.35, alpha: 0.9) : UIColor(white: 0, alpha: 0.35)
        bg.strokeColor = on ? UIColor(red: 0.45, green: 0.85, blue: 1, alpha: 1) : UIColor(white: 1, alpha: 0.3)
        bg.lineWidth = 1.5
        bg.name = "btnAehtraInfo"
        aehtraChip.addChild(bg)
        let orb = SKShapeNode(circleOfRadius: 6)
        orb.fillColor = on ? UIColor(red: 0.45, green: 0.85, blue: 1, alpha: 1) : UIColor(white: 0.5, alpha: 1)
        orb.strokeColor = on ? UIColor(red: 1, green: 0.6, blue: 0.2, alpha: 1) : .clear
        orb.lineWidth = 1.5
        orb.glowWidth = on ? 4 : 0
        orb.position = CGPoint(x: -46, y: 0)
        orb.name = "btnAehtraInfo"
        aehtraChip.addChild(orb)
        if on { orb.run(SKAction.repeatForever(SKAction.sequence([SKAction.scale(to: 1.3, duration: 0.7), SKAction.scale(to: 1.0, duration: 0.7)]))) }
        let l = SKLabelNode(fontNamed: "AvenirNext-Bold")
        l.text = on ? "Aehtra attiva" : "Aehtra spenta"
        l.fontSize = 11
        l.fontColor = on ? .white : UIColor(white: 1, alpha: 0.7)
        l.verticalAlignmentMode = .center
        l.position = CGPoint(x: 6, y: 0)
        l.name = "btnAehtraInfo"
        aehtraChip.addChild(l)
        addChild(aehtraChip)
    }

    func toast(_ text: String) {
        let n = SKNode()
        n.zPosition = 80
        n.position = CGPoint(x: W / 2, y: H / 2 + 120)
        let bg = SKShapeNode(rectOf: CGSize(width: 320, height: 60), cornerRadius: 16)
        bg.fillColor = UIColor(red: 0.08, green: 0.12, blue: 0.3, alpha: 0.96)
        bg.strokeColor = UIColor(red: 0.45, green: 0.85, blue: 1, alpha: 1)
        bg.lineWidth = 2
        n.addChild(bg)
        let l = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        l.text = text
        l.fontSize = 13
        l.numberOfLines = 2
        l.preferredMaxLayoutWidth = 300
        l.verticalAlignmentMode = .center
        n.addChild(l)
        n.alpha = 0
        addChild(n)
        n.run(SKAction.sequence([SKAction.fadeIn(withDuration: 0.15), SKAction.wait(forDuration: 2.6), SKAction.fadeOut(withDuration: 0.3), SKAction.removeFromParent()]))
    }

    var loadingNode: SKNode?

    func showLoading(_ text: String) {
        loadingNode?.removeFromParent()
        let o = SKNode()
        o.zPosition = 90
        let dim = SKSpriteNode(color: UIColor(white: 0, alpha: 0.6), size: CGSize(width: W, height: H))
        dim.position = CGPoint(x: W / 2, y: H / 2)
        o.addChild(dim)
        // costellazione luminosa che gira: lo stile di Aehtra
        let core = SKNode()
        core.position = CGPoint(x: W / 2, y: H / 2 + 30)
        for k in 0..<10 {
            let a = CGFloat(k) / 10 * .pi * 2
            let dot = SKShapeNode(circleOfRadius: k % 2 == 0 ? 5 : 3)
            dot.fillColor = k % 2 == 0 ? UIColor(red: 0.45, green: 0.85, blue: 1, alpha: 1) : UIColor(red: 1, green: 0.6, blue: 0.2, alpha: 1)
            dot.strokeColor = .clear
            dot.glowWidth = 4
            dot.position = CGPoint(x: cos(a) * 40, y: sin(a) * 40)
            core.addChild(dot)
        }
        core.run(SKAction.repeatForever(SKAction.rotate(byAngle: .pi * 2, duration: 2.5)))
        o.addChild(core)
        let l = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        l.text = text
        l.fontSize = 15
        l.numberOfLines = 2
        l.preferredMaxLayoutWidth = 290
        l.position = CGPoint(x: W / 2, y: H / 2 - 50)
        o.addChild(l)
        addChild(o)
        loadingNode = o
    }

    func hideLoading() {
        loadingNode?.removeFromParent()
        loadingNode = nil
    }

    func startAehtraChallenge() {
        guard Aehtra.online else {
            toast("Aehtra è spenta: accendila dal pannello del pod per sfidarla.")
            return
        }
        showLoading("✦ Aehtra sta studiando il tuo mazzo\nper costruirne uno che lo batta…")
        let dati: [String: Any] = ["mazzo_giocatore": Profile.deck.compactMap { Cards.byId($0)?.name },
                                   "carteDisponibili": Aehtra.cardList()]
        Aehtra.ask("mazzo", dati: dati) { [weak self] j in
            guard let self = self else { return }
            self.hideLoading()
            var ids: [String] = []
            for id in (j?["mazzo"] as? [String]) ?? [] where Cards.byId(id) != nil && !ids.contains(id) { ids.append(id) }
            // se Aehtra ne propone meno di 8, completa con carte coerenti
            for c in Cards.all.shuffled() where ids.count < 8 && !ids.contains(c.id) && ids.count >= 5 { ids.append(c.id) }
            guard ids.count == 8 else {
                self.toast("Aehtra non ha risposto in tempo. Riprova tra poco.")
                return
            }
            GameScene.aehtraDeck = ids
            GameScene.aehtraPlan = (j?["strategia"] as? String) ?? ""
            let name = (j?["nome"] as? String) ?? "Mazzo di Aehtra"
            self.toast("✦ " + String(name.prefix(40)))
            self.run(SKAction.sequence([SKAction.wait(forDuration: 1.2), SKAction.run { [weak self] in
                guard let self = self else { return }
                let game = GameScene(size: self.size)
                game.scaleMode = self.scaleMode
                game.backgroundColor = self.backgroundColor
                self.view?.presentScene(game, transition: SKTransition.doorsOpenHorizontal(withDuration: 0.7))
            }]))
        }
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
        let items: [(Tab, String, String, CGFloat)] = [(.shop, "Negozio", "navShop", 30), (.deck, "Mazzo", "navDeck", 90), (.battle, "Battaglia", "navBattle", 150),
                                                       (.missions, "Missioni", "navMissions", 210), (.news, "Gazzetta", "navNews", 270), (.rules, "Regole", "navRules", 330)]
        for (t, title, name, x) in items {
            let n = SKNode()
            n.position = CGPoint(x: x, y: 37)
            n.zPosition = 32
            n.name = name
            let bg = SKShapeNode(rectOf: CGSize(width: 58, height: 62), cornerRadius: 14)
            bg.fillColor = UIColor(white: 1, alpha: 0.001)
            bg.strokeColor = .clear
            bg.name = name
            n.addChild(bg)
            let icon: SKNode
            switch t {
            case .shop:
                let c = SKLabelNode(text: "🛍️")
                c.fontSize = 22
                c.verticalAlignmentMode = .center
                icon = c
            case .deck:
                let c = SKSpriteNode(texture: Sprites.cardBackground(rarity: 1))
                c.size = CGSize(width: 22, height: 28)
                icon = c
            case .battle:
                let c = SKSpriteNode(texture: Sprites.umbrella(team: 1, radius: 19))
                c.size = CGSize(width: 32, height: 32)
                icon = c
            case .news:
                let c = SKLabelNode(text: "📰")
                c.fontSize = 22
                c.verticalAlignmentMode = .center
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
            l.fontSize = 10.5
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
                let sel = SKShapeNode(rectOf: CGSize(width: 58, height: 62), cornerRadius: 14)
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
        case .news: buildNews()
        case .shop: buildShop()
        }
        coinLabel.text = "🐚 \(Missions.coins)"
        if animated {
            content.alpha = 0
            content.position = CGPoint(x: 0, y: -12)
            content.run(SKAction.group([SKAction.fadeIn(withDuration: 0.2), SKAction.moveTo(y: 0, duration: 0.2)]))
        }
    }

    func pill(_ text: String, name: String, at p: CGPoint, width: CGFloat, color: UIColor) -> SKNode {
        let n = SKNode()
        n.position = p
        n.name = name
        let bg = SKShapeNode(rectOf: CGSize(width: width, height: 30), cornerRadius: 15)
        bg.fillColor = color
        bg.strokeColor = UIColor(white: 1, alpha: 0.7)
        bg.lineWidth = 1.5
        bg.name = name
        n.addChild(bg)
        let l = SKLabelNode(fontNamed: "AvenirNext-Bold")
        l.text = text
        l.fontSize = 12
        l.verticalAlignmentMode = .center
        l.name = name
        n.addChild(l)
        return n
    }

    func buildBattle() {
        // logo illustrato
        let logo = SKSpriteNode(texture: Sprites.logo())
        logo.size = CGSize(width: 300, height: 140)
        logo.position = CGPoint(x: W / 2, y: 650)
        content.addChild(logo)
        logo.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.group([SKAction.scale(to: 1.03, duration: 1.3), SKAction.rotate(toAngle: -0.02, duration: 1.3)]),
            SKAction.group([SKAction.scale(to: 1.0, duration: 1.3), SKAction.rotate(toAngle: 0.02, duration: 1.3)])])))
        content.run(SKAction.repeatForever(SKAction.sequence([SKAction.wait(forDuration: 0.4), SKAction.run { [weak self] in
            guard let self = self, self.tab == .battle else { return }
            let star = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            star.text = "✦"
            star.fontSize = CGFloat.random(in: 10...18)
            star.fontColor = UIColor(red: 1, green: 0.95, blue: 0.6, alpha: 1)
            star.position = CGPoint(x: W / 2 + CGFloat.random(in: -140...140), y: 650 + CGFloat.random(in: -55...55))
            star.setScale(0)
            star.zPosition = 5
            self.content.addChild(star)
            star.run(SKAction.sequence([SKAction.group([SKAction.scale(to: 1, duration: 0.25), SKAction.rotate(byAngle: 1, duration: 0.6)]),
                                        SKAction.group([SKAction.scale(to: 0, duration: 0.35), SKAction.fadeOut(withDuration: 0.35)]), SKAction.removeFromParent()]))
        }])))

        // livello giocatore e missioni pronte
        let games = Profile.wins + Profile.losses
        let level = 1 + games / 5
        content.addChild(pill("⭐ Livello \(level)  ·  \(games % 5)/5", name: "lvl", at: CGPoint(x: 100, y: 573), width: 150,
                              color: UIColor(red: 0.05, green: 0.27, blue: 0.34, alpha: 0.9)))
        let ready = Missions.current.filter { $0.done && !$0.claimed }.count
        let doneCount = Missions.current.filter { $0.claimed }.count
        let mp = pill(ready > 0 ? "🐚 \(ready) premi da ritirare!" : "📋 Missioni \(doneCount)/3", name: "navMissions", at: CGPoint(x: W - 100, y: 573), width: 160,
                      color: ready > 0 ? UIColor(red: 0.95, green: 0.55, blue: 0.1, alpha: 0.95) : UIColor(red: 0.05, green: 0.27, blue: 0.34, alpha: 0.9))
        if ready > 0 { mp.run(SKAction.repeatForever(SKAction.sequence([SKAction.scale(to: 1.06, duration: 0.4), SKAction.scale(to: 1, duration: 0.4)]))) }
        content.addChild(mp)

        // cartolina dell'arena
        let ai = Profile.arenaIndex
        let arena = Profile.arenas[ai]
        let frame = SKShapeNode(rectOf: CGSize(width: 276, height: 168), cornerRadius: 20)
        frame.fillColor = UIColor(red: 0.97, green: 0.87, blue: 0.64, alpha: 1)
        frame.strokeColor = UIColor(red: 0.13, green: 0.10, blue: 0.12, alpha: 1)
        frame.lineWidth = 2.5
        frame.position = CGPoint(x: W / 2, y: 465)
        content.addChild(frame)
        let crop = SKCropNode()
        let mask = SKShapeNode(rectOf: CGSize(width: 262, height: 154), cornerRadius: 14)
        mask.fillColor = .white
        mask.strokeColor = .clear
        crop.maskNode = mask
        crop.position = CGPoint(x: W / 2, y: 465)
        let mini = SKSpriteNode(texture: Art.arenaTexture())
        mini.size = CGSize(width: 262, height: 466)
        mini.position = CGPoint(x: 0, y: 0)
        crop.addChild(mini)
        let shade = SKSpriteNode(color: UIColor(white: 0, alpha: 0.15), size: CGSize(width: 262, height: 154))
        crop.addChild(shade)
        for (dx, dy, team) in [(-72.0, -38.0, 0), (72.0, -38.0, 0), (-72.0, 50.0, 1), (72.0, 50.0, 1)] {
            let tw = SKSpriteNode(texture: Sprites.lifeguardTower(team: team, color: team == 0 ? Missions.skinColor : nil))
            tw.size = CGSize(width: 40, height: 54)
            tw.position = CGPoint(x: CGFloat(dx), y: CGFloat(dy))
            crop.addChild(tw)
        }
        content.addChild(crop)
        let ribbon = SKShapeNode(rectOf: CGSize(width: 220, height: 34), cornerRadius: 8)
        ribbon.fillColor = UIColor(red: 0.85, green: 0.25, blue: 0.25, alpha: 1)
        ribbon.strokeColor = UIColor(red: 0.13, green: 0.10, blue: 0.12, alpha: 1)
        ribbon.lineWidth = 2
        ribbon.position = CGPoint(x: W / 2, y: 383)
        content.addChild(ribbon)
        let an = outlinedLabel("ARENA \(ai + 1) · \(arena.name.uppercased())", size: 14, fill: .white, thickness: 1.4)
        an.position = CGPoint(x: W / 2, y: 383)
        content.addChild(an)
        ribbon.run(SKAction.repeatForever(SKAction.sequence([SKAction.scale(to: 1.03, duration: 0.9), SKAction.scale(to: 1, duration: 0.9)])))

        // barra verso la prossima arena
        let barW: CGFloat = 220
        let bg = SKShapeNode(rectOf: CGSize(width: barW, height: 14), cornerRadius: 7)
        bg.fillColor = UIColor(white: 0, alpha: 0.4)
        bg.strokeColor = UIColor(white: 1, alpha: 0.3)
        bg.position = CGPoint(x: W / 2 + 14, y: 348)
        content.addChild(bg)
        let tro = SKSpriteNode(texture: Sprites.trophy())
        tro.size = CGSize(width: 20, height: 22)
        tro.position = CGPoint(x: W / 2 - barW / 2 - 6, y: 348)
        content.addChild(tro)
        var progress: CGFloat = 1
        var nextText = "Arena massima raggiunta!"
        if ai + 1 < Profile.arenas.count {
            let next = Profile.arenas[ai + 1]
            progress = CGFloat(Profile.trophies - arena.trophies) / CGFloat(next.trophies - arena.trophies)
            nextText = "\(Profile.trophies) / \(next.trophies) · prossima: \(next.name)"
        }
        let fill = SKSpriteNode(color: UIColor(red: 1, green: 0.78, blue: 0.15, alpha: 1), size: CGSize(width: max(1, (barW - 4) * min(1, max(0, progress))), height: 10))
        fill.anchorPoint = CGPoint(x: 0, y: 0.5)
        fill.position = CGPoint(x: W / 2 + 14 - barW / 2 + 2, y: 348)
        content.addChild(fill)
        let nt = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        nt.text = nextText
        nt.fontSize = 11
        nt.fontColor = UIColor(red: 0.2, green: 0.15, blue: 0.1, alpha: 1)
        nt.position = CGPoint(x: W / 2, y: 324)
        content.addChild(nt)

        // modalità
        for (k, (title, name)) in [("Classica", "btnModeClassic"), ("Doppio Ghiaccio", "btnModeDouble")].enumerated() {
            let on = (k == 1) == GameScene.doubleMode
            let b = chunkyButton(title, name: name, color: on ? UIColor(red: 0.2, green: 0.75, blue: 0.4, alpha: 1) : UIColor(white: 0.45, alpha: 1),
                                 size: CGSize(width: 132, height: 32), fontSize: 13)
            b.position = CGPoint(x: W / 2 - 70 + CGFloat(k) * 140, y: 298)
            b.alpha = on ? 1 : 0.8
            content.addChild(b)
        }

        // pulsante battaglia
        let btn = chunkyButton("BATTAGLIA", name: "btnBattle", color: UIColor(red: 1, green: 0.74, blue: 0.12, alpha: 1),
                               size: CGSize(width: 256, height: 70), fontSize: 30)
        btn.position = CGPoint(x: W / 2, y: 238)
        content.addChild(btn)
        btn.run(SKAction.repeatForever(SKAction.sequence([SKAction.scale(to: 1.05, duration: 0.7), SKAction.scale(to: 1.0, duration: 0.7)])))

        let ae = chunkyButton(Aehtra.online ? "✦ SFIDA AEHTRA" : "✦ AEHTRA SPENTA", name: "btnAehtra",
                              color: Aehtra.online ? UIColor(red: 0.35, green: 0.30, blue: 0.85, alpha: 1) : UIColor(white: 0.4, alpha: 1),
                              size: CGSize(width: 210, height: 36), fontSize: 15)
        ae.position = CGPoint(x: W / 2, y: 178)
        ae.alpha = Aehtra.online ? 1 : 0.7
        content.addChild(ae)

        buildChestSlots()
        // strada dei trofei: tocca la barra dei trofei
        let road = SKShapeNode(rectOf: CGSize(width: 300, height: 44), cornerRadius: 12)
        road.fillColor = UIColor(white: 1, alpha: 0.001)
        road.strokeColor = .clear
        road.position = CGPoint(x: W / 2, y: 340)
        road.name = "btnRoad"
        road.zPosition = 6
        content.addChild(road)
        let n = TrophyRoad.claimable.count
        let rl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        rl.text = n > 0 ? "🎁 \(n) premi da riscattare ›" : "Strada dei trofei ›"
        rl.fontSize = 10
        rl.fontColor = n > 0 ? UIColor(red: 0.4, green: 1, blue: 0.5, alpha: 1) : UIColor(red: 0.97, green: 0.87, blue: 0.64, alpha: 1)
        rl.horizontalAlignmentMode = .right
        rl.position = CGPoint(x: W / 2 + 160, y: 362)
        rl.name = "btnRoad"
        content.addChild(rl)
        if n > 0 { rl.run(SKAction.repeatForever(SKAction.sequence([SKAction.scale(to: 1.1, duration: 0.4), SKAction.scale(to: 1, duration: 0.4)]))) }
    }

    // MARK: Bauli

    func buildChestSlots() {
        let slots = Chests.slots
        for i in 0..<Chests.slotCount {
            let x = W / 2 - 123 + CGFloat(i) * 82
            let box = SKShapeNode(rectOf: CGSize(width: 76, height: 66), cornerRadius: 12)
            box.fillColor = UIColor(red: 0.05, green: 0.27, blue: 0.34, alpha: 0.9)
            box.strokeColor = UIColor(white: 1, alpha: 0.35)
            box.lineWidth = 1.5
            box.position = CGPoint(x: x, y: 112)
            box.name = "btnChest\(i)"
            content.addChild(box)
            guard let s = slots[i] else {
                let l = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
                l.text = "Posto libero"
                l.fontSize = 9
                l.fontColor = UIColor(white: 1, alpha: 0.45)
                l.verticalAlignmentMode = .center
                l.position = CGPoint(x: x, y: 112)
                content.addChild(l)
                continue
            }
            let ct = Chests.types[s.type]
            let ic = SKLabelNode(text: ct.icon)
            ic.fontSize = 30
            ic.verticalAlignmentMode = .center
            ic.position = CGPoint(x: x, y: 122)
            ic.name = "btnChest\(i)"
            content.addChild(ic)
            let st = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            st.fontSize = 9.5
            st.verticalAlignmentMode = .center
            st.position = CGPoint(x: x, y: 92)
            st.name = "btnChest\(i)"
            content.addChild(st)
            let update = { [weak st] in
                guard let st = st else { return }
                if Chests.isReady(i) {
                    st.text = "APRI!"
                    st.fontColor = UIColor(red: 0.4, green: 1, blue: 0.5, alpha: 1)
                } else if Chests.unlocking == i {
                    st.text = "⏳ " + Chests.remainingText(i)
                    st.fontColor = UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 1)
                } else {
                    st.text = "\(Int(ct.hours))h · tocca"
                    st.fontColor = UIColor(white: 1, alpha: 0.8)
                }
            }
            update()
            st.run(SKAction.repeatForever(SKAction.sequence([SKAction.wait(forDuration: 1), SKAction.run(update)])))
            if Chests.isReady(i) {
                ic.run(SKAction.repeatForever(SKAction.sequence([SKAction.rotate(toAngle: 0.15, duration: 0.12), SKAction.rotate(toAngle: -0.15, duration: 0.12),
                                                                 SKAction.rotate(toAngle: 0, duration: 0.12), SKAction.wait(forDuration: 0.8)])))
                box.strokeColor = UIColor(red: 0.4, green: 1, blue: 0.5, alpha: 1)
            }
        }
    }

    func tapChest(_ i: Int) {
        guard Chests.slots[i] != nil else { return }
        if Chests.isReady(i) {
            if let r = Chests.openSlot(i) { showChestOpen(type: r.type, cards: r.cards, coins: r.coins) }
            return
        }
        if Chests.unlocking == nil {
            if Chests.startUnlock(i) {
                toast("⏳ Apertura avviata: pronto tra \(Chests.remainingText(i))")
                show(.battle, animated: false)
            }
            return
        }
        // proposta di apertura immediata
        let cost = Chests.rushCost(i)
        let o = SKNode()
        o.zPosition = 60
        let dim = SKSpriteNode(color: UIColor(white: 0, alpha: 0.55), size: CGSize(width: W, height: H))
        dim.position = CGPoint(x: W / 2, y: H / 2)
        o.addChild(dim)
        let box = SKShapeNode(rectOf: CGSize(width: 300, height: 170), cornerRadius: 18)
        box.fillColor = UIColor(red: 0.04, green: 0.18, blue: 0.24, alpha: 0.97)
        box.strokeColor = UIColor(red: 0.97, green: 0.87, blue: 0.64, alpha: 1)
        box.lineWidth = 2
        box.position = CGPoint(x: W / 2, y: H / 2)
        o.addChild(box)
        let ct = Chests.types[Chests.slots[i]!.type]
        let t = outlinedLabel(ct.icon + " " + ct.name, size: 17, fill: .white, thickness: 1.4)
        t.position = CGPoint(x: W / 2, y: H / 2 + 50)
        o.addChild(t)
        let l = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        l.text = Chests.unlocking == i ? "Si apre tra \(Chests.remainingText(i))" : "Si sta già aprendo un altro baule"
        l.fontSize = 12
        l.position = CGPoint(x: W / 2, y: H / 2 + 18)
        o.addChild(l)
        let b = chunkyButton("APRI ORA \(cost) 🐚", name: "btnRush\(i)", color: Missions.coins >= cost ? UIColor(red: 0.2, green: 0.75, blue: 0.3, alpha: 1) : UIColor(white: 0.4, alpha: 1),
                             size: CGSize(width: 170, height: 40), fontSize: 14)
        b.position = CGPoint(x: W / 2, y: H / 2 - 30)
        o.addChild(b)
        let c = SKLabelNode(fontNamed: "AvenirNext-Medium")
        c.text = "Tocca fuori per chiudere"
        c.fontSize = 11
        c.fontColor = UIColor(white: 1, alpha: 0.7)
        c.position = CGPoint(x: W / 2, y: H / 2 - 70)
        o.addChild(c)
        addChild(o)
        infoOverlay = o
        infoCardId = nil
    }

    func showChestOpen(type t: Int, cards: [(id: String, n: Int)], coins: Int) {
        infoOverlay?.removeFromParent()
        Sfx.play("chest", on: self)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        coinLabel.text = "🐚 \(Missions.coins)"
        let o = SKNode()
        o.zPosition = 70
        let dim = SKSpriteNode(color: UIColor(red: 0.02, green: 0.08, blue: 0.14, alpha: 0.9), size: CGSize(width: W, height: H))
        dim.position = CGPoint(x: W / 2, y: H / 2)
        o.addChild(dim)
        let rays = SKShapeNode(circleOfRadius: 120)
        rays.fillColor = UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 0.18)
        rays.strokeColor = .clear
        rays.position = CGPoint(x: W / 2, y: H / 2 + 170)
        o.addChild(rays)
        rays.run(SKAction.repeatForever(SKAction.sequence([SKAction.scale(to: 1.15, duration: 0.6), SKAction.scale(to: 0.95, duration: 0.6)])))
        let ct = Chests.types[t]
        let ic = SKLabelNode(text: ct.icon)
        ic.fontSize = 80
        ic.verticalAlignmentMode = .center
        ic.position = CGPoint(x: W / 2, y: H / 2 + 170)
        o.addChild(ic)
        ic.setScale(0.2)
        ic.run(SKAction.sequence([SKAction.scale(to: 1.2, duration: 0.25), SKAction.scale(to: 1, duration: 0.15),
                                  SKAction.repeatForever(SKAction.sequence([SKAction.rotate(toAngle: 0.08, duration: 0.5), SKAction.rotate(toAngle: -0.08, duration: 0.5)]))]))
        let title = outlinedLabel(ct.name.uppercased(), size: 20, fill: UIColor(red: 1, green: 0.85, blue: 0.25, alpha: 1), thickness: 1.8)
        title.position = CGPoint(x: W / 2, y: H / 2 + 90)
        o.addChild(title)
        let cl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        cl.text = "+\(coins) 🐚"
        cl.fontSize = 20
        cl.position = CGPoint(x: W / 2, y: H / 2 + 58)
        o.addChild(cl)
        for (k, c) in cards.prefix(8).enumerated() {
            guard let d = Cards.byId(c.id) else { continue }
            let tile = cardTile(d)
            tile.setScale(0.8)
            let col = k % 4, row = k / 4
            tile.position = CGPoint(x: W / 2 - 120 + CGFloat(col) * 80, y: H / 2 - 10 - CGFloat(row) * 100)
            tile.alpha = 0
            o.addChild(tile)
            tile.run(SKAction.sequence([SKAction.wait(forDuration: 0.35 + Double(k) * 0.12), SKAction.group([SKAction.fadeIn(withDuration: 0.15), SKAction.sequence([SKAction.scale(to: 0.95, duration: 0.1), SKAction.scale(to: 0.8, duration: 0.1)])])]))
            let n = outlinedLabel("+\(c.n)", size: 16, fill: UIColor(red: 0.4, green: 1, blue: 0.5, alpha: 1), thickness: 1.5)
            n.position = CGPoint(x: 0, y: -52)
            tile.addChild(n)
        }
        let close = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        close.text = "Tocca per continuare"
        close.fontSize = 13
        close.position = CGPoint(x: W / 2, y: H / 2 - 240)
        o.addChild(close)
        addChild(o)
        infoOverlay = o
        infoCardId = nil
    }

    // MARK: Strada dei trofei

    func showRoad() {
        infoOverlay?.removeFromParent()
        let o = SKNode()
        o.zPosition = 60
        let dim = SKSpriteNode(color: UIColor(white: 0, alpha: 0.6), size: CGSize(width: W, height: H))
        dim.position = CGPoint(x: W / 2, y: H / 2)
        o.addChild(dim)
        let panel = SKShapeNode(rectOf: CGSize(width: 330, height: 560), cornerRadius: 20)
        panel.fillColor = UIColor(red: 0.04, green: 0.18, blue: 0.24, alpha: 0.97)
        panel.strokeColor = UIColor(red: 0.97, green: 0.87, blue: 0.64, alpha: 1)
        panel.lineWidth = 2.5
        panel.position = CGPoint(x: W / 2, y: H / 2 + 10)
        o.addChild(panel)
        let t = outlinedLabel("STRADA DEI TROFEI", size: 20, fill: UIColor(red: 1, green: 0.85, blue: 0.25, alpha: 1), thickness: 1.8)
        t.position = CGPoint(x: W / 2, y: H / 2 + 258)
        o.addChild(t)
        let sub = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        sub.text = "Hai \(Profile.trophies) 🏆 · arena: \(Profile.arenas[Profile.arenaIndex].name)"
        sub.fontSize = 12
        sub.position = CGPoint(x: W / 2, y: H / 2 + 234)
        o.addChild(sub)
        let claimed = TrophyRoad.claimed
        let ready = TrophyRoad.claimable
        let next = TrophyRoad.rewards.filter { $0.trophies > Profile.trophies }
        let rows = Array(ready.prefix(4)) + Array(next.prefix(8 - min(4, ready.count)))
        for (k, r) in rows.enumerated() {
            let y = H / 2 + 190 - CGFloat(k) * 56
            let row = SKShapeNode(rectOf: CGSize(width: 300, height: 48), cornerRadius: 12)
            let can = r.trophies <= Profile.trophies && !claimed.contains(r.trophies)
            row.fillColor = can ? UIColor(red: 0.15, green: 0.45, blue: 0.25, alpha: 0.9) : UIColor(white: 1, alpha: 0.07)
            row.strokeColor = can ? UIColor(red: 0.4, green: 1, blue: 0.5, alpha: 1) : UIColor(white: 1, alpha: 0.2)
            row.position = CGPoint(x: W / 2, y: y)
            o.addChild(row)
            let tl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            let arena = Profile.arenas.first { $0.trophies == r.trophies }
            tl.text = "🏆 \(r.trophies)" + (arena != nil ? " · \(arena!.name)" : "")
            tl.fontSize = 12
            tl.horizontalAlignmentMode = .left
            tl.position = CGPoint(x: W / 2 - 140, y: y + 4)
            o.addChild(tl)
            let rl = SKLabelNode(fontNamed: "AvenirNext-Medium")
            rl.text = r.text
            rl.fontSize = 11
            rl.fontColor = UIColor(white: 1, alpha: 0.8)
            rl.horizontalAlignmentMode = .left
            rl.position = CGPoint(x: W / 2 - 140, y: y - 14)
            o.addChild(rl)
            if can {
                let b = chunkyButton("RISCATTA", name: "btnRoadClaim\(r.trophies)", color: UIColor(red: 1, green: 0.74, blue: 0.12, alpha: 1),
                                     size: CGSize(width: 86, height: 30), fontSize: 11)
                b.position = CGPoint(x: W / 2 + 100, y: y)
                o.addChild(b)
            } else {
                let lk = SKLabelNode(text: "🔒")
                lk.fontSize = 16
                lk.verticalAlignmentMode = .center
                lk.position = CGPoint(x: W / 2 + 120, y: y)
                o.addChild(lk)
            }
        }
        let close = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        close.text = "Tocca fuori per chiudere"
        close.fontSize = 12
        close.position = CGPoint(x: W / 2, y: H / 2 - 262)
        o.addChild(close)
        addChild(o)
        infoOverlay = o
        infoCardId = nil
    }

    // MARK: Negozio

    func buildShop() {
        let panel = SKShapeNode(rectOf: CGSize(width: 340, height: 590), cornerRadius: 22)
        panel.fillColor = UIColor(red: 0.05, green: 0.27, blue: 0.34, alpha: 0.93)
        panel.strokeColor = UIColor(red: 0.97, green: 0.87, blue: 0.64, alpha: 1)
        panel.lineWidth = 3
        panel.position = CGPoint(x: W / 2, y: 385)
        content.addChild(panel)
        let title = outlinedLabel("NEGOZIO", size: 24, fill: UIColor(red: 1, green: 0.85, blue: 0.25, alpha: 1), thickness: 2)
        title.position = CGPoint(x: W / 2, y: 650)
        content.addChild(title)
        // regalo del giorno
        let gift = SKShapeNode(rectOf: CGSize(width: 310, height: 52), cornerRadius: 14)
        gift.fillColor = Shop.giftClaimed ? UIColor(white: 1, alpha: 0.06) : UIColor(red: 0.2, green: 0.5, blue: 0.3, alpha: 0.9)
        gift.strokeColor = UIColor(white: 1, alpha: 0.3)
        gift.position = CGPoint(x: W / 2, y: 600)
        content.addChild(gift)
        let gl = SKLabelNode(fontNamed: "AvenirNext-Bold")
        gl.text = "🎁 Regalo del giorno"
        gl.fontSize = 15
        gl.horizontalAlignmentMode = .left
        gl.verticalAlignmentMode = .center
        gl.position = CGPoint(x: W / 2 - 140, y: 600)
        content.addChild(gl)
        if Shop.giftClaimed {
            let d = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
            d.text = "Torna domani"
            d.fontSize = 12
            d.fontColor = UIColor(white: 1, alpha: 0.6)
            d.verticalAlignmentMode = .center
            d.position = CGPoint(x: W / 2 + 95, y: 600)
            content.addChild(d)
        } else {
            let b = chunkyButton("GRATIS", name: "btnGift", color: UIColor(red: 1, green: 0.74, blue: 0.12, alpha: 1), size: CGSize(width: 86, height: 34), fontSize: 13)
            b.position = CGPoint(x: W / 2 + 95, y: 600)
            b.run(SKAction.repeatForever(SKAction.sequence([SKAction.scale(to: 1.08, duration: 0.4), SKAction.scale(to: 1, duration: 0.4)])))
            content.addChild(b)
        }
        // offerte del giorno
        let ol = outlinedLabel("OFFERTE DEL GIORNO", size: 15, fill: .white, thickness: 1.4)
        ol.position = CGPoint(x: W / 2, y: 552)
        content.addChild(ol)
        for (i, of) in Shop.offers.enumerated() {
            guard let c = Cards.byId(of.cardId) else { continue }
            let x = W / 2 - 105 + CGFloat(i) * 105
            let tile = cardTile(c)
            tile.position = CGPoint(x: x, y: 482)
            tile.name = "btnOffer\(i)"
            content.addChild(tile)
            let q = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            q.text = "x\(of.copies) copie"
            q.fontSize = 11
            q.position = CGPoint(x: x, y: 422)
            content.addChild(q)
            let done = Shop.bought(i)
            let b = chunkyButton(done ? "PRESA ✓" : "\(of.price) 🐚", name: "btnOffer\(i)",
                                 color: done ? UIColor(white: 0.4, alpha: 1) : (Missions.coins >= of.price ? UIColor(red: 0.2, green: 0.75, blue: 0.3, alpha: 1) : UIColor(red: 0.6, green: 0.4, blue: 0.2, alpha: 1)),
                                 size: CGSize(width: 90, height: 30), fontSize: 12)
            b.position = CGPoint(x: x, y: 397)
            content.addChild(b)
        }
        // bauli
        let bl = outlinedLabel("BAULI", size: 15, fill: .white, thickness: 1.4)
        bl.position = CGPoint(x: W / 2, y: 352)
        content.addChild(bl)
        for (k, (t, price)) in Shop.chestPrices.enumerated() {
            let x = W / 2 - 105 + CGFloat(k) * 105
            let ct = Chests.types[t]
            let box = SKShapeNode(rectOf: CGSize(width: 96, height: 110), cornerRadius: 14)
            box.fillColor = UIColor(white: 1, alpha: 0.08)
            box.strokeColor = UIColor(white: 1, alpha: 0.25)
            box.position = CGPoint(x: x, y: 282)
            box.name = "btnBuyChest\(k)"
            content.addChild(box)
            let ic = SKLabelNode(text: ct.icon)
            ic.fontSize = 36
            ic.verticalAlignmentMode = .center
            ic.position = CGPoint(x: x, y: 300)
            ic.name = "btnBuyChest\(k)"
            content.addChild(ic)
            let nm = SKLabelNode(fontNamed: "AvenirNext-Bold")
            nm.text = ct.name
            nm.fontSize = 9
            nm.position = CGPoint(x: x, y: 262)
            content.addChild(nm)
            let b = chunkyButton("\(price) 🐚", name: "btnBuyChest\(k)", color: Missions.coins >= price ? UIColor(red: 0.2, green: 0.75, blue: 0.3, alpha: 1) : UIColor(red: 0.6, green: 0.4, blue: 0.2, alpha: 1),
                                 size: CGSize(width: 80, height: 28), fontSize: 12)
            b.position = CGPoint(x: x, y: 214)
            content.addChild(b)
        }
        let sk = chunkyButton("🎨 ASPETTO TORRETTE", name: "btnSkins", color: UIColor(red: 0.35, green: 0.30, blue: 0.85, alpha: 1), size: CGSize(width: 220, height: 36), fontSize: 13)
        sk.position = CGPoint(x: W / 2, y: 150)
        content.addChild(sk)
        let info = SKLabelNode(fontNamed: "AvenirNext-Medium")
        info.text = "Le offerte cambiano ogni giorno. Solo conchiglie, niente soldi veri."
        info.fontSize = 10
        info.fontColor = UIColor(white: 1, alpha: 0.7)
        info.position = CGPoint(x: W / 2, y: 110)
        content.addChild(info)
    }

    func cardTile(_ c: CardDef) -> SKNode {
        let n = SKNode()
        let bg = SKSpriteNode(texture: Sprites.cardBackground(rarity: c.rarity))
        bg.size = CGSize(width: 70, height: 88)
        n.addChild(bg)
        let art = SKSpriteNode(texture: Sprites.unit(c))
        let side: CGFloat = 60
        art.size = CGSize(width: side, height: side)
        art.position = CGPoint(x: 0, y: 10)
        if c.rarity >= 2 {
            // scintille per epiche e leggendarie
            for k in 0..<3 {
                let sp = SKLabelNode(fontNamed: "AvenirNext-Heavy")
                sp.text = "✦"
                sp.fontSize = 8
                sp.fontColor = c.rarity == 3 ? UIColor(red: 1, green: 0.9, blue: 0.4, alpha: 1) : UIColor(red: 0.85, green: 0.7, blue: 1, alpha: 1)
                sp.position = CGPoint(x: CGFloat([-22, 20, 4][k]), y: CGFloat([28, 18, -6][k]))
                sp.alpha = 0
                sp.zPosition = 3
                n.addChild(sp)
                sp.run(SKAction.sequence([SKAction.wait(forDuration: Double(k) * 0.4),
                                          SKAction.repeatForever(SKAction.sequence([SKAction.fadeIn(withDuration: 0.3), SKAction.fadeOut(withDuration: 0.5), SKAction.wait(forDuration: 0.6)]))]))
            }
        }
        n.addChild(art)
        let name = SKLabelNode(fontNamed: "AvenirNext-Bold")
        name.text = c.name
        name.fontSize = c.name.count > 9 ? 8.5 : 10
        name.verticalAlignmentMode = .center
        name.position = CGPoint(x: 0, y: -29.5)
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
        n.addChild(levelBadge(Levels.level(c.id), at: CGPoint(x: 22, y: 35)))
        if Levels.canUpgrade(c.id) {
            let up = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            up.text = "⬆"
            up.fontSize = 16
            up.fontColor = UIColor(red: 0.35, green: 1, blue: 0.45, alpha: 1)
            up.verticalAlignmentMode = .center
            up.position = CGPoint(x: 26, y: 14)
            up.zPosition = 5
            n.addChild(up)
            up.run(SKAction.repeatForever(SKAction.sequence([SKAction.moveBy(x: 0, y: 3, duration: 0.4), SKAction.moveBy(x: 0, y: -3, duration: 0.4)])))
        }
        return n
    }

    // MARK: Mazzo in stile Clash: slot fissi + collezione da scorrere

    var pendingCard: String?
    var pendingSlot: Int?
    var dragCandidate: String?
    var dragFromSlot: Int?
    var dragGhost: SKNode?
    var touchTime: TimeInterval = 0
    var scrolling = false
    var popup: SKNode?
    var sortMode = 0     // 0 costo, 1 rarità, 2 nome
    var scrollY: CGFloat = 0
    let collectionNode = SKNode()
    let collectionTop: CGFloat = 392
    let collectionBottom: CGFloat = 86
    var touchStart: CGPoint = .zero
    var scrollStart: CGFloat = 0
    var dragging = false

    func collectionCards() -> [CardDef] {
        let others = Cards.all.filter { !Profile.deck.contains($0.id) }
        switch sortMode {
        case 1: return others.sorted { $0.rarity != $1.rarity ? $0.rarity > $1.rarity : $0.cost < $1.cost }
        case 2: return others.sorted { $0.name < $1.name }
        default: return others.sorted { $0.cost != $1.cost ? $0.cost < $1.cost : $0.rarity > $1.rarity }
        }
    }

    func maxScroll() -> CGFloat {
        let rows = CGFloat((collectionCards().count + 4) / 5)
        return max(0, rows * 82 + 20 - (collectionTop - collectionBottom))
    }

    func buildDeck() {
        popup = nil
        let panel = SKShapeNode(rectOf: CGSize(width: 344, height: 620), cornerRadius: 22)
        panel.fillColor = UIColor(red: 0.05, green: 0.27, blue: 0.34, alpha: 0.95)
        panel.strokeColor = UIColor(red: 0.97, green: 0.87, blue: 0.64, alpha: 1)
        panel.lineWidth = 3
        panel.position = CGPoint(x: W / 2, y: 392)
        content.addChild(panel)

        // selettore dei 3 mazzi
        for k in 0..<3 {
            let on = k == Profile.deckIndex
            let b = chunkyButton("\(k + 1)", name: "btnDeckSlot\(k)", color: on ? UIColor(red: 1, green: 0.74, blue: 0.12, alpha: 1) : UIColor(white: 0.4, alpha: 1),
                                 size: CGSize(width: 38, height: 30), fontSize: 15)
            b.position = CGPoint(x: W / 2 + 70 + CGFloat(k) * 44, y: 676)
            content.addChild(b)
        }
        let title = outlinedLabel("MAZZO \(Profile.deckIndex + 1)", size: 22, fill: UIColor(red: 1, green: 0.85, blue: 0.25, alpha: 1), thickness: 2)
        title.position = CGPoint(x: W / 2 - 80, y: 676)
        content.addChild(title)
        let deck = Profile.deck
        let avg = Double(deck.compactMap { Cards.byId($0)?.cost }.reduce(0, +)) / 8.0
        let pop = SKSpriteNode(texture: Sprites.popsicle())
        pop.size = CGSize(width: 13, height: 19)
        pop.position = CGPoint(x: W / 2 - 132, y: 648)
        content.addChild(pop)
        let avgL = SKLabelNode(fontNamed: "AvenirNext-Bold")
        avgL.text = String(format: "Costo medio %.1f", avg)
        avgL.fontSize = 12
        avgL.horizontalAlignmentMode = .left
        avgL.verticalAlignmentMode = .center
        avgL.position = CGPoint(x: W / 2 - 122, y: 648)
        content.addChild(avgL)
        let verdict = DeckAdvisor.evaluate(deck)
        let stars = String(repeating: "★", count: Int(round(verdict.score / 2))) + String(repeating: "☆", count: 5 - Int(round(verdict.score / 2)))
        let rate = chunkyButton("\(stars) Voto \(String(format: "%.1f", verdict.score)) ›", name: "btnRate",
                                color: verdict.score >= 8 ? UIColor(red: 0.2, green: 0.7, blue: 0.4, alpha: 1) : (verdict.score >= 6 ? UIColor(red: 0.95, green: 0.6, blue: 0.15, alpha: 1) : UIColor(red: 0.85, green: 0.3, blue: 0.3, alpha: 1)),
                                size: CGSize(width: 158, height: 26), fontSize: 11)
        rate.position = CGPoint(x: W / 2 + 80, y: 646)
        content.addChild(rate)

        // gli 8 slot del mazzo
        for (i, id) in deck.enumerated() {
            guard let c = Cards.byId(id) else { continue }
            let col = i % 4, row = i / 4
            let tile = cardTile(c)
            tile.setScale(0.88)
            tile.position = CGPoint(x: W / 2 - 117 + CGFloat(col) * 78, y: 585 - CGFloat(row) * 86)
            if Heroes.abilities[c.id] != nil {
                let star = SKLabelNode(text: "⭐")
                star.fontSize = 14
                star.position = CGPoint(x: 27, y: 30)
                tile.addChild(star)
            }
            let hit = SKShapeNode(rectOf: CGSize(width: 72, height: 90), cornerRadius: 10)
            hit.fillColor = UIColor(white: 1, alpha: 0.001)
            hit.strokeColor = .clear
            hit.name = "slot:\(i)"
            hit.zPosition = 5
            tile.addChild(hit)
            if pendingCard != nil {
                tile.run(SKAction.repeatForever(SKAction.sequence([SKAction.rotate(toAngle: 0.05, duration: 0.1), SKAction.rotate(toAngle: -0.05, duration: 0.1)])))
                let glow = SKShapeNode(rectOf: CGSize(width: 76, height: 94), cornerRadius: 12)
                glow.strokeColor = UIColor(red: 1, green: 0.85, blue: 0.25, alpha: 1)
                glow.lineWidth = 3
                glow.glowWidth = 3
                glow.zPosition = -1
                tile.addChild(glow)
            }
            if pendingSlot == i {
                tile.setScale(0.98)
                let sel = SKShapeNode(rectOf: CGSize(width: 76, height: 94), cornerRadius: 12)
                sel.strokeColor = UIColor(red: 0.4, green: 1, blue: 0.6, alpha: 1)
                sel.lineWidth = 3.5
                sel.glowWidth = 4
                sel.zPosition = 6
                tile.addChild(sel)
                tile.run(SKAction.repeatForever(SKAction.sequence([SKAction.moveBy(x: 0, y: 4, duration: 0.35), SKAction.moveBy(x: 0, y: -4, duration: 0.35)])))
            }
            content.addChild(tile)
        }

        // intestazione collezione + ordinamento
        let sep = SKShapeNode(rectOf: CGSize(width: 320, height: 2))
        sep.fillColor = UIColor(white: 1, alpha: 0.25)
        sep.strokeColor = .clear
        sep.position = CGPoint(x: W / 2, y: 430)
        content.addChild(sep)
        let colTitle = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        colTitle.text = "COLLEZIONE · \(Cards.all.count - 8)"
        colTitle.fontSize = 14
        colTitle.horizontalAlignmentMode = .left
        colTitle.verticalAlignmentMode = .center
        colTitle.position = CGPoint(x: W / 2 - 158, y: 410)
        content.addChild(colTitle)
        let sortNames = ["Costo", "Rarità", "Nome"]
        let sb = chunkyButton("Ordina: " + sortNames[sortMode], name: "btnSort", color: UIColor(red: 0.10, green: 0.62, blue: 0.80, alpha: 1),
                              size: CGSize(width: 120, height: 28), fontSize: 12)
        sb.position = CGPoint(x: W / 2 + 96, y: 410)
        content.addChild(sb)

        // collezione scorrevole
        let crop = SKCropNode()
        let mask = SKSpriteNode(color: .white, size: CGSize(width: 344, height: collectionTop - collectionBottom))
        mask.anchorPoint = CGPoint(x: 0.5, y: 0)
        mask.position = CGPoint(x: W / 2, y: collectionBottom)
        crop.maskNode = mask
        collectionNode.removeAllChildren()
        collectionNode.removeFromParent()
        crop.addChild(collectionNode)
        content.addChild(crop)
        scrollY = min(scrollY, maxScroll())
        collectionNode.position = CGPoint(x: 0, y: scrollY)
        for (i, c) in collectionCards().enumerated() {
            let col = i % 5, row = i / 5
            let tile = cardTile(c)
            tile.setScale(0.8)
            tile.position = CGPoint(x: W / 2 - 128 + CGFloat(col) * 64, y: collectionTop - 42 - CGFloat(row) * 82)
            if pendingCard == c.id {
                let sel = SKShapeNode(rectOf: CGSize(width: 76, height: 94), cornerRadius: 12)
                sel.strokeColor = UIColor(red: 1, green: 0.85, blue: 0.25, alpha: 1)
                sel.lineWidth = 4
                sel.glowWidth = 4
                sel.zPosition = 6
                tile.addChild(sel)
                tile.setScale(0.86)
            } else if pendingSlot != nil {
                tile.run(SKAction.repeatForever(SKAction.sequence([SKAction.rotate(toAngle: 0.04, duration: 0.12), SKAction.rotate(toAngle: -0.04, duration: 0.12)])))
            }
            let hit = SKShapeNode(rectOf: CGSize(width: 72, height: 90), cornerRadius: 10)
            hit.fillColor = UIColor(white: 1, alpha: 0.001)
            hit.strokeColor = .clear
            hit.name = "col:" + c.id
            hit.zPosition = 5
            tile.addChild(hit)
            collectionNode.addChild(tile)
        }

        // barra di scambio in basso
        let selId = pendingCard ?? pendingSlot.map { Profile.deck[$0] }
        if let id = selId, let c = Cards.byId(id) {
            let bar = SKShapeNode(rectOf: CGSize(width: 344, height: 80), cornerRadius: 16)
            bar.fillColor = pendingCard != nil ? UIColor(red: 0.95, green: 0.55, blue: 0.1, alpha: 0.97) : UIColor(red: 0.15, green: 0.6, blue: 0.35, alpha: 0.97)
            bar.strokeColor = .white
            bar.lineWidth = 2
            bar.position = CGPoint(x: W / 2, y: 122)
            bar.zPosition = 20
            bar.name = "btnBar"
            content.addChild(bar)
            let tile = cardTile(c)
            tile.setScale(0.7)
            tile.position = CGPoint(x: W / 2 - 132, y: 122)
            tile.zPosition = 21
            content.addChild(tile)
            let t = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            t.text = pendingCard != nil ? "Tocca lo slot da sostituire" : "Tocca la carta da mettere"
            t.fontSize = 14
            t.horizontalAlignmentMode = .left
            t.position = CGPoint(x: W / 2 - 92, y: 130)
            t.zPosition = 21
            content.addChild(t)
            let t2 = SKLabelNode(fontNamed: "AvenirNext-Medium")
            t2.text = pendingCard != nil ? "oppure trascina \(c.name) sul mazzo" : "al posto di \(c.name)"
            t2.fontSize = 10
            t2.horizontalAlignmentMode = .left
            t2.position = CGPoint(x: W / 2 - 92, y: 112)
            t2.zPosition = 21
            content.addChild(t2)
            let info = chunkyButton("INFO", name: "btnInfoSel", color: UIColor(red: 0.10, green: 0.62, blue: 0.80, alpha: 1), size: CGSize(width: 56, height: 28), fontSize: 11)
            info.position = CGPoint(x: W / 2 + 104, y: 136)
            info.zPosition = 22
            content.addChild(info)
            let cancel = chunkyButton("ANNULLA", name: "btnCancelSwap", color: UIColor(white: 0.35, alpha: 1), size: CGSize(width: 56, height: 28), fontSize: 9)
            cancel.position = CGPoint(x: W / 2 + 104, y: 104)
            cancel.zPosition = 22
            content.addChild(cancel)
        }
    }

    func swap(slot k: Int, with id: String) {
        var d = Profile.deck
        guard k < d.count, !d.contains(id) || d[k] == id else { return }
        let old = d[k]
        d[k] = id
        Profile.deck = d
        pendingCard = nil
        pendingSlot = nil
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        show(.deck, animated: false)
        // piccola animazione sulla carta appena entrata
        if let c = Cards.byId(id) {
            let col = k % 4, row = k / 4
            let flashTile = cardTile(c)
            flashTile.setScale(1.3)
            flashTile.alpha = 0.9
            flashTile.zPosition = 30
            flashTile.position = CGPoint(x: W / 2 - 117 + CGFloat(col) * 78, y: 585 - CGFloat(row) * 86)
            content.addChild(flashTile)
            flashTile.run(SKAction.sequence([SKAction.group([SKAction.scale(to: 0.88, duration: 0.2), SKAction.fadeOut(withDuration: 0.25)]), SKAction.removeFromParent()]))
        }
        if let oc = Cards.byId(old) { toast("\(oc.name) esce · \(Cards.byId(id)?.name ?? "") entra") }
    }

    func showPopup(for id: String, at p: CGPoint, canUse: Bool) {
        popup?.removeFromParent()
        let o = SKNode()
        o.zPosition = 40
        o.position = CGPoint(x: min(max(p.x, 80), W - 80), y: p.y + 70)
        let bg = SKShapeNode(rectOf: CGSize(width: canUse ? 150 : 84, height: 50), cornerRadius: 14)
        bg.fillColor = UIColor(red: 0.03, green: 0.15, blue: 0.2, alpha: 0.97)
        bg.strokeColor = UIColor(red: 0.97, green: 0.87, blue: 0.64, alpha: 1)
        bg.lineWidth = 2
        o.addChild(bg)
        if canUse {
            let use = chunkyButton("USA", name: "btnUse", color: UIColor(red: 0.2, green: 0.75, blue: 0.4, alpha: 1), size: CGSize(width: 64, height: 32), fontSize: 14)
            use.position = CGPoint(x: -36, y: 2)
            o.addChild(use)
        }
        let info = chunkyButton("INFO", name: "btnInfo", color: UIColor(red: 0.10, green: 0.62, blue: 0.80, alpha: 1), size: CGSize(width: 64, height: 32), fontSize: 14)
        info.position = CGPoint(x: canUse ? 36 : 0, y: 2)
        o.addChild(info)
        o.setScale(0.5)
        o.run(SKAction.scale(to: 1, duration: 0.12))
        o.userData = ["id": id]
        addChild(o)
        popup = o
    }

    var pendingVerdict: DeckVerdict?

    func showVerdict(_ v: DeckVerdict) {
        pendingVerdict = v
        infoOverlay?.removeFromParent()
        let o = SKNode()
        o.zPosition = 60
        let dim = SKSpriteNode(color: UIColor(white: 0, alpha: 0.6), size: CGSize(width: W, height: H))
        dim.position = CGPoint(x: W / 2, y: H / 2)
        o.addChild(dim)
        let panel = SKShapeNode(rectOf: CGSize(width: 320, height: 330), cornerRadius: 20)
        panel.fillColor = UIColor(red: 0.04, green: 0.18, blue: 0.24, alpha: 0.98)
        panel.strokeColor = v.byAehtra ? UIColor(red: 0.45, green: 0.85, blue: 1, alpha: 1) : UIColor(red: 0.97, green: 0.87, blue: 0.64, alpha: 1)
        panel.lineWidth = 3
        panel.position = CGPoint(x: W / 2, y: H / 2 + 20)
        o.addChild(panel)
        let t = outlinedLabel(v.byAehtra ? "✦ VOTO DI AEHTRA" : "VOTO DEL MAZZO", size: 20, fill: UIColor(red: 1, green: 0.85, blue: 0.25, alpha: 1), thickness: 1.8)
        t.position = CGPoint(x: W / 2, y: H / 2 + 160)
        o.addChild(t)
        let big = outlinedLabel(String(format: "%.1f / 10", v.score), size: 34, fill: .white, thickness: 2.4)
        big.position = CGPoint(x: W / 2, y: H / 2 + 118)
        o.addChild(big)
        let c = SKLabelNode(fontNamed: "AvenirNext-Medium")
        c.text = v.comment
        c.fontSize = 13
        c.numberOfLines = 0
        c.preferredMaxLayoutWidth = 280
        c.verticalAlignmentMode = .top
        c.position = CGPoint(x: W / 2, y: H / 2 + 88)
        o.addChild(c)
        if let r = v.remove, let a = v.add, let rc = Cards.byId(r), let ac = Cards.byId(a) {
            let out = cardTile(rc)
            out.setScale(0.7)
            out.position = CGPoint(x: W / 2 - 70, y: H / 2 - 10)
            out.alpha = 0.6
            o.addChild(out)
            let arrow = outlinedLabel("→", size: 30, fill: .white, thickness: 2)
            arrow.position = CGPoint(x: W / 2, y: H / 2 - 10)
            o.addChild(arrow)
            let inn = cardTile(ac)
            inn.setScale(0.7)
            inn.position = CGPoint(x: W / 2 + 70, y: H / 2 - 10)
            inn.run(SKAction.repeatForever(SKAction.sequence([SKAction.scale(to: 0.76, duration: 0.5), SKAction.scale(to: 0.7, duration: 0.5)])))
            o.addChild(inn)
            let why = SKLabelNode(fontNamed: "AvenirNext-Medium")
            why.text = v.reason
            why.fontSize = 11
            why.fontColor = UIColor(white: 1, alpha: 0.8)
            why.numberOfLines = 2
            why.preferredMaxLayoutWidth = 280
            why.verticalAlignmentMode = .top
            why.position = CGPoint(x: W / 2, y: H / 2 - 50)
            o.addChild(why)
            let ap = chunkyButton("APPLICA SCAMBIO", name: "btnApplySwap", color: UIColor(red: 0.2, green: 0.75, blue: 0.4, alpha: 1), size: CGSize(width: 150, height: 36), fontSize: 12)
            ap.position = CGPoint(x: W / 2 - 74, y: H / 2 - 108)
            o.addChild(ap)
        }
        if !v.byAehtra {
            let ask = chunkyButton(Aehtra.online ? "✦ CHIEDI AD AEHTRA" : "AEHTRA SPENTA", name: "btnAskRate",
                                   color: Aehtra.online ? UIColor(red: 0.35, green: 0.30, blue: 0.85, alpha: 1) : UIColor(white: 0.4, alpha: 1),
                                   size: CGSize(width: 150, height: 36), fontSize: 12)
            ask.position = CGPoint(x: W / 2 + 76, y: H / 2 - 108)
            o.addChild(ask)
        }
        let close = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        close.text = "Tocca fuori per chiudere"
        close.fontSize = 11
        close.fontColor = UIColor(white: 1, alpha: 0.6)
        close.position = CGPoint(x: W / 2, y: H / 2 - 150)
        o.addChild(close)
        addChild(o)
        infoOverlay = o
    }

    func buildNews() {
        // pagina di giornale color crema
        let paper = SKShapeNode(rectOf: CGSize(width: 336, height: 600), cornerRadius: 6)
        paper.fillColor = UIColor(red: 0.97, green: 0.94, blue: 0.85, alpha: 1)
        paper.strokeColor = UIColor(red: 0.3, green: 0.25, blue: 0.2, alpha: 1)
        paper.lineWidth = 2
        paper.position = CGPoint(x: W / 2, y: 392)
        paper.zRotation = -0.01
        content.addChild(paper)
        let head = SKLabelNode(fontNamed: "Baskerville-Bold")
        head.text = "La Gazzetta del Lido"
        head.fontSize = 28
        head.fontColor = UIColor(red: 0.12, green: 0.1, blue: 0.1, alpha: 1)
        head.position = CGPoint(x: W / 2, y: 650)
        content.addChild(head)
        let f = DateFormatter()
        f.locale = Locale(identifier: "it_IT")
        f.dateFormat = "EEEE d MMMM"
        let aehtraIssue = Chronicle.aehtraIssue
        let sub = SKLabelNode(fontNamed: "Baskerville-Italic")
        sub.text = f.string(from: Date()).capitalized + (aehtraIssue.isEmpty ? " · edizione locale" : " · ✦ a cura di Aehtra")
        sub.fontSize = 12
        sub.fontColor = UIColor(red: 0.35, green: 0.3, blue: 0.25, alpha: 1)
        sub.position = CGPoint(x: W / 2, y: 628)
        content.addChild(sub)
        for y in [620.0, 616.0] {
            let rule = SKSpriteNode(color: UIColor(red: 0.2, green: 0.18, blue: 0.15, alpha: 1), size: CGSize(width: 300, height: y == 620 ? 2 : 0.8))
            rule.position = CGPoint(x: W / 2, y: CGFloat(y))
            content.addChild(rule)
        }
        let articles = aehtraIssue.isEmpty ? Chronicle.localArticles() : aehtraIssue
        var y: CGFloat = 596
        for (k, a) in articles.prefix(4).enumerated() {
            let t = SKLabelNode(fontNamed: "Baskerville-Bold")
            t.text = a.0
            t.fontSize = k == 0 ? 20 : 16
            t.fontColor = UIColor(red: 0.12, green: 0.1, blue: 0.1, alpha: 1)
            t.numberOfLines = 2
            t.preferredMaxLayoutWidth = 296
            t.verticalAlignmentMode = .top
            t.position = CGPoint(x: W / 2, y: y)
            content.addChild(t)
            y -= t.frame.height + 6
            let b = SKLabelNode(fontNamed: "Baskerville")
            b.text = a.1
            b.fontSize = 13
            b.fontColor = UIColor(red: 0.2, green: 0.18, blue: 0.15, alpha: 1)
            b.numberOfLines = 0
            b.preferredMaxLayoutWidth = 296
            b.verticalAlignmentMode = .top
            b.position = CGPoint(x: W / 2, y: y)
            content.addChild(b)
            y -= b.frame.height + 14
            if k < articles.count - 1 && y > 130 {
                let sep = SKSpriteNode(color: UIColor(red: 0.5, green: 0.45, blue: 0.38, alpha: 1), size: CGSize(width: 120, height: 0.8))
                sep.position = CGPoint(x: W / 2, y: y + 7)
                content.addChild(sep)
            }
            if y < 140 { break }
        }
        if Aehtra.online && aehtraIssue.isEmpty {
            showLoading("✦ Aehtra sta scrivendo la Gazzetta di oggi…")
            Chronicle.refreshGazzetta { [weak self] _ in
                self?.hideLoading()
                if self?.tab == .news { self?.show(.news, animated: false) }
            }
        }
    }

    func showReport() {
        infoOverlay?.removeFromParent()
        let o = SKNode()
        o.zPosition = 60
        let dim = SKSpriteNode(color: UIColor(white: 0, alpha: 0.65), size: CGSize(width: W, height: H))
        dim.position = CGPoint(x: W / 2, y: H / 2)
        o.addChild(dim)
        let panel = SKShapeNode(rectOf: CGSize(width: 330, height: 500), cornerRadius: 20)
        panel.fillColor = UIColor(red: 0.06, green: 0.08, blue: 0.2, alpha: 0.98)
        panel.strokeColor = UIColor(red: 0.45, green: 0.85, blue: 1, alpha: 1)
        panel.lineWidth = 2.5
        panel.position = CGPoint(x: W / 2, y: H / 2)
        o.addChild(panel)
        let t = outlinedLabel("RAPPORTO PER ANDREI", size: 19, fill: UIColor(red: 0.6, green: 0.9, blue: 1, alpha: 1), thickness: 1.6)
        t.position = CGPoint(x: W / 2, y: H / 2 + 220)
        o.addChild(t)
        let body = SKLabelNode(fontNamed: "AvenirNext-Medium")
        body.text = Chronicle.localReport().map { "• " + $0 }.joined(separator: "\n") + (Aehtra.online ? "\n\n✦ Aehtra sta preparando le priorità…" : "\n\nAccendi Aehtra per avere le priorità consigliate.")
        body.fontSize = 12
        body.fontColor = .white
        body.numberOfLines = 0
        body.preferredMaxLayoutWidth = 296
        body.verticalAlignmentMode = .top
        body.position = CGPoint(x: W / 2, y: H / 2 + 196)
        o.addChild(body)
        addChild(o)
        infoOverlay = o
        if Aehtra.online {
            Aehtra.ask("rapporto", dati: Chronicle.reportData()) { j in
                let sintesi = (j?["sintesi"] as? String) ?? ""
                let prio = (j?["priorita"] as? [String]) ?? []
                guard !sintesi.isEmpty || !prio.isEmpty else { return }
                let local: String = Chronicle.localReport().map { (x: String) -> String in "• " + x }.joined(separator: "\n")
                var prioLines: [String] = []
                for (k, line) in prio.prefix(3).enumerated() {
                    prioLines.append("\(k + 1). " + String(line.prefix(110)))
                }
                var text: String = local + "\n\n✦ Aehtra: " + String(sintesi.prefix(200))
                if !prioLines.isEmpty { text += "\n" + prioLines.joined(separator: "\n") }
                body.text = text
            }
        }
    }

    var infoOverlay: SKNode?
    var infoCardId: String?

    func showInfo(_ id: String) {
        guard let c = Cards.byId(id) else { return }
        popup?.removeFromParent()
        popup = nil
        let o = SKNode()
        o.zPosition = 60
        let dim = SKSpriteNode(color: UIColor(white: 0, alpha: 0.55), size: CGSize(width: W, height: H))
        dim.position = CGPoint(x: W / 2, y: H / 2)
        o.addChild(dim)
        let lv = Levels.level(id)
        let panel = cardStatsPanel(Levels.apply(Balance.adjusted(c), level: lv))
        panel.position = CGPoint(x: W / 2, y: H / 2 + 60)
        o.addChild(panel)
        // livello, copie e miglioramento
        let box = SKShapeNode(rectOf: CGSize(width: 320, height: 104), cornerRadius: 16)
        box.fillColor = UIColor(red: 0.04, green: 0.18, blue: 0.24, alpha: 0.97)
        box.strokeColor = UIColor(red: 0.97, green: 0.87, blue: 0.64, alpha: 1)
        box.lineWidth = 2
        box.position = CGPoint(x: W / 2, y: H / 2 - 112)
        o.addChild(box)
        let lt = outlinedLabel(lv >= Levels.maxLevel ? "LIVELLO MAX" : "LIVELLO \(lv)", size: 17, fill: UIColor(red: 1, green: 0.85, blue: 0.25, alpha: 1), thickness: 1.5)
        lt.position = CGPoint(x: W / 2 - 80, y: H / 2 - 78)
        o.addChild(lt)
        let bonus = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        bonus.text = String(format: "Vita e danni +%d%%", Int(round((Levels.multiplier(lv) - 1) * 100)))
        bonus.fontSize = 11
        bonus.fontColor = UIColor(white: 1, alpha: 0.8)
        bonus.position = CGPoint(x: W / 2 + 70, y: H / 2 - 80)
        o.addChild(bonus)
        if let cost = Levels.nextCost(id) {
            let have = Levels.copies(id)
            let barBg = SKShapeNode(rectOf: CGSize(width: 180, height: 14), cornerRadius: 7)
            barBg.fillColor = UIColor(white: 0, alpha: 0.45)
            barBg.strokeColor = .clear
            barBg.position = CGPoint(x: W / 2 - 55, y: H / 2 - 108)
            o.addChild(barBg)
            let ratio = min(1, CGFloat(have) / CGFloat(cost.copies))
            let fill = SKSpriteNode(color: ratio >= 1 ? UIColor(red: 0.35, green: 0.9, blue: 0.4, alpha: 1) : UIColor(red: 0.3, green: 0.6, blue: 1, alpha: 1),
                                    size: CGSize(width: max(1, 178 * ratio), height: 12))
            fill.anchorPoint = CGPoint(x: 0, y: 0.5)
            fill.position = CGPoint(x: W / 2 - 144, y: H / 2 - 108)
            o.addChild(fill)
            let cl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            cl.text = "\(have)/\(cost.copies) copie"
            cl.fontSize = 10
            cl.verticalAlignmentMode = .center
            cl.position = CGPoint(x: W / 2 - 55, y: H / 2 - 108)
            o.addChild(cl)
            let ok = Levels.canUpgrade(id)
            let b = chunkyButton("MIGLIORA \(cost.coins) 🐚", name: "btnUpgrade", color: ok ? UIColor(red: 0.2, green: 0.75, blue: 0.3, alpha: 1) : UIColor(white: 0.4, alpha: 1),
                                 size: CGSize(width: 120, height: 36), fontSize: 12)
            b.position = CGPoint(x: W / 2 + 92, y: H / 2 - 110)
            o.addChild(b)
            let hint = SKLabelNode(fontNamed: "AvenirNext-Medium")
            hint.text = ok ? "Pronta da migliorare!" : (have < cost.copies ? "Vinci partite per ottenere copie" : "Servono \(cost.coins) conchiglie (hai \(Missions.coins))")
            hint.fontSize = 11
            hint.fontColor = UIColor(white: 1, alpha: 0.75)
            hint.position = CGPoint(x: W / 2, y: H / 2 - 145)
            o.addChild(hint)
        } else {
            let mx = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
            mx.text = "Questa carta è al massimo della forza"
            mx.fontSize = 12
            mx.position = CGPoint(x: W / 2, y: H / 2 - 115)
            o.addChild(mx)
        }
        infoCardId = id
        let close = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        close.text = "Tocca fuori per chiudere"
        close.fontSize = 12
        close.position = CGPoint(x: W / 2, y: H / 2 - 190)
        o.addChild(close)
        addChild(o)
        infoOverlay = o
    }

    func buildMissions() {
        if Aehtra.online && !Aehtra.missionsAskedToday {
            UserDefaults.standard.set(Missions.todayKey(), forKey: "aehtra_missions_day")
            showLoading("✦ Aehtra sta scrivendo le tue missioni…")
            Aehtra.proposeMissions { [weak self] ok in
                self?.hideLoading()
                if ok { self?.toast("✦ Aehtra ha scritto nuove missioni per te") }
                if self?.tab == .missions { self?.show(.missions, animated: false) }
            }
        }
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
        sub.text = Aehtra.online ? "✦ Scritte da Aehtra in base a come giochi" : "Scelte dall'IA in base al tuo modo di giocare"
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
        let cv = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        cv.text = "Contenuti dal server: versione \(Content.version) · ultimo controllo \(Content.lastSync)"
        cv.fontSize = 10
        cv.fontColor = UIColor(white: 1, alpha: 0.6)
        cv.position = CGPoint(x: W / 2, y: 618)
        content.addChild(cv)
        let body = SKLabelNode(fontNamed: "AvenirNext-Medium")
        body.text = """
        • Vinci partite per ottenere bauli: si aprono col tempo (4 posti in Battaglia). Nel Negozio: regalo del giorno, offerte di carte e bauli.
        • Strada dei trofei: tocca la barra dei trofei per riscattare i premi.
        • Ogni carta va dal livello 1 al 10: vinci partite per ottenere copie, poi migliorala dal mazzo con le conchiglie (+10% vita e danni a livello).
        • Trascina una carta sulla tua metà di spiaggia per schierarla. Tienila premuta per vedere le statistiche.
        • Le carte costano ghiaccioli: si ricaricano da soli e nell'ultimo minuto vanno al doppio.
        • Ogni torretta abbattuta vale una corona. Se cade il bar vinci subito.
        • Se abbatti una torretta puoi schierare più avanti in quella corsia.
        • Vittoria +30 trofei, sconfitta −20: con i trofei sblocchi arene nuove.
        • Dopo ogni partita il coach ti dà consigli.
        • Eroi (Bagnino, Nonna, Squalo, Sirena, Re del Lido): in campo appare il loro tasto abilità.
        • Bandiera bianca in alto a sinistra per arrenderti, faccina in basso a destra per le emote.
        • Con Aehtra accesa: coach personale, sfide contro i suoi mazzi, missioni e bilanciamento scritti da lei.
        """
        body.fontSize = 13
        body.fontColor = .white
        body.numberOfLines = 0
        body.preferredMaxLayoutWidth = 290
        body.verticalAlignmentMode = .top
        body.position = CGPoint(x: W / 2, y: 604)
        content.addChild(body)

        let rep = chunkyButton("📊 RAPPORTO PER ANDREI", name: "btnReport", color: UIColor(red: 0.35, green: 0.30, blue: 0.85, alpha: 1),
                               size: CGSize(width: 230, height: 36), fontSize: 13)
        rep.position = CGPoint(x: W / 2, y: 130)
        content.addChild(rep)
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

    func names(at p: CGPoint) -> [String] {
        return nodes(at: p).compactMap { $0.name }
    }

    func cardId(atName n: String) -> (id: String, slot: Int?)? {
        if n.hasPrefix("col:") { return (String(n.dropFirst(4)), nil) }
        if n.hasPrefix("slot:"), let k = Int(n.dropFirst(5)), k < Profile.deck.count { return (Profile.deck[k], k) }
        return nil
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let p = touches.first?.location(in: self) else { return }
        touchStart = p
        dragging = false
        scrolling = false
        scrollStart = scrollY
        touchTime = Date().timeIntervalSince1970
        dragCandidate = nil
        dragFromSlot = nil
        if tab == .deck && infoOverlay == nil && !names(at: p).contains("btnBar") {
            for n in names(at: p) {
                if n.hasPrefix("col:") && !(p.y < collectionTop && p.y > collectionBottom) { continue }
                if let c = cardId(atName: n) { dragCandidate = c.id; dragFromSlot = c.slot; break }
            }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let p = touches.first?.location(in: self), tab == .deck, infoOverlay == nil else { return }
        let moved = hypot(p.x - touchStart.x, p.y - touchStart.y)
        let held = Date().timeIntervalSince1970 - touchTime
        // tenendo premuto (o muovendo in orizzontale) si trascina la carta; in verticale si scorre la collezione
        if !dragging && !scrolling, let id = dragCandidate, moved > 6, (held > 0.22 || abs(p.x - touchStart.x) > abs(p.y - touchStart.y) || dragFromSlot != nil),
           let c = Cards.byId(id) {
            dragging = true
            popup?.removeFromParent()
            popup = nil
            let g = cardTile(c)
            g.setScale(0.95)
            g.zPosition = 70
            g.alpha = 0.92
            addChild(g)
            dragGhost = g
            UISelectionFeedbackGenerator().selectionChanged()
        }
        if dragging, let g = dragGhost {
            g.position = CGPoint(x: p.x, y: p.y + 20)
            g.zRotation = (p.x - touchStart.x) * 0.002
            return
        }
        if touchStart.y < collectionTop && touchStart.y > collectionBottom && (scrolling || abs(p.y - touchStart.y) > 8) {
            scrolling = true
            scrollY = min(max(0, scrollStart + (p.y - touchStart.y)), maxScroll())
            collectionNode.position = CGPoint(x: 0, y: scrollY)
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        dragGhost?.removeFromParent()
        dragGhost = nil
        dragging = false
        scrolling = false
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let p = touches.first?.location(in: self) else { return }
        if dragging {
            dragging = false
            let ghost = dragGhost
            dragGhost = nil
            if let id = dragCandidate {
                let target = names(at: p).compactMap { n -> Int? in n.hasPrefix("slot:") ? Int(n.dropFirst(5)) : nil }.first
                if let k = target, dragFromSlot == nil {
                    ghost?.removeFromParent()
                    swap(slot: k, with: id)
                    return
                } else if let k = target, let from = dragFromSlot, k != from {
                    // riordina due carte del mazzo
                    var d = Profile.deck
                    d.swapAt(k, from)
                    Profile.deck = d
                    ghost?.removeFromParent()
                    show(.deck, animated: false)
                    return
                } else if dragFromSlot != nil && p.y < collectionTop && p.y > collectionBottom,
                          let colId = names(at: p).first(where: { $0.hasPrefix("col:") }).map({ String($0.dropFirst(4)) }), let from = dragFromSlot {
                    ghost?.removeFromParent()
                    swap(slot: from, with: colId)
                    return
                }
            }
            ghost?.run(SKAction.sequence([SKAction.group([SKAction.fadeOut(withDuration: 0.15), SKAction.scale(to: 0.5, duration: 0.15)]), SKAction.removeFromParent()]))
            return
        }
        if scrolling { scrolling = false; return }
        let all = names(at: p)
        if let info = infoOverlay {
            if all.contains("btnUpgrade"), let id = infoCardId {
                if Levels.upgrade(id) {
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    info.removeFromParent()
                    infoOverlay = nil
                    show(.deck, animated: false)
                    coinLabel.text = "🐚 \(Missions.coins)"
                    showInfo(id)
                    toast("⬆ \(Cards.byId(id)?.name ?? id) al livello \(Levels.level(id))!")
                } else {
                    UINotificationFeedbackGenerator().notificationOccurred(.warning)
                }
                return
            }
            if all.contains("btnUpgrade") { return }
            if let r = all.first(where: { $0.hasPrefix("btnRush") }), let i = Int(r.dropFirst(7)) {
                let cost = Chests.rushCost(i)
                if Missions.coins >= cost, Chests.slots[i] != nil {
                    Missions.coins -= cost
                    info.removeFromParent()
                    infoOverlay = nil
                    if let res = Chests.openSlot(i) { showChestOpen(type: res.type, cards: res.cards, coins: res.coins) }
                    show(.battle, animated: false)
                } else {
                    UINotificationFeedbackGenerator().notificationOccurred(.warning)
                }
                return
            }
            if let r = all.first(where: { $0.hasPrefix("btnRoadClaim") }), let t = Int(r.dropFirst(12)),
               let rw = TrophyRoad.rewards.first(where: { $0.trophies == t }) {
                info.removeFromParent()
                infoOverlay = nil
                if let res = TrophyRoad.claim(rw) {
                    if let op = res.opened, let ct = rw.chest {
                        showChestOpen(type: ct, cards: op.cards, coins: op.coins + rw.coins)
                    } else {
                        Sfx.play("coin", on: self)
                        toast("🏆 Premio riscattato: " + res.text)
                        showRoad()
                    }
                }
                coinLabel.text = "🐚 \(Missions.coins)"
                if tab == .battle { show(.battle, animated: false) }
                return
            }
            if all.contains("btnApplySwap"), let v = pendingVerdict, let r = v.remove, let a = v.add, let i = Profile.deck.firstIndex(of: r) {
                var d = Profile.deck
                d[i] = a
                Profile.deck = d
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                info.removeFromParent()
                infoOverlay = nil
                show(.deck, animated: false)
                return
            }
            if all.contains("btnAskRate") {
                guard Aehtra.online else { return }
                info.removeFromParent()
                infoOverlay = nil
                showLoading("✦ Aehtra sta valutando il tuo mazzo…")
                DeckAdvisor.askAehtra(Profile.deck) { [weak self] v in
                    self?.hideLoading()
                    if let v = v { self?.showVerdict(v) } else { self?.toast("Aehtra non ha risposto in tempo.") }
                }
                return
            }
            info.removeFromParent()
            infoOverlay = nil
            return
        }
        // il popup ha la precedenza
        if let pop = popup, let id = pop.userData?["id"] as? String {
            if all.contains("btnUse") {
                pendingCard = id
                popup?.removeFromParent()
                popup = nil
                show(.deck, animated: false)
                return
            }
            if all.contains("btnInfo") {
                showInfo(id)
                return
            }
            pop.removeFromParent()
            popup = nil
        }
        let priority = all.first(where: { $0.hasPrefix("btn") && $0 != "btnBar" }) ?? (all.contains("btnBar") ? "btnBar" : nil)
        guard let tapped = priority ?? all.first(where: { $0.hasPrefix("nav") || $0.hasPrefix("slot:") || $0.hasPrefix("col:") }) else {
            return
        }
        switch tapped {
        case "navShop": pendingCard = nil; show(.shop)
        case "btnSkins": show(.missions)
        case "btnRoad": showRoad()
        case "btnGift":
            if let g = Shop.claimGift() {
                Sfx.play("coin", on: self)
                toast("🎁 Regalo: " + g)
                show(.shop, animated: false)
            }
        case let n where n.hasPrefix("btnChest"):
            if let i = Int(n.dropFirst(8)) { tapChest(i) }
        case let n where n.hasPrefix("btnOffer"):
            if let i = Int(n.dropFirst(8)) {
                if Shop.buy(i) {
                    Sfx.play("coin", on: self)
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    toast("🛍️ Comprate \(Shop.offers[i].copies) copie di \(Cards.byId(Shop.offers[i].cardId)?.name ?? "")")
                } else if !Shop.bought(i) {
                    UINotificationFeedbackGenerator().notificationOccurred(.warning)
                }
                show(.shop, animated: false)
            }
        case let n where n.hasPrefix("btnBuyChest"):
            if let k = Int(n.dropFirst(11)), k < Shop.chestPrices.count {
                let (t, price) = Shop.chestPrices[k]
                if Missions.coins >= price {
                    Missions.coins -= price
                    let r = Chests.open(type: t)
                    show(.shop, animated: false)
                    showChestOpen(type: t, cards: r.cards, coins: r.coins)
                } else {
                    UINotificationFeedbackGenerator().notificationOccurred(.warning)
                    toast("Servono \(price) 🐚 (ne hai \(Missions.coins))")
                }
            }
        case "navDeck": pendingCard = nil; pendingSlot = nil; show(.deck)
        case "navBattle": pendingCard = nil; show(.battle)
        case "navRules": pendingCard = nil; show(.rules)
        case "navMissions": pendingCard = nil; show(.missions)
        case "navNews": pendingCard = nil; show(.news)
        case "btnRate": showVerdict(DeckAdvisor.evaluate(Profile.deck))
        case "btnReport": showReport()
        case "btnModeClassic":
            GameScene.doubleMode = false
            show(.battle, animated: false)
        case "btnModeDouble":
            GameScene.doubleMode = true
            show(.battle, animated: false)
        case "btnSort":
            sortMode = (sortMode + 1) % 3
            scrollY = 0
            show(.deck, animated: false)
        case "btnCancelSwap":
            pendingCard = nil
            pendingSlot = nil
            show(.deck, animated: false)
        case "btnInfoSel":
            if let id = pendingCard ?? pendingSlot.map({ Profile.deck[$0] }) { showInfo(id) }
        case "btnAehtra":
            startAehtraChallenge()
        case "btnAehtraInfo":
            toast(Aehtra.online ? "Aehtra è attiva: coach, sfide, missioni e bilanciamento sono suoi." : "Aehtra è spenta: il gioco usa l'IA locale. Accendila dal pod per averla in partita.")
        case "btnBattle":
            GameScene.aehtraDeck = nil
            GameScene.aehtraPlan = nil
            pressAnimation(content.childNode(withName: "btnBattle"))
            let game = GameScene(size: size)
            game.scaleMode = scaleMode
            game.backgroundColor = backgroundColor
            view?.presentScene(game, transition: SKTransition.doorsOpenHorizontal(withDuration: 0.7))
        default:
            if tapped.hasPrefix("btnDeckSlot"), let k = Int(tapped.dropFirst(11)) {
                Profile.deckIndex = k
                pendingCard = nil
                scrollY = 0
                show(.deck, animated: false)
                return
            }
            if tapped.hasPrefix("slot:"), let k = Int(tapped.dropFirst(5)) {
                if let id = pendingCard {
                    swap(slot: k, with: id)
                } else {
                    pendingSlot = pendingSlot == k ? nil : k
                    UISelectionFeedbackGenerator().selectionChanged()
                    show(.deck, animated: false)
                }
                return
            }
            if tapped.hasPrefix("col:") {
                guard p.y < collectionTop && p.y > collectionBottom else { return }
                let id = String(tapped.dropFirst(4))
                if let k = pendingSlot {
                    swap(slot: k, with: id)
                } else {
                    pendingCard = pendingCard == id ? nil : id
                    UISelectionFeedbackGenerator().selectionChanged()
                    show(.deck, animated: false)
                }
                return
            }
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
        }
    }
}
