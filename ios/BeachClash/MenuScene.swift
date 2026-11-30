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
        Aehtra.refresh(force: true) { [weak self] on in if on { Lines.refresh(); BotBrain.askAehtra(); self?.refreshAdventures() } }
        // aggiornamenti dal server AFFINITY (immagini e animazioni nuove senza reinstallare)
        if !MenuScene.contentChecked {
            MenuScene.contentChecked = true
            startContentSync(force: true)
        }
        NotificationCenter.default.addObserver(self, selector: #selector(appActive), name: UIApplication.didBecomeActiveNotification, object: nil)
        run(SKAction.repeatForever(SKAction.sequence([SKAction.wait(forDuration: 30), SKAction.run { Aehtra.refresh(force: true) }])))
    }

    // MARK: Aggiornamento contenuti dal server

    var dlNode: SKNode?
    @objc func appActive() { startContentSync(force: false) }
    func startContentSync(force: Bool) {
        Content.sync(force: force, progress: { [weak self] done, total in
            self?.showDownload(done, total)
        }, done: { [weak self] n in
            guard let self = self else { return }
            self.dlNode?.run(SKAction.sequence([SKAction.fadeOut(withDuration: 0.3), SKAction.removeFromParent()]))
            self.dlNode = nil
            guard n > 0 else { return }
            self.toast("🌊 Contenuti aggiornati: \(n) novità dal server")
            self.show(self.tab, animated: false)
        })
    }
    func showDownload(_ done: Int, _ total: Int) {
        guard total > 30 else { return }
        if dlNode == nil {
            let n = SKNode()
            n.zPosition = 95
            n.position = CGPoint(x: W / 2, y: H - 92)
            let bg = SKShapeNode(rectOf: CGSize(width: 250, height: 34), cornerRadius: 12)
            bg.fillColor = UIColor(red: 0.23, green: 0.14, blue: 0.09, alpha: 0.9)
            bg.strokeColor = UIColor(white: 1, alpha: 0.8)
            bg.lineWidth = 1.5
            n.addChild(bg)
            let track = SKShapeNode(rectOf: CGSize(width: 220, height: 7), cornerRadius: 3.5)
            track.fillColor = UIColor(white: 1, alpha: 0.2)
            track.strokeColor = .clear
            track.position = CGPoint(x: 0, y: -9)
            n.addChild(track)
            let fill = SKSpriteNode(color: UIColor(red: 1, green: 0.83, blue: 0.3, alpha: 1), size: CGSize(width: 1, height: 7))
            fill.anchorPoint = CGPoint(x: 0, y: 0.5)
            fill.position = CGPoint(x: -110, y: -9)
            fill.name = "fill"
            n.addChild(fill)
            let l = SKLabelNode(fontNamed: "AvenirNext-Bold")
            l.fontSize = 11
            l.fontColor = .white
            l.position = CGPoint(x: 0, y: 2)
            l.name = "lbl"
            n.addChild(l)
            addChild(n)
            dlNode = n
        }
        let r = CGFloat(done) / CGFloat(max(1, total))
        (dlNode?.childNode(withName: "fill") as? SKSpriteNode)?.size = CGSize(width: max(1, 220 * r), height: 7)
        (dlNode?.childNode(withName: "lbl") as? SKLabelNode)?.text = "🌊 Scarico la grafica nuova… \(Int(r * 100))%"
    }

    // MARK: Sfondo animato

    func buildBackground() {
        let tex = Art.arenaTexture()
        let bg = SKSpriteNode(texture: tex)
        let h = H, w = H * tex.size().width / max(1, tex.size().height)
        bg.size = CGSize(width: max(W, w), height: h)
        bg.position = CGPoint(x: W / 2, y: H / 2)
        bg.zPosition = -10
        addChild(bg)
        // velature in alto e in basso per leggere l'interfaccia
        for (y, up) in [(H, true), (CGFloat(0), false)] {
            let shade = SKSpriteNode(texture: Sprites.make(up ? "menu-shade-top" : "menu-shade-bottom", CGSize(width: W, height: 140)) { g, sz in
                let c1 = UIColor(red: 0.04, green: 0.16, blue: 0.28, alpha: 0.75), c2 = UIColor(red: 0.04, green: 0.16, blue: 0.28, alpha: 0)
                if let gr = Sprites.gradient(up ? [c1, c2] : [c2, c1], [0, 1]) {
                    g.drawLinearGradient(gr, start: .zero, end: CGPoint(x: 0, y: sz.height), options: [])
                }
            }, size: CGSize(width: W, height: 140))
            shade.anchorPoint = CGPoint(x: 0.5, y: up ? 1 : 0)
            shade.position = CGPoint(x: W / 2, y: y)
            shade.zPosition = -9
            addChild(shade)
        }
    }

    /// Immagine del kit grafico (WebP incluso nell'app)
    func kit(_ name: String, width: CGFloat? = nil, height: CGFloat? = nil) -> SKSpriteNode {
        let t = Sprites.external(name) ?? SKTexture()
        let n = SKSpriteNode(texture: t)
        let ts = t.size()
        if let w = width { n.size = CGSize(width: w, height: w * ts.height / max(1, ts.width)) }
        else if let h = height { n.size = CGSize(width: h * ts.width / max(1, ts.height), height: h) }
        return n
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
            GameScene.mode = .normal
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
        func pill(_ x: CGFloat, _ w: CGFloat) {
            let b = SKShapeNode(rectOf: CGSize(width: w, height: 32), cornerRadius: 16)
            b.fillColor = UIColor(red: 0.06, green: 0.14, blue: 0.24, alpha: 0.82)
            b.strokeColor = UIColor(red: 1, green: 0.84, blue: 0.35, alpha: 0.9)
            b.lineWidth = 2
            b.position = CGPoint(x: x, y: H - 32)
            b.zPosition = 30
            addChild(b)
        }
        let games = Profile.wins + Profile.losses
        // livello: cornice di corda con il numero e barra di avanzamento
        pill(104, 128)
        let frame = kit("ui_level_frame", width: 46)
        frame.position = CGPoint(x: 42, y: H - 32)
        frame.zPosition = 32
        addChild(frame)
        let lv = outlinedLabel("\(1 + games / 5)", size: 15, fill: .white, thickness: 1.4)
        lv.position = CGPoint(x: 42, y: H - 32)
        lv.zPosition = 33
        addChild(lv)
        let lt = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        lt.text = "Livello"
        lt.fontSize = 11
        lt.horizontalAlignmentMode = .left
        lt.position = CGPoint(x: 70, y: H - 30)
        lt.zPosition = 31
        addChild(lt)
        let xb = SKShapeNode(rectOf: CGSize(width: 86, height: 7), cornerRadius: 3.5)
        xb.fillColor = UIColor(white: 0, alpha: 0.5)
        xb.strokeColor = .clear
        xb.position = CGPoint(x: 113, y: H - 40)
        xb.zPosition = 31
        addChild(xb)
        let xf = SKSpriteNode(color: UIColor(red: 0.45, green: 0.8, blue: 1, alpha: 1), size: CGSize(width: max(2, 84 * CGFloat(games % 5) / 5), height: 5))
        xf.anchorPoint = CGPoint(x: 0, y: 0.5)
        xf.position = CGPoint(x: 71, y: H - 40)
        xf.zPosition = 32
        addChild(xf)
        // trofei
        pill(220, 86)
        let tr = kit("ui_trophy", width: 26)
        tr.position = CGPoint(x: 190, y: H - 32)
        tr.zPosition = 31
        addChild(tr)
        trophyLabel.text = "\(Profile.trophies)"
        trophyLabel.fontSize = 15
        trophyLabel.horizontalAlignmentMode = .left
        trophyLabel.verticalAlignmentMode = .center
        trophyLabel.position = CGPoint(x: 206, y: H - 32)
        trophyLabel.zPosition = 31
        addChild(trophyLabel)
        // conchiglie
        pill(310, 86)
        let sh = kit("ui_shell", width: 24)
        sh.position = CGPoint(x: 280, y: H - 32)
        sh.zPosition = 31
        addChild(sh)
        coinLabel.text = "\(Missions.coins)"
        coinLabel.fontSize = 15
        coinLabel.horizontalAlignmentMode = .left
        coinLabel.verticalAlignmentMode = .center
        coinLabel.position = CGPoint(x: 296, y: H - 32)
        coinLabel.zPosition = 31
        addChild(coinLabel)
    }

    func buildNav() {
        let base = SKSpriteNode(color: UIColor(red: 0.09, green: 0.19, blue: 0.38, alpha: 1), size: CGSize(width: W, height: 40))
        base.anchorPoint = CGPoint(x: 0.5, y: 0)
        base.position = CGPoint(x: W / 2, y: 0)
        base.zPosition = 29
        addChild(base)
        let plank = kit("ui_navbar", width: W + 14)
        plank.size = CGSize(width: W + 14, height: 46)
        plank.position = CGPoint(x: W / 2, y: 52)
        plank.zPosition = 30
        addChild(plank)
        let items: [(Tab, String, String, String)] = [(.shop, "Negozio", "navShop", "ui_nav_shop"), (.deck, "Mazzo", "navDeck", "ui_nav_deck"),
                                                      (.battle, "Battaglia", "navBattle", "ui_nav_battle"), (.missions, "Missioni", "navMissions", "ui_nav_quests"),
                                                      (.news, "Gazzetta", "navNews", "ui_nav_news"), (.rules, "Regole", "navRules", "ui_nav_rules")]
        for (i, (t, title, name, img)) in items.enumerated() {
            let n = SKNode()
            n.position = CGPoint(x: 30 + CGFloat(i) * 60, y: 58)
            n.zPosition = 32
            n.name = name
            let hit = SKShapeNode(rectOf: CGSize(width: 58, height: 76), cornerRadius: 12)
            hit.fillColor = UIColor(white: 1, alpha: 0.001)
            hit.strokeColor = .clear
            hit.name = name
            n.addChild(hit)
            let glow = SKShapeNode(circleOfRadius: 34)
            glow.fillColor = UIColor(red: 1, green: 0.93, blue: 0.55, alpha: 0.35)
            glow.strokeColor = .clear
            glow.glowWidth = 14
            glow.name = "glow"
            glow.isHidden = true
            glow.zPosition = -1
            n.addChild(glow)
            let icon = kit(img, width: 48)
            if icon.size.height > 48 { icon.size = CGSize(width: 48 * icon.size.width / icon.size.height, height: 48) }
            icon.name = name
            n.addChild(icon)
            let l = outlinedLabel(title, size: 11, fill: .white, thickness: 1.3)
            l.position = CGPoint(x: 0, y: -42)
            l.name = "label"
            l.isHidden = true
            n.addChild(l)
            addChild(n)
            navButtons[t] = n
        }
        // pallini rossi per le novità
        var badges: [Tab: Int] = [:]
        badges[.shop] = Shop.giftClaimed ? 0 : 1
        badges[.missions] = Missions.current.filter { $0.done && !$0.claimed }.count
        for (t, c) in badges where c > 0 {
            guard let n = navButtons[t] else { continue }
            let b = SKShapeNode(circleOfRadius: 9)
            b.fillColor = UIColor(red: 0.9, green: 0.15, blue: 0.15, alpha: 1)
            b.strokeColor = .white
            b.lineWidth = 1.5
            b.position = CGPoint(x: 18, y: 20)
            b.zPosition = 5
            n.addChild(b)
            let bl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            bl.text = "\(c)"
            bl.fontSize = 10
            bl.verticalAlignmentMode = .center
            b.addChild(bl)
        }
    }

    func highlightNav() {
        for (t, n) in navButtons {
            let on = t == tab
            n.removeAction(forKey: "sel")
            n.run(SKAction.group([SKAction.scale(to: on ? 1.35 : 0.95, duration: 0.15), SKAction.moveTo(y: on ? 72 : 58, duration: 0.15)]), withKey: "sel")
            n.childNode(withName: "glow")?.isHidden = !on
            n.childNode(withName: "label")?.isHidden = !on
            n.zPosition = on ? 34 : 32
        }
    }

    // MARK: Schermate

    func show(_ t: Tab, animated: Bool = true) {
        tab = t
        // copie arrivate da negozio, regali o strada dei trofei: le carte salgono da sole
        let ups = Levels.autoUpgrade()
        if !ups.isEmpty {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            toast("⬆ " + Levels.upgradeText(ups))
        }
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
        coinLabel.text = "\(Missions.coins)"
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
        // la tua base al centro dell'arena, come la torre del Re
        for x in [CGFloat(72), CGFloat(W - 72)] {
            let tw = SKSpriteNode(texture: Sprites.lifeguardTower(team: 0, color: Missions.skinColor))
            tw.size = CGSize(width: 70, height: 76)
            tw.anchorPoint = CGPoint(x: 0.5, y: 0.04)
            tw.position = CGPoint(x: x, y: 362)
            content.addChild(tw)
        }
        let bar = SKSpriteNode(texture: Sprites.beachBar(team: 0))
        bar.size = CGSize(width: 150, height: 140)
        bar.anchorPoint = CGPoint(x: 0.5, y: 0.04)
        bar.position = CGPoint(x: W / 2, y: 378)
        content.addChild(bar)
        // due eroi del mazzo che respirano accanto al bar
        let heroes = Profile.deck.compactMap { Cards.byId($0) }.filter { !$0.isSpell && !$0.isBuilding }.prefix(2)
        for (i, d) in heroes.enumerated() {
            let tex = Sprites.dirFrames(d.id)["front"]?.first ?? Sprites.unit(d)
            let hero = SKSpriteNode(texture: tex)
            hero.size = CGSize(width: 92, height: 92)
            hero.anchorPoint = CGPoint(x: 0.5, y: 0.05)
            hero.position = CGPoint(x: i == 0 ? 118 : W - 118, y: 342)
            hero.xScale = i == 0 ? 1 : -1
            hero.name = "navDeck"
            let shadow = SKShapeNode(ellipseOf: CGSize(width: 54, height: 14))
            shadow.fillColor = UIColor(white: 0, alpha: 0.28)
            shadow.strokeColor = .clear
            shadow.position = CGPoint(x: hero.position.x, y: 346)
            content.addChild(shadow)
            content.addChild(hero)
            hero.run(SKAction.sequence([SKAction.wait(forDuration: Double(i) * 0.5),
                                        SKAction.repeatForever(SKAction.sequence([SKAction.scaleY(to: 1.04, duration: 0.9), SKAction.scaleY(to: 1.0, duration: 0.9)]))]))
        }
        // insegna di legno con l'arena
        let ai = Profile.arenaIndex
        let sign = kit("ui_sign", width: 196)
        sign.position = CGPoint(x: W / 2, y: 628)
        content.addChild(sign)
        let a1 = outlinedLabel("ARENA \(ai + 1)", size: 12, fill: UIColor(red: 1, green: 0.9, blue: 0.62, alpha: 1), thickness: 1.2)
        a1.position = CGPoint(x: W / 2, y: 616)
        content.addChild(a1)
        let a2 = outlinedLabel(Profile.arenas[ai].name.uppercased(), size: 17, fill: .white, thickness: 1.8)
        a2.position = CGPoint(x: W / 2, y: 596)
        content.addChild(a2)
        // trofei e strada dei trofei
        let tp = SKShapeNode(rectOf: CGSize(width: 150, height: 30), cornerRadius: 15)
        tp.fillColor = UIColor(red: 0.06, green: 0.14, blue: 0.24, alpha: 0.85)
        tp.strokeColor = UIColor(red: 1, green: 0.84, blue: 0.35, alpha: 0.9)
        tp.lineWidth = 2
        tp.position = CGPoint(x: W / 2, y: 536)
        tp.name = "btnRoad"
        tp.zPosition = 6
        content.addChild(tp)
        let ti = kit("ui_trophy", width: 24)
        ti.position = CGPoint(x: W / 2 - 52, y: 536)
        ti.zPosition = 7
        ti.name = "btnRoad"
        content.addChild(ti)
        var nextT = "max"
        if ai + 1 < Profile.arenas.count { nextT = "\(Profile.arenas[ai + 1].trophies)" }
        let tl = outlinedLabel("\(Profile.trophies) / \(nextT) ›", size: 13, fill: UIColor(red: 1, green: 0.86, blue: 0.4, alpha: 1), thickness: 1.2)
        tl.position = CGPoint(x: W / 2 + 12, y: 536)
        tl.zPosition = 7
        tl.name = "btnRoad"
        content.addChild(tl)
        let nr = TrophyRoad.claimable.count
        if nr > 0 {
            let rl = outlinedLabel("🎁 \(nr) premi da riscattare", size: 11, fill: UIColor(red: 0.5, green: 1, blue: 0.6, alpha: 1), thickness: 1.2)
            rl.position = CGPoint(x: W / 2, y: 512)
            rl.name = "btnRoad"
            content.addChild(rl)
            rl.run(SKAction.repeatForever(SKAction.sequence([SKAction.scale(to: 1.08, duration: 0.4), SKAction.scale(to: 1, duration: 0.4)])))
        }
        // pulsanti: Doppio, BATTAGLIA, Aehtra
        let battle = kit("ui_btn_yellow")
        battle.size = CGSize(width: 196, height: 74)
        battle.position = CGPoint(x: W / 2, y: 256)
        battle.name = "btnBattle"
        content.addChild(battle)
        let bl = outlinedLabel("BATTAGLIA", size: 25, fill: .white, thickness: 2.6)
        bl.position = CGPoint(x: 0, y: 2)
        bl.name = "btnBattle"
        battle.addChild(bl)
        battle.run(SKAction.repeatForever(SKAction.sequence([SKAction.scale(to: 1.04, duration: 0.7), SKAction.scale(to: 1.0, duration: 0.7)])))
        for (img, name, title, sub, x) in [("ui_btn_blue", "btnModeToggle", GameScene.doubleMode ? "2x" : "1x", GameScene.doubleMode ? "Doppio" : "Classica", CGFloat(46)),
                                           ("ui_btn_purple", "btnAehtra", "✦", Aehtra.online ? "Aehtra" : "Spenta", W - 46)] {
            let b = kit(img)
            b.size = CGSize(width: 64, height: 64)
            b.position = CGPoint(x: x, y: 256)
            b.name = name
            if name == "btnAehtra" && !Aehtra.online { b.alpha = 0.6 }
            content.addChild(b)
            let t = outlinedLabel(title, size: 19, fill: UIColor(red: 1, green: 0.95, blue: 0.75, alpha: 1), thickness: 1.8)
            t.position = CGPoint(x: 0, y: 6)
            t.name = name
            b.addChild(t)
            let s2 = outlinedLabel(sub, size: 8.5, fill: .white, thickness: 1)
            s2.position = CGPoint(x: 0, y: -18)
            s2.name = name
            b.addChild(s2)
        }
        buildAdventureButtons()
        buildChestSlots()
    }

    // MARK: Bauli

    func buildChestSlots() {
        let slots = Chests.slots
        for i in 0..<Chests.slotCount {
            let x = W / 2 - 123 + CGFloat(i) * 82
            let box = kit("ui_btn_blue")
            box.size = CGSize(width: 76, height: 80)
            box.position = CGPoint(x: x, y: 150)
            box.name = "btnChest\(i)"
            content.addChild(box)
            guard let s = slots[i] else {
                box.alpha = 0.45
                let l = outlinedLabel("Vuoto", size: 10, fill: UIColor(white: 1, alpha: 0.85), thickness: 1)
                l.position = CGPoint(x: x, y: 147)
                content.addChild(l)
                continue
            }
            let ic = kit("chest_\(min(3, s.type))", width: 52)
            if ic.size.height > 50 { ic.size = CGSize(width: 50 * ic.size.width / ic.size.height, height: 50) }
            ic.position = CGPoint(x: x, y: 162)
            ic.name = "btnChest\(i)"
            content.addChild(ic)
            let st = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            st.fontSize = 10
            st.verticalAlignmentMode = .center
            st.position = CGPoint(x: x, y: 124)
            st.name = "btnChest\(i)"
            content.addChild(st)
            let ct = Chests.types[s.type]
            let update = { [weak st] in
                guard let st = st else { return }
                if Chests.isReady(i) {
                    st.text = "APRI!"
                    st.fontColor = UIColor(red: 0.6, green: 1, blue: 0.6, alpha: 1)
                } else if Chests.unlocking == i {
                    st.text = Chests.remainingText(i)
                    st.fontColor = UIColor(red: 1, green: 0.9, blue: 0.45, alpha: 1)
                } else {
                    st.text = "\(Int(ct.hours))h · tocca"
                    st.fontColor = .white
                }
            }
            update()
            st.run(SKAction.repeatForever(SKAction.sequence([SKAction.wait(forDuration: 1), SKAction.run(update)])))
            if Chests.isReady(i) {
                ic.run(SKAction.repeatForever(SKAction.sequence([SKAction.rotate(toAngle: 0.12, duration: 0.12), SKAction.rotate(toAngle: -0.12, duration: 0.12),
                                                                 SKAction.rotate(toAngle: 0, duration: 0.12), SKAction.wait(forDuration: 0.8)])))
                let g = SKShapeNode(circleOfRadius: 30)
                g.fillColor = UIColor(red: 1, green: 0.95, blue: 0.5, alpha: 0.3)
                g.strokeColor = .clear
                g.glowWidth = 10
                g.position = CGPoint(x: x, y: 160)
                g.zPosition = -0.5
                content.addChild(g)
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
        coinLabel.text = "\(Missions.coins)"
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
        let ic = kit("chest_\(min(3, t))", width: 130)
        if ic.size.height > 120 { ic.size = CGSize(width: 120 * ic.size.width / ic.size.height, height: 120) }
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
        let ups = Levels.autoUpgrade()
        coinLabel.text = "\(Missions.coins)"
        if !ups.isEmpty {
            let ul = outlinedLabel("⬆ " + Levels.upgradeText(ups), size: 13, fill: UIColor(red: 0.45, green: 1, blue: 0.5, alpha: 1), thickness: 1.4)
            ul.position = CGPoint(x: W / 2, y: H / 2 + 34)
            o.addChild(ul)
        }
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
            let ic = kit("chest_\(min(3, t))", width: 62)
            if ic.size.height > 56 { ic.size = CGSize(width: 56 * ic.size.width / ic.size.height, height: 56) }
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
        if let need = Levels.nextCost(c.id) {
            // barra delle copie: quanto manca al prossimo livello
            let have = Levels.copies(c.id)
            let r = min(1, CGFloat(have) / CGFloat(need.copies))
            let bg = SKShapeNode(rectOf: CGSize(width: 50, height: 7), cornerRadius: 3.5)
            bg.fillColor = UIColor(white: 0, alpha: 0.55)
            bg.strokeColor = UIColor(white: 1, alpha: 0.6)
            bg.lineWidth = 1
            bg.position = CGPoint(x: 0, y: -40)
            bg.zPosition = 4
            n.addChild(bg)
            let fl = SKSpriteNode(color: r >= 1 ? UIColor(red: 0.35, green: 0.95, blue: 0.4, alpha: 1) : UIColor(red: 0.35, green: 0.7, blue: 1, alpha: 1),
                                  size: CGSize(width: max(1, 48 * r), height: 5))
            fl.anchorPoint = CGPoint(x: 0, y: 0.5)
            fl.position = CGPoint(x: -24, y: -40)
            fl.zPosition = 5
            n.addChild(fl)
        }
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

    var proposedDeck: [String]?
    /// Anteprima del mazzo costruito da Aehtra: 8 carte, nome, strategia e voto, con i tasti per usarlo
    func showDeckProposal(_ deck: [String], name: String, plan: String, byAehtra: Bool) {
        proposedDeck = deck
        infoOverlay?.removeFromParent()
        let o = SKNode()
        o.zPosition = 60
        let dim = SKSpriteNode(color: UIColor(white: 0, alpha: 0.65), size: CGSize(width: W, height: H))
        dim.position = CGPoint(x: W / 2, y: H / 2)
        o.addChild(dim)
        let panel = SKShapeNode(rectOf: CGSize(width: 336, height: 470), cornerRadius: 20)
        panel.fillColor = UIColor(red: 0.06, green: 0.08, blue: 0.2, alpha: 0.98)
        panel.strokeColor = UIColor(red: 0.45, green: 0.85, blue: 1, alpha: 1)
        panel.lineWidth = 3
        panel.position = CGPoint(x: W / 2, y: H / 2)
        o.addChild(panel)
        let t = outlinedLabel((byAehtra ? "✦ " : "") + String(name.prefix(26)).uppercased(), size: 18, fill: UIColor(red: 0.6, green: 0.9, blue: 1, alpha: 1), thickness: 1.6)
        t.position = CGPoint(x: W / 2, y: H / 2 + 205)
        o.addChild(t)
        for (i, id) in deck.prefix(8).enumerated() {
            guard let c = Cards.byId(id) else { continue }
            let tile = cardTile(c)
            tile.setScale(0.78)
            tile.position = CGPoint(x: W / 2 - 114 + CGFloat(i % 4) * 76, y: H / 2 + 128 - CGFloat(i / 4) * 92)
            o.addChild(tile)
        }
        let v = DeckAdvisor.evaluate(deck)
        let avg = Double(deck.compactMap { Cards.byId($0)?.cost }.reduce(0, +)) / 8
        let info = SKLabelNode(fontNamed: "AvenirNext-Bold")
        info.text = String(format: "Voto %.1f · costo medio %.1f", v.score, avg)
        info.fontSize = 13
        info.fontColor = UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 1)
        info.position = CGPoint(x: W / 2, y: H / 2 - 50)
        o.addChild(info)
        let p = SKLabelNode(fontNamed: "AvenirNext-Medium")
        p.text = plan.isEmpty ? v.comment : String(plan.prefix(220))
        p.fontSize = 12
        p.fontColor = .white
        p.numberOfLines = 0
        p.preferredMaxLayoutWidth = 296
        p.verticalAlignmentMode = .top
        p.position = CGPoint(x: W / 2, y: H / 2 - 64)
        o.addChild(p)
        let use = chunkyButton("USA NEL MAZZO \(Profile.deckIndex + 1)", name: "btnUseProposal", color: UIColor(red: 0.2, green: 0.75, blue: 0.4, alpha: 1),
                               size: CGSize(width: 190, height: 40), fontSize: 14)
        use.position = CGPoint(x: W / 2 - 50, y: H / 2 - 196)
        o.addChild(use)
        let again = chunkyButton("ALTRO", name: "btnBuildDeck", color: UIColor(red: 0.35, green: 0.30, blue: 0.85, alpha: 1), size: CGSize(width: 90, height: 40), fontSize: 13)
        again.position = CGPoint(x: W / 2 + 100, y: H / 2 - 196)
        o.addChild(again)
        addChild(o)
        infoOverlay = o
    }

    func showVerdict(_ v: DeckVerdict) {
        pendingVerdict = v
        infoOverlay?.removeFromParent()
        let o = SKNode()
        o.zPosition = 60
        let dim = SKSpriteNode(color: UIColor(white: 0, alpha: 0.6), size: CGSize(width: W, height: H))
        dim.position = CGPoint(x: W / 2, y: H / 2)
        o.addChild(dim)
        let panel = SKShapeNode(rectOf: CGSize(width: 320, height: 390), cornerRadius: 20)
        panel.fillColor = UIColor(red: 0.04, green: 0.18, blue: 0.24, alpha: 0.98)
        panel.strokeColor = v.byAehtra ? UIColor(red: 0.45, green: 0.85, blue: 1, alpha: 1) : UIColor(red: 0.97, green: 0.87, blue: 0.64, alpha: 1)
        panel.lineWidth = 3
        panel.position = CGPoint(x: W / 2, y: H / 2 - 10)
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
        let full = chunkyButton(Aehtra.online ? "✦ AEHTRA, FAMMI UN MAZZO COMPLETO" : "CREA UN MAZZO COMPLETO", name: "btnBuildDeck",
                                color: UIColor(red: 0.35, green: 0.30, blue: 0.85, alpha: 1), size: CGSize(width: 290, height: 40), fontSize: 13)
        full.position = CGPoint(x: W / 2, y: H / 2 - 158)
        o.addChild(full)
        let close = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        close.text = "Tocca fuori per chiudere"
        close.fontSize = 11
        close.fontColor = UIColor(white: 1, alpha: 0.6)
        close.position = CGPoint(x: W / 2, y: H / 2 - 222)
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
        if Aehtra.online && aehtraIssue.isEmpty && UserDefaults.standard.string(forKey: "gazzetta_day") != Missions.todayKey() {
            showLoading("✦ Aehtra sta scrivendo la Gazzetta di oggi…")
            Chronicle.refreshGazzetta { [weak self] ok in
                DispatchQueue.main.async {
                    self?.hideLoading()
                    // ricostruisce solo se Aehtra ha davvero scritto: evita il ciclo infinito che chiudeva l'app
                    if ok, self?.tab == .news, !Chronicle.aehtraIssue.isEmpty { self?.show(.news, animated: false) }
                }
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
        • Trascina una carta sulla tua metà di spiaggia per schierarla; tienila premuta per le statistiche.
        • Le carte costano ghiaccioli: si ricaricano da soli, nell'ultimo minuto vanno al doppio.
        • Ogni torretta abbattuta vale una corona; se cade il bar vinci subito.
        • Ogni partita ti dà copie delle carte (8 se vinci, 3 se perdi) e, vincendo, un baule.
        • Le carte salgono di livello da sole (1–10) quando hai copie e conchiglie: +10% vita e danni a livello.
        • Vittoria +30 trofei, sconfitta −20: con i trofei sblocchi arene nuove.
        • Eroi in campo: tasto abilità. Bandiera bianca per arrenderti, faccina per le emote.
        • Con Aehtra accesa: coach, sfide, missioni, Gazzetta e mazzi costruiti da lei.
        """
        body.fontSize = 12
        body.fontColor = .white
        body.numberOfLines = 0
        body.preferredMaxLayoutWidth = 296
        body.verticalAlignmentMode = .top
        body.position = CGPoint(x: W / 2, y: 600)
        content.addChild(body)
        // la sezione del bilanciatore parte sotto le regole, così le scritte non si sovrappongono
        var y = 600 - body.frame.height - 26
        let bt = outlinedLabel("BILANCIATORE IA", size: 16, fill: UIColor(red: 0.5, green: 1, blue: 0.8, alpha: 1), thickness: 1.5)
        bt.position = CGPoint(x: W / 2, y: y)
        content.addChild(bt)
        y -= 16
        let logL = SKLabelNode(fontNamed: "AvenirNext-Medium")
        let recent = Balance.log.suffix(2)
        let tuned = Balance.summary(limit: 3)
        var txt = "L'IA ritocca vita o danni a piccoli passi, solo con dati sicuri."
        if !recent.isEmpty { txt += "\n\nUltime modifiche:\n" + recent.map { "• " + $0 }.joined(separator: "\n") }
        if !tuned.isEmpty { txt += "\n\nPiù ritoccate:\n" + tuned.map { "• " + $0 }.joined(separator: "\n") }
        logL.text = txt
        logL.fontSize = 10.5
        logL.fontColor = UIColor(white: 1, alpha: 0.9)
        logL.numberOfLines = 0
        logL.preferredMaxLayoutWidth = 296
        logL.verticalAlignmentMode = .top
        logL.position = CGPoint(x: W / 2, y: y)
        content.addChild(logL)
        // se lo spazio non basta, il rapporto scende sotto il pannello del bilanciatore
        // pulsanti affiancati sotto il testo, mai sotto il bordo del pannello
        let rowY = max(132, min(170, y - logL.frame.height - 24))
        let reset = chunkyButton("↺ AZZERA IA", name: "btnBalReset", color: UIColor(red: 0.55, green: 0.55, blue: 0.6, alpha: 1),
                                 size: CGSize(width: 120, height: 32), fontSize: 11)
        reset.position = CGPoint(x: W / 2 - 82, y: rowY)
        content.addChild(reset)
        let rep = chunkyButton("📊 RAPPORTO", name: "btnReport", color: UIColor(red: 0.35, green: 0.30, blue: 0.85, alpha: 1),
                               size: CGSize(width: 150, height: 32), fontSize: 12)
        rep.position = CGPoint(x: W / 2 + 68, y: rowY)
        content.addChild(rep)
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
            if handleAdventureOverlay(all) { return }
            if all.contains("btnUpgrade"), let id = infoCardId {
                if Levels.upgrade(id) {
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    info.removeFromParent()
                    infoOverlay = nil
                    show(.deck, animated: false)
                    coinLabel.text = "\(Missions.coins)"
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
                coinLabel.text = "\(Missions.coins)"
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
            if all.contains("btnBuildDeck") {
                info.removeFromParent()
                infoOverlay = nil
                if Aehtra.online { showLoading("✦ Aehtra sta costruendo il tuo mazzo\ncon le carte che hai…") }
                DeckAdvisor.buildWithAehtra { [weak self] deck, name, plan, by in
                    self?.hideLoading()
                    self?.showDeckProposal(deck, name: name, plan: plan, byAehtra: by)
                }
                return
            }
            if all.contains("btnUseProposal"), let d = proposedDeck {
                Profile.deck = d
                proposedDeck = nil
                info.removeFromParent()
                infoOverlay = nil
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                show(.deck, animated: false)
                toast("✦ Nuovo mazzo pronto nel Mazzo \(Profile.deckIndex + 1)")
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
        if handleAdventureNav(tapped) { return }
        switch tapped {
        case "navShop": pendingCard = nil; show(.shop)
        case "btnModeToggle":
            GameScene.doubleMode.toggle()
            show(.battle, animated: false)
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
        case "btnBalReset":
            Balance.reset()
            toast("Ritocchi dell'IA azzerati: restano solo le correzioni di base")
            show(.rules)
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
            GameScene.mode = .normal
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
