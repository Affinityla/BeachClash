import SpriteKit
import UIKit

final class GameScene: SKScene {
    enum Phase { case menu, playing, over }
    static var doubleMode = false
    static var aehtraDeck: [String]?
    static var aehtraPlan: String?
    static var mode: MatchMode = .normal
    var weather: Meteo.Kind = .sole
    var windX: CGFloat = 0
    var riverHalf: CGFloat = 15
    var elixirRate: CGFloat = 1
    var eventDone = false
    var scheduledEvent: String?
    var weatherNodes: [SKNode] = []
    var coconutVendor: SKNode?
    var overlayBody: SKLabelNode?

    var lifeguardTrial: LifeguardTrial?
    var bridgeTrial: BridgeTrial?
    var phase: Phase = .menu
    var entities: [Entity] = []
    var projectiles: [Projectile] = []
    var pendingActions: [(CGFloat, () -> Void)] = []
    var lightTint: SKSpriteNode?
    var slowMoT: CGFloat = 0
    var elixirTip: SKNode?
    var elixirGlow: SKShapeNode?
    var cardReady: [Bool] = []
    var elixir: [CGFloat] = [5, 5]
    var crowns: [Int] = [0, 0]
    var timeLeft: CGFloat = 180
    var overtime = false
    var pendingEnd = false
    var hands: [[CardDef]] = [[], []]
    var queues: [[CardDef]] = [[], []]
    var botTimer: CGFloat = 2
    var lastTime: TimeInterval = 0
    var countdown: CGFloat = 0
    var openingTextures: [(id: String, back: Bool)] = []
    var doubleAnnounced = false
    var matchPlays: [[String: Int]] = [[:], [:]]
    var matchDealt: [[String: CGFloat]] = [[:], [:]]
    var matchTaken: [[String: CGFloat]] = [[:], [:]]
    var statsPanel: SKNode?
    var confirmPanel: SKNode?
    var emotePanel: SKNode?
    var heroButton: SKNode?
    var endingStarted = false
    var deployedCount = 0
    var spellCount = 0
    var laneL = 0, laneR = 0, attackPlays = 0, defensePlays = 0
    var firstDeploy: Double = -1
    var surrendered = false
    var botProfile = BotBrain.localProfile()
    var lastLine: TimeInterval = 0
    var pressStart: CGPoint = .zero
    var vortices: [(pos: CGPoint, team: Int, time: CGFloat, dps: CGFloat, node: SKNode)] = []

    // Mazzo del giocatore (salvato sul telefono)
    var deckIds: [String] = Cards.defaultDeck
    var deckInfo = ""

    // Statistiche per il coach
    var leak: CGFloat = 0
    var played: [String: Int] = [:]
    var damageBy: [String: CGFloat] = [:]
    var lostLeft = false
    var lostRight = false

    let stage = SKNode()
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
    var shimmerNode: SKCropNode?
    var rangeRing: SKShapeNode?

    // MARK: - Setup

    override func didMove(to view: SKView) {
        deckIds = Profile.deck
        addChild(stage)
        stage.addChild(arena)
        stage.addChild(world)
        stage.addChild(fx)
        addChild(ui)
        if let trial = lifeguardTrial { trial.start(in: self); return }
        buildArena()
        if let trial = bridgeTrial { trial.start(in: self); return }
        buildAmbience()
        buildUI()
        buildElixirExtras()
        startGame()
    }

    func buildArena() {
        let sand = SKSpriteNode(texture: Art.arenaTexture(), size: CGSize(width: W, height: H - arenaBottom))
        sand.position = CGPoint(x: W / 2, y: arenaBottom + (H - arenaBottom) / 2)
        arena.addChild(sand)

        // acqua animata: due strisce che scorrono in senso opposto
        let waterCrop = SKCropNode()
        let waterMask = SKSpriteNode(color: .white, size: CGSize(width: W, height: 26))
        waterMask.position = CGPoint(x: W / 2, y: riverY)
        waterCrop.maskNode = waterMask
        waterCrop.zPosition = 1
        for (k, dir) in [(0, -1.0), (1, 1.0)] {
            let strip = SKSpriteNode(texture: Sprites.waterStrip(), size: CGSize(width: W * 2, height: 28))
            strip.anchorPoint = CGPoint(x: 0, y: 0.5)
            strip.position = CGPoint(x: dir < 0 ? 0 : -W, y: riverY)
            strip.alpha = k == 0 ? 1 : 0.45
            strip.blendMode = k == 0 ? .alpha : .add
            waterCrop.addChild(strip)
            let move = SKAction.moveBy(x: CGFloat(dir) * W, y: 0, duration: k == 0 ? 9 : 6)
            strip.run(SKAction.repeatForever(SKAction.sequence([move, SKAction.moveBy(x: -CGFloat(dir) * W, y: 0, duration: 0)])))
        }
        arena.addChild(waterCrop)

        // schiuma animata sulla battigia
        for (i, dy) in [-13.0, 13.0].enumerated() {
            let p = CGMutablePath()
            p.move(to: CGPoint(x: -20, y: 0))
            var x: CGFloat = -20
            while x < W + 20 {
                p.addQuadCurve(to: CGPoint(x: x + 20, y: 0), control: CGPoint(x: x + 10, y: i == 0 ? -3 : 3))
                x += 20
            }
            let foam = SKShapeNode(path: p)
            foam.strokeColor = UIColor(white: 1, alpha: 0.85)
            foam.lineWidth = 2.5
            foam.position = CGPoint(x: 0, y: riverY + CGFloat(dy))
            foam.zPosition = 2
            arena.addChild(foam)
            let shift: CGFloat = i == 0 ? 8 : -8
            foam.run(SKAction.repeatForever(SKAction.sequence([
                SKAction.moveBy(x: shift, y: 0, duration: 1.4),
                SKAction.moveBy(x: -shift, y: 0, duration: 1.4)])))
        }
        // passerelle sopra la schiuma
        for bx in bridgeXs {
            let cover = SKSpriteNode(texture: SKTexture(rect: CGRect(x: (bx - 30) / W, y: (riverY - 36 - arenaBottom) / (H - arenaBottom),
                                                                       width: 60 / W, height: 72 / (H - arenaBottom)),
                                                        in: sand.texture!),
                                     size: CGSize(width: 60, height: 72))
            cover.position = CGPoint(x: bx, y: riverY)
            cover.zPosition = 3
            arena.addChild(cover)
        }

        // luce del sole calda dall'alto a sinistra
        let sun = SKSpriteNode(texture: Sprites.make("sunlight", CGSize(width: 180, height: 320)) { g, sz in
            if let gr = Sprites.gradient([UIColor(red: 1, green: 0.95, blue: 0.75, alpha: 0.55), UIColor(red: 1, green: 0.9, blue: 0.7, alpha: 0)], [0, 1]) {
                g.drawRadialGradient(gr, startCenter: CGPoint(x: 0, y: 0), startRadius: 0, endCenter: CGPoint(x: 0, y: 0),
                                     endRadius: sz.height, options: [])
            }
        }, size: CGSize(width: W, height: H - arenaBottom))
        sun.position = CGPoint(x: W / 2, y: arenaBottom + (H - arenaBottom) / 2)
        sun.blendMode = .add
        sun.alpha = 0.35
        sun.zPosition = 40
        arena.addChild(sun)
        sun.run(SKAction.repeatForever(SKAction.sequence([SKAction.fadeAlpha(to: 0.25, duration: 4), SKAction.fadeAlpha(to: 0.38, duration: 4)])))

        // granelli di luce sospesi nell'aria
        for _ in 0..<14 {
            let mote = Art.circle(CGFloat.random(in: 1...2.2), fill: UIColor(white: 1, alpha: 0.5))
            mote.position = CGPoint(x: CGFloat.random(in: 0...W), y: CGFloat.random(in: arenaBottom...H))
            mote.zPosition = 41
            arena.addChild(mote)
            let dx = CGFloat.random(in: -30...30), dy = CGFloat.random(in: 20...50)
            let dur = Double.random(in: 4...8)
            mote.run(SKAction.repeatForever(SKAction.sequence([
                SKAction.group([SKAction.moveBy(x: dx, y: dy, duration: dur), SKAction.sequence([SKAction.fadeAlpha(to: 0.8, duration: dur / 2), SKAction.fadeAlpha(to: 0.1, duration: dur / 2)])]),
                SKAction.moveBy(x: -dx, y: -dy, duration: 0)])))
        }

        // riflessi sull'acqua
        run(SKAction.repeatForever(SKAction.sequence([SKAction.wait(forDuration: 0.25), SKAction.run { [weak self] in
            guard let self = self else { return }
            let glint = SKShapeNode(rectOf: CGSize(width: CGFloat.random(in: 6...14), height: 1.6), cornerRadius: 0.8)
            glint.fillColor = UIColor(white: 1, alpha: 0.9)
            glint.strokeColor = .clear
            glint.position = CGPoint(x: CGFloat.random(in: 0...W), y: riverY + CGFloat.random(in: -8...8))
            glint.zPosition = 2.5
            glint.alpha = 0
            self.arena.addChild(glint)
            glint.run(SKAction.sequence([SKAction.fadeIn(withDuration: 0.3), SKAction.moveBy(x: 6, y: 0, duration: 0.5), SKAction.fadeOut(withDuration: 0.3), SKAction.removeFromParent()]))
        }])), withKey: "glints")

        // ombre di gabbiani che passano sulla spiaggia
        run(SKAction.repeatForever(SKAction.sequence([SKAction.wait(forDuration: 7, withRange: 6), SKAction.run { [weak self] in
            guard let self = self else { return }
            let sh = SKNode()
            for k in 0..<2 {
                let wing = SKShapeNode(ellipseOf: CGSize(width: 26, height: 7))
                wing.fillColor = UIColor(white: 0, alpha: 0.14)
                wing.strokeColor = .clear
                wing.position = CGPoint(x: CGFloat(k) * 22 - 11, y: CGFloat(k) * 14)
                sh.addChild(wing)
            }
            let y = CGFloat.random(in: arenaBottom + 60...H - 60)
            sh.position = CGPoint(x: -40, y: y)
            sh.zPosition = 39
            self.arena.addChild(sh)
            sh.run(SKAction.sequence([SKAction.move(to: CGPoint(x: W + 40, y: y + CGFloat.random(in: -80...80)), duration: 4), SKAction.removeFromParent()]))
        }])))

        let panel = SKSpriteNode(texture: Sprites.deckPanel(), size: CGSize(width: W, height: arenaBottom))
        panel.position = CGPoint(x: W / 2, y: arenaBottom / 2)
        panel.zPosition = -2
        ui.addChild(panel)
        let rim = SKSpriteNode(color: UIColor(red: 0.97, green: 0.87, blue: 0.64, alpha: 1), size: CGSize(width: W, height: 3))
        rim.position = CGPoint(x: W / 2, y: arenaBottom - 1)
        rim.zPosition = -1
        ui.addChild(rim)
    }

    func buildUI() {
        ui.zPosition = 80

        let pill = SKShapeNode(rectOf: CGSize(width: W - 16, height: 26), cornerRadius: 13)
        pill.fillColor = UIColor(white: 0, alpha: 0.4)
        pill.strokeColor = .clear
        pill.position = CGPoint(x: W / 2, y: H - 16)
        ui.addChild(pill)

        for team in 0..<2 {
            for k in 0..<3 {
                let c = SKSpriteNode(texture: Sprites.crown(team: team))
                c.size = CGSize(width: 18, height: 14)
                c.position = CGPoint(x: (team == 0 ? 150 : 222) + CGFloat(k) * 18, y: H - 16)
                c.alpha = 0.25
                c.name = "crown-\(team)-\(k)"
                ui.addChild(c)
            }
        }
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
        barBg.fillColor = UIColor(white: 0, alpha: 0.45)
        barBg.strokeColor = UIColor(white: 1, alpha: 0.25)
        barBg.position = CGPoint(x: 70 + 138, y: 104)
        barBg.zPosition = 1
        ui.addChild(barBg)
        elixirFill.anchorPoint = CGPoint(x: 0, y: 0.5)
        elixirFill.position = CGPoint(x: 73, y: 104)
        elixirFill.zPosition = 2
        ui.addChild(elixirFill)
        let shine = SKSpriteNode(color: UIColor(white: 1, alpha: 0.25), size: CGSize(width: 270, height: 4))
        shine.anchorPoint = CGPoint(x: 0, y: 0.5)
        shine.position = CGPoint(x: 73, y: 108)
        shine.zPosition = 3
        ui.addChild(shine)
        for i in 1..<10 {
            let tick = SKSpriteNode(color: UIColor(white: 0, alpha: 0.3), size: CGSize(width: 1.5, height: 14))
            tick.position = CGPoint(x: 73 + CGFloat(i) * 27, y: 104)
            tick.zPosition = 4
            ui.addChild(tick)
        }
        let shimmerCrop = SKCropNode()
        let mask = SKSpriteNode(color: .white, size: CGSize(width: 270, height: 14))
        mask.anchorPoint = CGPoint(x: 0, y: 0.5)
        mask.position = CGPoint(x: 73, y: 104)
        shimmerCrop.maskNode = elixirFill.copy() as? SKNode
        shimmerCrop.zPosition = 3
        let streak = SKSpriteNode(color: UIColor(white: 1, alpha: 0.45), size: CGSize(width: 18, height: 14))
        streak.zRotation = 0.3
        streak.position = CGPoint(x: 60, y: 104)
        shimmerCrop.addChild(streak)
        ui.addChild(shimmerCrop)
        shimmerNode = shimmerCrop
        streak.run(SKAction.repeatForever(SKAction.sequence([SKAction.moveTo(x: 60, duration: 0), SKAction.moveTo(x: 350, duration: 1.4), SKAction.wait(forDuration: 1.2)])))
        _ = mask

        let pop = Art.popsicle(scale: 1.3)
        pop.position = CGPoint(x: 42, y: 106)
        pop.zPosition = 2
        ui.addChild(pop)
        elixirLabel.fontSize = 16
        elixirLabel.verticalAlignmentMode = .center
        elixirLabel.position = CGPoint(x: 42, y: 108)
        elixirLabel.zPosition = 5
        ui.addChild(elixirLabel)

        // tasto Arrenditi (bandiera bianca)
        let flagBtn = SKNode()
        flagBtn.name = "btnSurrender"
        flagBtn.position = CGPoint(x: 24, y: H - 50)
        let fb = SKShapeNode(circleOfRadius: 15)
        fb.fillColor = UIColor(white: 0, alpha: 0.45)
        fb.strokeColor = UIColor(white: 1, alpha: 0.6)
        fb.lineWidth = 1.5
        fb.name = "btnSurrender"
        flagBtn.addChild(fb)
        let pole = SKShapeNode(rectOf: CGSize(width: 2, height: 16))
        pole.fillColor = UIColor(white: 0.85, alpha: 1)
        pole.strokeColor = .clear
        pole.position = CGPoint(x: -4, y: 0)
        pole.name = "btnSurrender"
        flagBtn.addChild(pole)
        let cloth = SKShapeNode(rectOf: CGSize(width: 11, height: 8), cornerRadius: 1.5)
        cloth.fillColor = .white
        cloth.strokeColor = .clear
        cloth.position = CGPoint(x: 2.5, y: 3.5)
        cloth.name = "btnSurrender"
        flagBtn.addChild(cloth)
        ui.addChild(flagBtn)

        // tasto emote
        let emoBtn = SKNode()
        emoBtn.name = "btnEmote"
        emoBtn.position = CGPoint(x: W - 24, y: arenaBottom + 26)
        let eb = SKShapeNode(circleOfRadius: 17)
        eb.fillColor = UIColor(red: 0.05, green: 0.27, blue: 0.34, alpha: 0.9)
        eb.strokeColor = UIColor(red: 0.97, green: 0.87, blue: 0.64, alpha: 1)
        eb.lineWidth = 2
        eb.name = "btnEmote"
        emoBtn.addChild(eb)
        let el = SKLabelNode(text: "😄")
        el.fontSize = 18
        el.verticalAlignmentMode = .center
        el.name = "btnEmote"
        emoBtn.addChild(el)
        ui.addChild(emoBtn)

        nextSlot.position = CGPoint(x: 32, y: 44)
        nextSlot.zPosition = 2
        ui.addChild(nextSlot)
        let nextLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
        nextLabel.text = "Prossima"
        nextLabel.fontSize = 9
        nextLabel.fontColor = UIColor(white: 1, alpha: 0.7)
        nextLabel.position = CGPoint(x: 32, y: 78)
        nextLabel.zPosition = 2
        ui.addChild(nextLabel)

        for i in 0..<4 {
            let slot = SKNode()
            slot.position = CGPoint(x: 98 + CGFloat(i) * 72, y: 46)
            slot.zPosition = 2
            ui.addChild(slot)
            cardSlots.append(slot)
        }
    }

    var botLevel = 1
    /// Statistiche della carta al livello della squadra che la gioca
    func leveled(_ c: CardDef, team: Int) -> CardDef {
        return Levels.apply(c, level: team == 0 ? Levels.level(c.id) : botLevel)
    }

    func cardNode(_ c: CardDef, small: Bool) -> SKNode {
        let n = SKNode()
        let bg = SKSpriteNode(texture: Sprites.cardBackground(rarity: c.rarity))
        bg.size = CGSize(width: 68, height: 86)
        n.addChild(bg)
        let art = SKSpriteNode(texture: Sprites.unit(c))
        art.size = CGSize(width: 58, height: 58)
        art.position = CGPoint(x: 0, y: 10)
        n.addChild(art)
        let name = SKLabelNode(fontNamed: "AvenirNext-Bold")
        name.text = c.name
        name.fontSize = c.name.count > 9 ? 8.5 : 10
        name.verticalAlignmentMode = .center
        name.position = CGPoint(x: 0, y: -29.5)
        n.addChild(name)
        let pop = SKSpriteNode(texture: Sprites.popsicle())
        pop.size = CGSize(width: 18, height: 26)
        pop.position = CGPoint(x: -26, y: 32)
        n.addChild(pop)
        let cost = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        cost.text = "\(c.cost)"
        cost.fontSize = 12
        cost.verticalAlignmentMode = .center
        cost.position = CGPoint(x: -26, y: 34)
        n.addChild(cost)
        n.addChild(levelBadge(Levels.level(c.id), at: CGPoint(x: 22, y: 34)))
        if small { n.setScale(0.66) }
        return n
    }

    func addShimmer(to card: SKNode) {
        let crop = SKCropNode()
        let mask = SKSpriteNode(texture: Sprites.cardBackground(rarity: 3))
        mask.alpha = 1
        mask.size = CGSize(width: 68, height: 86)
        crop.maskNode = mask
        let streak = SKSpriteNode(color: UIColor(white: 1, alpha: 0.4), size: CGSize(width: 14, height: 120))
        streak.zRotation = 0.5
        streak.position = CGPoint(x: -60, y: 0)
        crop.addChild(streak)
        crop.zPosition = 3
        card.addChild(crop)
        streak.run(SKAction.repeatForever(SKAction.sequence([SKAction.moveTo(x: -60, duration: 0), SKAction.moveTo(x: 60, duration: 0.8),
                                                            SKAction.wait(forDuration: 1.6)])))
    }

    func refreshHand() {
        for (i, slot) in cardSlots.enumerated() {
            slot.removeAllChildren()
            guard i < hands[0].count else { continue }
            let cn = cardNode(hands[0][i], small: false)
            slot.addChild(cn)
            if hands[0][i].rarity >= 2 { addShimmer(to: cn) }
            slot.setScale(selected == i ? 1.1 : 1.0)
            slot.position.y = selected == i ? 52 : 46
            if selected == i {
                let glow = SKShapeNode(rectOf: CGSize(width: 74, height: 92), cornerRadius: 13)
                glow.strokeColor = UIColor(red: 1, green: 0.9, blue: 0.3, alpha: 1)
                glow.lineWidth = 3
                glow.glowWidth = 4
                glow.fillColor = .clear
                glow.zPosition = -1
                glow.run(SKAction.repeatForever(SKAction.sequence([SKAction.fadeAlpha(to: 0.4, duration: 0.4), SKAction.fadeAlpha(to: 1, duration: 0.4)])))
                slot.addChild(glow)
            }
        }
        nextSlot.removeAllChildren()
        if let n = queues[0].first { nextSlot.addChild(cardNode(n, small: true)) }
    }

    // MARK: - Overlay

    func button(_ text: String, name: String, color: UIColor, at p: CGPoint, width: CGFloat = 200) -> SKNode {
        let n = SKNode()
        n.position = p
        let shadowShape = SKShapeNode(rectOf: CGSize(width: width, height: 50), cornerRadius: 25)
        shadowShape.fillColor = color.darker(0.6)
        shadowShape.strokeColor = .clear
        shadowShape.position = CGPoint(x: 0, y: -4)
        shadowShape.name = name
        n.addChild(shadowShape)
        let btn = SKShapeNode(rectOf: CGSize(width: width, height: 50), cornerRadius: 25)
        btn.fillColor = color
        btn.strokeColor = .white
        btn.lineWidth = 2
        btn.name = name
        n.addChild(btn)
        let l = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        l.text = text
        l.fontSize = 19
        l.verticalAlignmentMode = .center
        l.name = name
        n.addChild(l)
        return n
    }

    func basePanel(height: CGFloat) -> SKNode {
        overlay?.removeFromParent()
        let o = SKNode()
        o.zPosition = 100
        let dim = SKSpriteNode(color: UIColor(white: 0, alpha: 0.55), size: CGSize(width: W, height: H))
        dim.position = CGPoint(x: W / 2, y: H / 2)
        o.addChild(dim)
        let panel = SKShapeNode(rectOf: CGSize(width: 330, height: height), cornerRadius: 24)
        panel.fillColor = UIColor(red: 0.05, green: 0.27, blue: 0.34, alpha: 0.97)
        panel.strokeColor = UIColor(red: 0.97, green: 0.87, blue: 0.64, alpha: 1)
        panel.lineWidth = 3
        panel.position = CGPoint(x: W / 2, y: H / 2)
        o.addChild(panel)
        addChild(o)
        overlay = o
        return o
    }

    func label(_ text: String, size: CGFloat, font: String = "AvenirNext-Heavy", color: UIColor = .white, at p: CGPoint) -> SKLabelNode {
        let l = SKLabelNode(fontNamed: font)
        l.text = text
        l.fontSize = size
        l.fontColor = color
        l.position = p
        return l
    }

    func showOverlay(title: String, subtitle: String, body: String, buttons: [(String, String, UIColor)]) {
        let o = basePanel(height: 520)
        let umb = Art.umbrellaIcon(radius: 30, color: teamColors[1])
        umb.name = "ovUmb"
        umb.position = CGPoint(x: W / 2, y: H / 2 + 210)
        umb.run(SKAction.repeatForever(SKAction.rotate(byAngle: .pi * 2, duration: 12)))
        o.addChild(umb)
        let big = outlinedLabel(title, size: 38, fill: title == "SCONFITTA" ? UIColor(red: 0.75, green: 0.8, blue: 0.9, alpha: 1) : UIColor(red: 1, green: 0.85, blue: 0.25, alpha: 1), thickness: 3)
        big.position = CGPoint(x: W / 2, y: H / 2 + 158)
        big.setScale(0.3)
        big.run(SKAction.sequence([SKAction.scale(to: 1.15, duration: 0.2), SKAction.scale(to: 1.0, duration: 0.12)]))
        o.addChild(big)
        o.addChild(label(subtitle, size: 15, font: "AvenirNext-DemiBold", at: CGPoint(x: W / 2, y: H / 2 + 120)))

        let b = SKLabelNode(fontNamed: "AvenirNext-Medium")
        b.text = body
        b.fontSize = 13
        b.fontColor = UIColor(white: 1, alpha: 0.9)
        b.numberOfLines = 0
        b.preferredMaxLayoutWidth = 285
        b.verticalAlignmentMode = .top
        b.horizontalAlignmentMode = .center
        b.position = CGPoint(x: W / 2, y: H / 2 + 100)
        o.addChild(b)
        overlayBody = b

        for (i, btn) in buttons.enumerated() {
            let bn = chunkyButton(btn.0, name: btn.1, color: btn.2, size: CGSize(width: 210, height: 52))
            bn.position = CGPoint(x: W / 2, y: H / 2 - 150 - CGFloat(i) * 66)
            o.addChild(bn)
        }
    }

    // MARK: - Partita

    func startGame() {
        overlay?.removeFromParent()
        overlay = nil
        world.removeAllChildren()
        fx.removeAllChildren()
        entities = []
        slowMoT = 0
        stage.speed = 1
        lightTint?.alpha = 0.07
        cardReady = []
        projectiles.forEach { $0.shadow?.removeFromParent() }
        projectiles = []
        pendingActions = []
        vortices = []
        matchPlays = [[:], [:]]
        matchDealt = [[:], [:]]
        matchTaken = [[:], [:]]
        endingStarted = false
        deployedCount = 0
        spellCount = 0
        laneL = 0; laneR = 0; attackPlays = 0; defensePlays = 0
        firstDeploy = -1
        surrendered = false
        botProfile = BotBrain.current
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

        let myDeck = Profile.deck.compactMap { Cards.byId($0) }.shuffled()
        // l'avversario ha il livello dell'arena: migliorare le carte ti dà un vantaggio vero, poi salendo di arena gli avversari crescono
        botLevel = max(1, min(Levels.maxLevel, Profile.arenaIndex + 1))
        hands[0] = Array(myDeck.prefix(4))
        queues[0] = Array(myDeck.dropFirst(4))
        var botDeck = botDeckPick()
        for (k, cid) in botProfile.counters.prefix(2).enumerated() where !botDeck.contains(where: { $0.id == cid }) {
            if let c = Cards.byId(cid), botDeck.count > 3 + k { botDeck[3 + k] = c }
        }
        botDeck = botDeck.shuffled()
        if let ad = GameScene.aehtraDeck {
            let cards = ad.compactMap { Cards.byId($0) }
            if cards.count == 8 { botDeck = cards.shuffled() }
        }
        hands[1] = Array(botDeck.prefix(4))
        queues[1] = Array(botDeck.dropFirst(4))
        // Carica i fogli della prima mano durante il conto alla rovescia.
        openingTextures.removeAll(keepingCapacity: true)
        for (team, hand) in hands.enumerated() {
            for card in hand where !card.isSpell {
                openingTextures.append((id: card.id, back: team == 0 && !card.isBuilding))
            }
        }
        coconutVendor = nil
        setupSpice()

        makeTower(team: 0, x: 80, y: 220, king: false)
        makeTower(team: 0, x: 280, y: 220, king: false)
        makeTower(team: 0, x: 180, y: 160, king: true)
        makeTower(team: 1, x: 80, y: 640, king: false)
        makeTower(team: 1, x: 280, y: 640, king: false)
        makeTower(team: 1, x: 180, y: 690, king: true)

        refreshHand()
        phase = .playing
        countdown = 1.8
        doubleAnnounced = false
        banner("PRONTI?", color: UIColor(red: 1, green: 0.85, blue: 0.25, alpha: 1), hold: 0.9)
        if GameScene.aehtraDeck == nil && !botProfile.note.isEmpty {
            let note = (botProfile.byAehtra ? "✦ " : "") + botProfile.note
            run(SKAction.sequence([SKAction.wait(forDuration: 2.0), SKAction.run { [weak self] in self?.flash(String(note.prefix(120))) }]))
        }
        if GameScene.aehtraDeck != nil, let plan = GameScene.aehtraPlan, !plan.isEmpty {
            run(SKAction.sequence([SKAction.wait(forDuration: 2.0), SKAction.run { [weak self] in self?.flash("Aehtra: " + String(plan.prefix(120))) }]))
        }
        run(SKAction.sequence([SKAction.wait(forDuration: 1.2), SKAction.run { [weak self] in
            self?.banner("VIA!", color: UIColor(red: 1, green: 0.42, blue: 0.32, alpha: 1), hold: 0.5)
        }]))
    }

    func banner(_ text: String, color: UIColor, hold: Double) {
        let b = outlinedLabel(text, size: 52, fill: color, thickness: 3.5)
        b.position = CGPoint(x: W / 2, y: riverY)
        b.zPosition = 96
        b.setScale(0.2)
        b.alpha = 0
        addChild(b)
        b.run(SKAction.sequence([
            SKAction.group([SKAction.fadeIn(withDuration: 0.12), SKAction.scale(to: 1.15, duration: 0.18)]),
            SKAction.scale(to: 1.0, duration: 0.1),
            SKAction.wait(forDuration: hold),
            SKAction.group([SKAction.fadeOut(withDuration: 0.25), SKAction.scale(to: 1.4, duration: 0.25)]),
            SKAction.removeFromParent()]))
    }

    func botDeckPick() -> [CardDef] {
        // un mazzo sensato: almeno un tank, una difesa aerea e un incantesimo
        var ids = [["nonna", "re", "pedalo", "squalo", "polpo"].randomElement()!,
                   ["scimmia", "gabbiani", "pescatore"].randomElement()!,
                   ["onda", "pallone", "temporale", "tromba"].randomElement()!]
        for c in Cards.all.shuffled() where ids.count < 8 && !ids.contains(c.id) {
            ids.append(c.id)
        }
        return ids.compactMap { Cards.byId($0) }
    }

    func makeTower(team: Int, x: CGFloat, y: CGFloat, king: Bool) {
        let e = Entity(team: team, pos: CGPoint(x: x, y: y), hp: king ? 2200 : 1400, radius: king ? 23 : 19,
                       isTower: true, isKing: king, def: nil, dmg: king ? 60 : 50, rate: king ? 1.0 : 0.8, range: king ? 120 : 115)
        let col = team == 0 ? Missions.skinColor : teamColors[team]
        let art = king ? Art.kiosk(color: col, team: team) : Art.umbrella(radius: 19, color: col, team: team)
        e.node.addChild(art)
        e.art = art
        attachBar(e, alwaysVisible: true)
        let barY: CGFloat = king ? 64 : 74
        e.barBg.position = CGPoint(x: 0, y: barY)
        e.hpFill.position = CGPoint(x: -e.barWidth / 2, y: barY)
        let hl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        hl.name = "hpLabel"
        hl.fontSize = 9
        hl.fontColor = .white
        hl.verticalAlignmentMode = .center
        hl.position = CGPoint(x: 0, y: barY + 9)
        hl.zPosition = 2
        hl.text = "\(Int(e.hp))"
        let hs = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        hs.fontSize = 9
        hs.fontColor = UIColor(white: 0, alpha: 0.7)
        hs.verticalAlignmentMode = .center
        hs.position = CGPoint(x: 0.8, y: -0.8)
        hs.zPosition = -1
        e.node.addChild(hl)
        hl.addChild(hs)
        add(e)
    }

    func attachBar(_ e: Entity, alwaysVisible: Bool) {
        let y = e.gait == nil ? e.radius + 8 : e.radius * 2.6 + 4
        let barY = e.figureHeight > 0 ? e.figureHeight + e.radius * (e.flying ? 0.5 : -0.70) + 4 : y
        e.restBarY = barY
        e.barBg.zPosition = 53
        e.hpFill.zPosition = 54
        e.barBg.color = UIColor(white: 0.08, alpha: 0.94)
        e.barBg.position = CGPoint(x: 0, y: barY)
        e.hpFill.anchorPoint = CGPoint(x: 0, y: 0.5)
        e.hpFill.position = CGPoint(x: -e.barWidth / 2, y: barY)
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

    func spawn(_ c: CardDef, team: Int, at p: CGPoint, deployDelay: CGFloat = 0.7) {
        for i in 0..<c.count {
            var pos = p
            if c.count > 1 {
                let a = CGFloat(i) / CGFloat(c.count) * .pi * 2
                pos = CGPoint(x: p.x + cos(a) * 11, y: p.y + sin(a) * 11)
            }
            let e = Entity(team: team, pos: pos, hp: c.hp, radius: c.radius, isTower: false, isKing: false,
                           def: c, dmg: c.dmg, rate: c.rate, range: c.range)
            e.stun = deployDelay
            let art = Art.unit(c, team: team)
            if (c.behavior == "medusa" || c.behavior == "riccio") && team == 1 { art.alpha = 0.12 }   // la medusa nemica è quasi invisibile
            e.node.addChild(art)
            e.art = art
            e.posePosition = pos
            e.frontClip = LidoClip.load(c.id)
            var animationId = c.id
            if e.frontClip == nil {
                e.walkFrames = Sprites.walkFrames(c.id)
                e.dirFrames = Sprites.dirFrames(c.id)
                if e.walkFrames.isEmpty && e.dirFrames.isEmpty && !c.base.isEmpty &&
                    Sprites.external("unit_" + c.id) == nil {
                    animationId = c.base
                    e.frontClip = LidoClip.load(animationId)
                    if e.frontClip == nil {
                        e.walkFrames = Sprites.walkFrames(animationId)
                        e.dirFrames = Sprites.dirFrames(animationId)
                    }
                }
            }
            if e.frontClip != nil {
                e.gait = LidoGait(c)
                if let figure = BattleFigure.all[animationId], let sprite = Art.sprite(of: art) {
                    let scale = c.radius / max(1, Cards.byId(animationId)?.radius ?? c.radius)
                    let size = figure.canvas * scale
                    sprite.size = CGSize(width: size, height: size)
                    sprite.anchorPoint = CGPoint(x: 0.5, y: 0.1)
                    sprite.position.y = e.radius * (e.flying ? 0.5 : -0.70)
                    e.figureHeight = figure.height * scale
                    e.strideScale = min(1.45, max(0.75, abs(figure.measure) / 48))
                }
                if !c.isBuilding { e.sideClip = LidoClip.load(animationId, view: "side") }
                if !c.isBuilding { e.backClip = LidoClip.load(animationId, back: true) }
                e.dir = team == 0 && e.backClip != nil ? "back" : "front"
            }
            if !e.dirFrames.isEmpty, let sp = Art.sprite(of: art) {
                // le tue truppe salgono (di schiena), quelle nemiche scendono (di fronte)
                e.dir = team == 0 ? "back" : "front"
                sp.texture = e.dirFrames[e.dir]?.first
            }
            e.baseTexture = Art.sprite(of: art)?.texture
            if e.dir == "back", let back = e.backClip?.walk.first { Art.sprite(of: art)?.texture = back }
            e.facing = team == 0 ? 1 : -1
            e.turnBlend = e.facing
            attachBar(e, alwaysVisible: c.isBuilding && c.id != "medusa" && c.id != "riccio")
            // arrivo dall'alto con rimbalzo
            art.position = CGPoint(x: 0, y: 46)
            art.alpha = 0
            let land = SKAction.sequence([
                SKAction.wait(forDuration: Double(i) * 0.05),
                SKAction.group([SKAction.fadeIn(withDuration: 0.12), SKAction.moveTo(y: 0, duration: 0.22)]),
                SKAction.run { [weak self] in
                    guard let self = self, !c.flying else { return }
                    self.dustRing(at: pos, radius: c.radius)
                }])
            land.timingMode = .easeIn
            art.run(land)
            if let sh = art.childNode(withName: "shadow") { e.shadowBaseY = sh.position.y }
            if let sp = Art.sprite(of: art) {
                sp.xScale = e.facing
                sp.run(SKAction.sequence([
                    SKAction.wait(forDuration: 0.22 + Double(i) * 0.05),
                    SKAction.scaleY(to: 0.75, duration: 0.06),
                    SKAction.scaleY(to: 1.1, duration: 0.08),
                    SKAction.scaleY(to: 1.0, duration: 0.08),
                    SKAction.run { if e.gait == nil { sp.run(SKAction.repeatForever(SKAction.sequence([
                        SKAction.scaleY(to: 1.05, duration: 0.55), SKAction.scaleY(to: 1.0, duration: 0.55)])), withKey: "breath") } }]), withKey: "spawn")
            }
            if !c.isBuilding || c.behavior == "cabina" || c.behavior == "faro" || c.behavior == "dj" {
                let ring = SKShapeNode(circleOfRadius: c.radius + 6)
                ring.strokeColor = teamColors[team]
                ring.lineWidth = 2.5
                ring.fillColor = teamColors[team].withAlphaComponent(0.15)
                ring.position = CGPoint(x: 0, y: -c.radius * 0.4)
                ring.yScale = 0.5
                ring.zPosition = -2
                e.node.addChild(ring)
                ring.run(SKAction.sequence([SKAction.group([SKAction.scaleX(to: 0.3, duration: TimeInterval(deployDelay)),
                                                            SKAction.scaleY(to: 0.15, duration: TimeInterval(deployDelay)),
                                                            SKAction.fadeOut(withDuration: TimeInterval(deployDelay))]), SKAction.removeFromParent()]))
            }
            add(e)
        }
    }

    func speak(_ id: String, at node: SKNode, team: Int, radius: CGFloat) {
        let now = Date().timeIntervalSince1970
        guard now - lastLine > 1.4, Int.random(in: 0..<100) < 40, let text = Lines.line(for: id) else { return }
        lastLine = now
        let bubble = SKNode()
        bubble.position = CGPoint(x: 0, y: radius + 30)
        bubble.zPosition = 30
        let l = SKLabelNode(fontNamed: "AvenirNext-Bold")
        l.text = text
        l.fontSize = 10
        l.fontColor = UIColor(red: 0.1, green: 0.08, blue: 0.1, alpha: 1)
        l.verticalAlignmentMode = .center
        let w = max(40, l.frame.width + 14)
        let bg = SKShapeNode(rectOf: CGSize(width: w, height: 20), cornerRadius: 10)
        bg.fillColor = .white
        bg.strokeColor = teamColors[team]
        bg.lineWidth = 2
        let tail = SKShapeNode(rectOf: CGSize(width: 7, height: 7))
        tail.fillColor = .white
        tail.strokeColor = .clear
        tail.zRotation = .pi / 4
        tail.position = CGPoint(x: -6, y: -10)
        bubble.addChild(tail)
        bubble.addChild(bg)
        bubble.addChild(l)
        bubble.setScale(0.2)
        node.addChild(bubble)
        bubble.run(SKAction.sequence([SKAction.wait(forDuration: 0.35), SKAction.scale(to: 1.1, duration: 0.12), SKAction.scale(to: 1, duration: 0.06),
                                      SKAction.wait(forDuration: 1.5), SKAction.fadeOut(withDuration: 0.25), SKAction.removeFromParent()]))
    }

    func play(team: Int, index: Int, at p: CGPoint) {
        guard index < hands[team].count, !queues[team].isEmpty else { return }
        let card = hands[team][index]
        guard elixir[team] >= CGFloat(card.cost) else { return }
        elixir[team] -= CGFloat(card.cost)
        hands[team][index] = queues[team].removeFirst()
        queues[team].append(card)
        matchPlays[team][card.id, default: 0] += 1
        if team == 0 {
            played[card.id, default: 0] += 1
            if card.isSpell { spellCount += 1 } else {
                deployedCount += card.count
                if p.x < W / 2 { laneL += 1 } else { laneR += 1 }
                if p.y > riverY - 110 { attackPlays += 1 } else if p.y < 260 { defensePlays += 1 }
            }
            if firstDeploy < 0 { firstDeploy = Double(180 - timeLeft) }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
        if team == 0 { Sfx.play("pop", on: self) }
        let live = leveled(Balance.adjusted(card), team: team)
        if live.isSpell {
            castSpell(live, team: team, at: p)
        } else {
            spawn(live, team: team, at: p)
            if let e = entities.last(where: { $0.team == team && $0.id == live.id }) {
                speak(live.id, at: e.node, team: team, radius: live.radius)
            }
        }
        if team == 0 {
            refreshHand()
            if index < cardSlots.count, let card = cardSlots[index].children.first {
                let from = CGPoint(x: nextSlot.position.x - cardSlots[index].position.x, y: nextSlot.position.y - cardSlots[index].position.y)
                card.position = from
                card.setScale(0.6)
                card.run(SKAction.group([SKAction.move(to: .zero, duration: 0.22), SKAction.scale(to: 1, duration: 0.22)]))
            }
        }
    }

    // MARK: - Incantesimi

    func castSpell(_ c: CardDef, team: Int, at p: CGPoint) {
        Sfx.play("splash", on: self)
        if ["anguria", "secchiata", "fuochi"].contains(c.behavior) { castMarker(at: p, radius: spellRadius(c.behavior), team: team) }
        if ["fuochi", "maremoto", "temporale"].contains(c.behavior) { shake(4) }
        switch c.behavior {
        case "pallone": castBall(c, team: team, at: p)
        case "temporale": castStorm(c, team: team, at: p)
        case "crema": castHeal(c, team: team, at: p)
        case "secchiata":
            // il secchio compare sopra il punto, si rovescia e l'acqua cade giù
            bucketFX(at: p)
            later(0.32) { [weak self] in
                self?.castFreeze(c, team: team, at: p, radius: 45, stun: 0.7, color: UIColor(red: 0.4, green: 0.7, blue: 1, alpha: 0.5))
                self?.puddle(at: CGPoint(x: p.x, y: p.y + 6), size: 2.2)
            }
        case "granita": castFreeze(c, team: team, at: p, radius: 62, stun: 2.5, color: UIColor(red: 0.75, green: 0.92, blue: 1, alpha: 0.55))
        case "fuochi": castRocket(c, team: team, at: p)
        case "retata":
            if let crab = Cards.live(c.spawnId.isEmpty ? "granchi" : c.spawnId) { spawn(crab, team: team, at: p, deployDelay: 0.5) }
        case "tromba": castVortex(c, team: team, at: p)
        case "anguria":
            // l'anguria parte dalla torre del Re e cade ad arco sul punto scelto
            let flight = lobFromKing(kind: "melon", size: 30, team: team, to: p)
            later(flight) { [weak self] in
                guard let self = self else { return }
                self.impactFX(kind: "melon", at: p)
                self.impactFX(kind: "melon", at: CGPoint(x: p.x + 8, y: p.y - 4))
                self.dustRing(at: p, radius: 26)
                self.castWave(c, team: team, at: p, width: 60, height: 44, push: 28, crest: false)
                self.shake(2)
            }
        case "maremoto": castWave(c, team: team, at: p, width: W, height: 80, push: 60)
        case "cocktail": castBuff(c, team: team, at: p)
        default: castWave(c, team: team, at: p)
        }
    }

    func castBuff(_ c: CardDef, team: Int, at p: CGPoint) {
        let glow = Art.circle(70, fill: UIColor(red: 1, green: 0.5, blue: 0.4, alpha: 0.25), stroke: UIColor(red: 1, green: 0.7, blue: 0.5, alpha: 1), width: 2)
        glow.position = p
        glow.zPosition = 6
        glow.setScale(0.3)
        world.addChild(glow)
        glow.run(SKAction.sequence([SKAction.scale(to: 1, duration: 0.2), SKAction.wait(forDuration: 0.4), SKAction.fadeOut(withDuration: 0.4), SKAction.removeFromParent()]))
        for e in entities where e.team == team && !e.dead && !e.isStructure && dist(e.pos, p) < 70 + e.radius {
            e.buff = 6
            floatText("SPRINT!", at: CGPoint(x: e.pos.x, y: e.pos.y + e.radius + 8), color: UIColor(red: 1, green: 0.7, blue: 0.4, alpha: 1))
        }
    }

    func castWave(_ c: CardDef, team: Int, at p: CGPoint, width: CGFloat = 140, height: CGFloat = 100, push: CGFloat = 40, crest: Bool = true) {
        if crest { waveCrestFX(at: p, width: width, height: height, up: team == 0) }
        let wave = SKShapeNode(ellipseOf: CGSize(width: width, height: height))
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
            if abs(e.pos.x - p.x) < width / 2 && abs(e.pos.y - p.y) < height / 2 {
                applyDamage(e, e.isTower ? c.dmg * 0.4 : c.dmg, source: c.id)
                if !e.isStructure {
                    // spinta morbida: il nemico scivola indietro invece di teletrasportarsi
                    let dy: CGFloat = e.team == 0 ? -push : push
                    e.pushV = CGPoint(x: 0, y: dy / 0.28)
                    e.pushT = 0.28
                    e.stun = max(e.stun, 0.35)
                }
            }
        }
    }

    func castBall(_ c: CardDef, team: Int, at p: CGPoint) {
        let targets = entities.filter { $0.team != team && !$0.dead && dist($0.pos, p) < 120 }
            .sorted { dist($0.pos, p) < dist($1.pos, p) }
            .prefix(3)
        // il pallone rimbalza da un nemico all'altro: contenitore a terra (con l'ombra) e palla che salta
        let holder = SKNode()
        holder.position = CGPoint(x: p.x, y: p.y - 40)
        holder.zPosition = 72
        let sh = SKShapeNode(ellipseOf: CGSize(width: 16, height: 6))
        sh.fillColor = UIColor(white: 0, alpha: 0.3)
        sh.strokeColor = .clear
        holder.addChild(sh)
        let ball = Art.unit(c, team: team)
        holder.addChild(ball)
        fx.addChild(holder)
        ball.run(SKAction.repeatForever(SKAction.rotate(byAngle: 8, duration: 0.6)))
        func hop(_ h: CGFloat, _ t: Double) -> SKAction {
            let up = SKAction.moveBy(x: 0, y: h, duration: t / 2); up.timingMode = .easeOut
            let dn = SKAction.moveBy(x: 0, y: -h, duration: t / 2); dn.timingMode = .easeIn
            return SKAction.sequence([up, dn])
        }
        var actions: [SKAction] = [SKAction.group([SKAction.move(to: p, duration: 0.2), SKAction.run { ball.run(hop(26, 0.2)) }])]
        for t in targets {
            let land = SKAction.run { [weak self] in
                guard let self = self else { return }
                self.applyDamage(t, t.isTower ? c.dmg * 0.4 : c.dmg, source: c.id)
                self.squash(t, amount: 0.25)
                self.starBurst(at: CGPoint(x: t.pos.x, y: t.pos.y + 6), color: .white, n: 5, size: 1)
                Sfx.play("pop", on: self, minGap: 0.05)
                self.puff(at: t.pos, count: 3)
            }
            actions.append(SKAction.group([SKAction.move(to: t.pos, duration: 0.24), SKAction.run { ball.run(hop(22, 0.24)) }]))
            actions.append(land)
        }
        actions.append(SKAction.group([SKAction.fadeOut(withDuration: 0.25), SKAction.scale(to: 0.3, duration: 0.25)]))
        actions.append(SKAction.removeFromParent())
        holder.run(SKAction.sequence(actions))
    }

    func castFreeze(_ c: CardDef, team: Int, at p: CGPoint, radius: CGFloat, stun: CGFloat, color: UIColor) {
        let ice = Art.circle(radius, fill: color, stroke: .white, width: 2)
        ice.position = p
        ice.zPosition = 66
        ice.setScale(0.2)
        fx.addChild(ice)
        ice.run(SKAction.sequence([SKAction.scale(to: 1, duration: 0.15), SKAction.wait(forDuration: Double(stun) * 0.6),
                                   SKAction.fadeOut(withDuration: Double(stun) * 0.4), SKAction.removeFromParent()]))
        for _ in 0..<10 {
            let shard = SKShapeNode(rectOf: CGSize(width: 3, height: 9), cornerRadius: 1)
            shard.fillColor = UIColor(white: 1, alpha: 0.9)
            shard.strokeColor = .clear
            shard.position = p
            shard.zRotation = CGFloat.random(in: 0...6)
            shard.zPosition = 70
            fx.addChild(shard)
            let a = CGFloat.random(in: 0...6.28), d = CGFloat.random(in: 10...radius)
            shard.run(SKAction.sequence([SKAction.group([SKAction.moveBy(x: cos(a) * d, y: sin(a) * d, duration: 0.35), SKAction.fadeOut(withDuration: 0.5)]), SKAction.removeFromParent()]))
        }
        for e in entities where e.team != team && !e.dead && dist(e.pos, p) < radius + e.radius {
            applyDamage(e, e.isTower ? c.dmg * 0.4 : c.dmg, source: c.id)
            e.stun = max(e.stun, stun)
            if let sp = Art.sprite(of: e.art) {
                sp.run(SKAction.sequence([SKAction.colorize(with: UIColor(red: 0.5, green: 0.8, blue: 1, alpha: 1), colorBlendFactor: 0.6, duration: 0.05),
                                          SKAction.wait(forDuration: Double(stun)), SKAction.colorize(withColorBlendFactor: 0, duration: 0.2)]))
            }
        }
    }

    func castRocket(_ c: CardDef, team: Int, at p: CGPoint) {
        let start = CGPoint(x: W / 2, y: team == 0 ? 160 : 690)
        let rocket = Art.unit(c, team: team, withBase: false)
        rocket.position = start
        rocket.zPosition = 90
        rocket.zRotation = atan2(p.y - start.y, p.x - start.x) - .pi / 2
        fx.addChild(rocket)
        let fly = SKAction.move(to: p, duration: 0.7)
        fly.timingMode = .easeIn
        rocket.run(SKAction.sequence([fly, SKAction.run { [weak self] in
            guard let self = self else { return }
            for e in self.entities where e.team != team && !e.dead && dist(e.pos, p) < 38 + e.radius {
                self.applyDamage(e, e.isTower ? c.dmg * 0.4 : c.dmg, source: c.id)
            }
            self.fireworkBurst(at: p)
            self.shake(5)
        }, SKAction.removeFromParent()]))
        let trail = SKAction.repeatForever(SKAction.sequence([SKAction.run { [weak self, weak rocket] in
            guard let self = self, let r = rocket else { return }
            self.spark(at: r.position, color: UIColor(red: 1, green: 0.8, blue: 0.3, alpha: 1))
        }, SKAction.wait(forDuration: 0.03)]))
        rocket.run(trail)
    }

    func fireworkBurst(at p: CGPoint) {
        let cols = [UIColor(red: 1, green: 0.3, blue: 0.3, alpha: 1), UIColor(red: 1, green: 0.85, blue: 0.2, alpha: 1),
                    UIColor(red: 0.3, green: 0.7, blue: 1, alpha: 1), UIColor(red: 0.6, green: 1, blue: 0.4, alpha: 1)]
        for k in 0..<28 {
            let dot = Art.circle(2.5, fill: cols[k % cols.count])
            dot.position = p
            dot.zPosition = 92
            dot.glowWidth = 0
            fx.addChild(dot)
            let a = CGFloat(k) / 28 * .pi * 2
            let d = CGFloat.random(in: 30...55)
            let out = SKAction.moveBy(x: cos(a) * d, y: sin(a) * d, duration: 0.45)
            out.timingMode = .easeOut
            dot.run(SKAction.sequence([out, SKAction.group([SKAction.moveBy(x: 0, y: -10, duration: 0.4), SKAction.fadeOut(withDuration: 0.4)]), SKAction.removeFromParent()]))
        }
        let flashC = Art.circle(40, fill: UIColor(white: 1, alpha: 0.7))
        flashC.position = p
        flashC.zPosition = 91
        fx.addChild(flashC)
        flashC.run(SKAction.sequence([SKAction.group([SKAction.scale(to: 1.4, duration: 0.2), SKAction.fadeOut(withDuration: 0.2)]), SKAction.removeFromParent()]))
    }

    func castHeal(_ c: CardDef, team: Int, at p: CGPoint) {
        let glow = Art.circle(75, fill: UIColor(red: 1, green: 0.9, blue: 0.4, alpha: 0.35), stroke: UIColor(red: 1, green: 0.95, blue: 0.6, alpha: 1), width: 2)
        glow.position = p
        glow.zPosition = 6
        glow.setScale(0.3)
        world.addChild(glow)
        glow.run(SKAction.sequence([SKAction.scale(to: 1, duration: 0.25), SKAction.wait(forDuration: 0.3), SKAction.fadeOut(withDuration: 0.4), SKAction.removeFromParent()]))
        for _ in 0..<14 {
            let sp = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            sp.text = "+"
            sp.fontSize = CGFloat.random(in: 12...20)
            sp.fontColor = UIColor(red: 0.5, green: 1, blue: 0.5, alpha: 1)
            sp.position = CGPoint(x: p.x + CGFloat.random(in: -60...60), y: p.y + CGFloat.random(in: -50...50))
            sp.zPosition = 80
            fx.addChild(sp)
            sp.run(SKAction.sequence([SKAction.group([SKAction.moveBy(x: 0, y: 30, duration: 0.8), SKAction.fadeOut(withDuration: 0.8)]), SKAction.removeFromParent()]))
        }
        for e in entities where e.team == team && !e.dead && dist(e.pos, p) < 75 + e.radius {
            let amount = e.isTower ? c.dmg * 0.6 : c.dmg
            let healed = min(e.maxHp - e.hp, amount)
            if healed > 0 {
                e.hp += healed
                floatText("+\(Int(healed))", at: CGPoint(x: e.pos.x, y: e.pos.y + e.radius + 6), color: UIColor(red: 0.5, green: 1, blue: 0.5, alpha: 1))
            }
        }
    }

    func castVortex(_ c: CardDef, team: Int, at p: CGPoint) {
        let n = SKNode()
        n.position = p
        n.zPosition = 65
        for k in 0..<4 {
            let ring = SKShapeNode(ellipseOf: CGSize(width: 150 - CGFloat(k) * 32, height: 90 - CGFloat(k) * 18))
            ring.strokeColor = UIColor(red: 0.85, green: 0.9, blue: 1, alpha: 0.7 - CGFloat(k) * 0.1)
            ring.lineWidth = 3
            ring.fillColor = k == 0 ? UIColor(red: 0.6, green: 0.7, blue: 0.85, alpha: 0.15) : .clear
            ring.run(SKAction.repeatForever(SKAction.rotate(byAngle: (k % 2 == 0 ? 1 : -1) * .pi * 2, duration: 0.9 + Double(k) * 0.2)))
            n.addChild(ring)
        }
        n.setScale(0.2)
        n.run(SKAction.scale(to: 1, duration: 0.2))
        fx.addChild(n)
        vortices.append((pos: p, team: team, time: 3, dps: c.dmg, node: n))
    }

    func updateVortices(dt: CGFloat) {
        var keep: [(pos: CGPoint, team: Int, time: CGFloat, dps: CGFloat, node: SKNode)] = []
        for var v in vortices {
            v.time -= dt
            for e in entities where e.team != v.team && !e.dead && dist(e.pos, v.pos) < 85 + e.radius {
                if !e.isStructure {
                    let dx = v.pos.x - e.pos.x, dy = v.pos.y - e.pos.y
                    let d = max(hypot(dx, dy), 0.01)
                    let step = min(d, 70 * dt)
                    var np = CGPoint(x: e.pos.x + direction.x * step, y: e.pos.y + direction.y * step)
        if lifeguardTrial == nil {
            np.x = min(W - 8, max(8, np.x))
            np.y = min(H - 10, max(arenaBottom + 10, np.y))
        }
                    if e.ignoresWater || !illegalRiver(np) { e.pos = np }
                }
                e.hp -= v.dps * dt * (e.isTower ? 0.35 : 1)
                if e.isKing { e.active = true }
                if e.team == 0 && e.isTower { damageBy["tromba", default: 0] += v.dps * dt * 0.35 }
            }
            if v.time > 0 {
                keep.append(v)
            } else {
                v.node.run(SKAction.sequence([SKAction.group([SKAction.scale(to: 0.1, duration: 0.25), SKAction.fadeOut(withDuration: 0.25)]), SKAction.removeFromParent()]))
            }
        }
        vortices = keep
    }

    func castStorm(_ c: CardDef, team: Int, at p: CGPoint) {
        let flashNode = SKSpriteNode(color: UIColor(white: 1, alpha: 0.6), size: CGSize(width: W, height: H))
        flashNode.position = CGPoint(x: W / 2, y: H / 2)
        flashNode.zPosition = 95
        addChild(flashNode)
        flashNode.run(SKAction.sequence([SKAction.fadeOut(withDuration: 0.25), SKAction.removeFromParent()]))

        let puddle = SKShapeNode(circleOfRadius: 75)
        puddle.fillColor = UIColor(red: 0.3, green: 0.45, blue: 0.6, alpha: 0.28)
        puddle.strokeColor = UIColor(white: 1, alpha: 0.3)
        puddle.position = p
        puddle.zPosition = 4
        world.addChild(puddle)
        puddle.run(SKAction.sequence([SKAction.wait(forDuration: 4.5), SKAction.fadeOut(withDuration: 0.5), SKAction.removeFromParent()]))

        for k in 0..<3 {
            let bx = p.x + CGFloat.random(in: -45...45)
            let by = p.y + CGFloat.random(in: -45...45)
            let bolt = CGMutablePath()
            var y: CGFloat = 220
            var x: CGFloat = 0
            bolt.move(to: CGPoint(x: x, y: y))
            while y > 0 {
                y -= 30
                x += CGFloat.random(in: -12...12)
                bolt.addLine(to: CGPoint(x: x, y: max(y, 0)))
            }
            let line = SKShapeNode(path: bolt)
            line.strokeColor = UIColor(red: 1, green: 0.95, blue: 0.5, alpha: 1)
            line.lineWidth = 3
            line.glowWidth = 4
            line.position = CGPoint(x: bx - x, y: by)
            line.zPosition = 90
            line.alpha = 0
            fx.addChild(line)
            line.run(SKAction.sequence([SKAction.wait(forDuration: Double(k) * 0.12), SKAction.fadeIn(withDuration: 0.02),
                                        SKAction.wait(forDuration: 0.12), SKAction.fadeOut(withDuration: 0.2), SKAction.removeFromParent()]))
        }
        for e in entities where e.team != team && !e.dead && dist(e.pos, p) < 75 + e.radius {
            applyDamage(e, e.isTower ? c.dmg * 0.35 : c.dmg, source: c.id)
            if !e.isStructure { e.slow = 5 }
        }
        shake(4)
    }

    // MARK: - Loop

    override func update(_ currentTime: TimeInterval) {
        if lastTime == 0 { lastTime = currentTime }
        var dt = CGFloat(currentTime - lastTime)
        lastTime = currentTime
        dt = min(max(dt, 0), 1.0 / 20.0)
        guard phase == .playing else { return }
        if let trial = lifeguardTrial { trial.update(in: self, dt: trial.halfSpeed ? dt * 0.5 : dt); return }
        if let trial = bridgeTrial { trial.update(in: self, dt: dt); return }
        dt = slowMoDt(dt)
        updateLighting(dt: dt)
        if countdown > 0 {
            if let next = openingTextures.popLast(), let clip = LidoClip.load(next.id, back: next.back),
               let texture = clip.walk.first {
                SKTexture.preload([texture]) {}
            }
            countdown -= dt
            updateUI()
            return
        }

        timeLeft -= dt
        if !doubleAnnounced && timeLeft < 60 && !overtime {
            doubleAnnounced = true
            banner("GHIACCIOLI x2", color: UIColor(red: 1, green: 0.4, blue: 0.7, alpha: 1), hold: 0.8)
        }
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

        var mult: CGFloat = (overtime || timeLeft < 60) ? 2 : 1
        if GameScene.doubleMode { mult *= 2 }
        for t in 0..<2 {
            elixir[t] = min(10, elixir[t] + dt * mult / 2.8 * elixirRate)
        }
        if elixir[0] >= 10 { leak += dt }

        botTimer -= dt
        if botTimer <= 0 {
            botThink()
            let skill = CGFloat(min(Profile.arenaIndex, 7)) * 0.07
            botTimer = CGFloat.random(in: (0.65 - skill)...(1.35 - skill * 1.5))
        }

        updateCombat(dt: dt)
        if pendingEnd && !endingStarted {
            endingStarted = true
            phase = .over
            let zoom = SKAction.group([SKAction.scale(to: 1.1, duration: 0.6), SKAction.move(to: CGPoint(x: -W * 0.05, y: -H * 0.05), duration: 0.6)])
            zoom.timingMode = .easeOut
            stage.run(SKAction.sequence([zoom, SKAction.wait(forDuration: 0.6), SKAction.run { [weak self] in
                self?.stage.setScale(1)
                self?.stage.position = .zero
                self?.endGame()
            }]))
            return
        }
        updateUI()
    }

    func updateCombat(dt: CGFloat) {
        for e in entities where !e.dead {
            updateEntity(e, dt: dt)
        }
        updatePending(dt: dt)
        if bridgeTrial == nil { updateSpice(dt: dt) }
        updateProjectiles(dt: dt)
        updateVortices(dt: dt)
        separate()
        cleanup(dt: dt)
    }

    func updateEntity(_ e: Entity, dt: CGFloat) {
        e.moving = false
        if e.isKing && !e.active { return }
        if e.slow > 0 { e.slow -= dt }
        if e.buff > 0 { e.buff -= dt }
        if e.frenzy > 0 { e.frenzy -= dt }
        if let d = e.def, d.isBuilding {
            e.hp -= e.maxHp / d.life * dt
            if e.hp <= 0 { return }
        }
        if e.pushT > 0 {
            e.pushT -= dt
            var np = CGPoint(x: e.pos.x + e.pushV.x * dt, y: min(max(e.pos.y + e.pushV.y * dt, arenaBottom + 10), H - 10))
            if !e.ignoresWater && illegalRiver(np) { np.y = e.pos.y; e.pushT = 0 }
            e.pos = np
        }
        if e.stun > 0 {
            e.stun -= dt
            return
        }

        // abilità speciali
        switch e.beh {
        case "medusa", "riccio":
            let trigger: CGFloat = e.beh == "medusa" ? 22 : 18
            let blast: CGFloat = e.beh == "medusa" ? 55 : 35
            let victims = entities.filter { $0.team != e.team && !$0.dead && !$0.flying && !$0.isStructure && dist($0.pos, e.pos) < trigger + $0.radius }
            if !victims.isEmpty {
                for v in entities where v.team != e.team && !v.dead && !v.flying && dist(v.pos, e.pos) < blast + v.radius {
                    applyDamage(v, v.isTower ? e.dmg * 0.4 : e.dmg, source: e.id)
                }
                let boom = Art.circle(blast, fill: (e.def?.color ?? .white).withAlphaComponent(0.45), stroke: .white, width: 2)
                boom.position = e.pos
                boom.zPosition = 70
                boom.setScale(0.2)
                fx.addChild(boom)
                boom.run(SKAction.sequence([SKAction.group([SKAction.scale(to: 1, duration: 0.2), SKAction.fadeOut(withDuration: 0.4)]),
                                            SKAction.removeFromParent()]))
                e.hp = 0
            }
            return
        case "carretto":
            e.tick += dt
            if e.tick >= 8 {
                e.tick = 0
                elixir[e.team] = min(10, elixir[e.team] + 1)
                floatText("+1", at: CGPoint(x: e.pos.x, y: e.pos.y + 20), color: UIColor(red: 1, green: 0.5, blue: 0.75, alpha: 1))
            }
            return
        case "sirena":
            e.tick += dt
            if e.tick >= 3 {
                e.tick = 0
                let wave = Art.circle(60, fill: UIColor(red: 0.4, green: 1, blue: 0.8, alpha: 0.18), stroke: UIColor(red: 0.6, green: 1, blue: 0.9, alpha: 0.8), width: 1.5)
                wave.position = e.pos
                wave.zPosition = 6
                wave.setScale(0.2)
                fx.addChild(wave)
                wave.run(SKAction.sequence([SKAction.group([SKAction.scale(to: 1, duration: 0.4), SKAction.fadeOut(withDuration: 0.5)]), SKAction.removeFromParent()]))
                for o in entities where o.team == e.team && !o.dead && !o.isTower && dist(o.pos, e.pos) < 60 + o.radius && o.hp < o.maxHp {
                    o.hp = min(o.maxHp, o.hp + 70)
                }
            }
        case "re":
            e.tick += dt
            if e.tick >= 7, let bagnino = Cards.live("bagnino") {
                e.tick = 0
                let dy: CGFloat = e.team == 0 ? -22 : 22
                spawn(bagnino, team: e.team, at: CGPoint(x: e.pos.x + CGFloat.random(in: -15...15), y: e.pos.y + dy), deployDelay: 0.4)
            }
        default:
            if let d = e.def, d.spawnEvery > 0, let unit = Cards.live(d.spawnId) {
                e.tick += dt
                if e.tick >= d.spawnEvery {
                    e.tick = 0
                    let dy: CGFloat = e.team == 0 ? 24 : -24
                    spawn(unit, team: e.team, at: CGPoint(x: e.pos.x, y: e.pos.y + dy), deployDelay: 0.3)
                }
                return
            }
            if e.beh == "dj" { return }
        }

        if e.strikeTime >= 0 && e.strikeTime < e.windup && e.range <= 30 {
            e.atkTimer -= dt * attackFactor(e)
            return
        }
        guard let t = findTarget(e) else { return }
        let gap = dist(e.pos, t.pos) - t.radius - e.radius
        if gap <= e.range {
            e.atkTimer -= dt * attackFactor(e)
            if e.atkTimer <= 0 && e.rate > 0 {
                e.atkTimer = e.rate
                attack(e, t)
            }
        } else if let speed = e.def?.speed, speed > 0 {
            move(e, toward: t.pos, speed: speed * speedFactor(e), dt: dt, stopRadius: e.range + t.radius + e.radius)
            e.moving = true
        }
    }

    func findTarget(_ u: Entity) -> Entity? {
        let sight: CGFloat = max(u.range + 30, 120)
        var best: Entity?
        var bestD = CGFloat.greatestFiniteMagnitude
        for e in entities where e.team != u.team && !e.dead {
            if e.flying && !u.canHitAir { continue }
            if u.buildingsOnly && !e.isStructure { continue }
            if e.beh == "medusa" || e.beh == "riccio" { continue }   // le trappole non si vedono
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
        return abs(p.y - riverY) < riverHalf && bridgeXs.allSatisfy { abs(p.x - $0) > 17 }
    }

    func move(_ e: Entity, toward t: CGPoint, speed: CGFloat, dt: CGFloat, stopRadius: CGFloat = 0) {
        var dest = t
        if lifeguardTrial == nil && !e.ignoresWater {
            let eTop = e.pos.y > riverY
            let tTop = t.y > riverY
            if eTop != tTop {
                let bx = abs(e.pos.x - bridgeXs[0]) < abs(e.pos.x - bridgeXs[1]) ? bridgeXs[0] : bridgeXs[1]
                let side: CGFloat = eTop ? 1 : -1
                if abs(e.pos.x - bx) > 6 {
                    dest = CGPoint(x: bx, y: riverY + side * max(24, riverHalf + 9))
                } else {
                    dest = CGPoint(x: bx, y: riverY - side * 40)
                }
            }
        }
        let dx = dest.x - e.pos.x
        let dy = dest.y - e.pos.y
        let d = hypot(dx, dy)
        if d < 0.01 { return }
        var pace = speed
        var direction = CGPoint(x: dx / d, y: dy / d)
        if e.gait != nil {
            let desired = atan2(dy, dx)
            let old = e.travelHeading ?? desired
            let turn = atan2(sin(desired - old), cos(desired - old))
            let turnRate: CGFloat = e.beh == "bodybuilder" ? 6.4 : (e.gait == .glide || e.gait == .swim ? 7.5 : 10)
            let heading = old + min(turnRate * dt, max(-turnRate * dt, turn))
            e.turnLoad = min(1, max(-1, turn / 1.3))
            if e.gait == .glide || e.gait == .swim {
                direction = CGPoint(x: cos(heading), y: sin(heading))
            }
            e.travelHeading = heading
            let acceleration = max(1, speed * (e.gait == .glide ? 3.8 : 5.5))
            let remaining = dest == t ? max(0.08, d - stopRadius) : d
            e.travelSpeed = min(speed, e.travelSpeed + acceleration * dt, sqrt(2 * acceleration * remaining))
            pace = e.travelSpeed * max(0.10, cos(turn))
            orientFigure(e, dx: cos(heading), dy: sin(heading))
        }
        let step = min(pace * dt, d)
        let np = CGPoint(x: e.pos.x + dx / d * step, y: e.pos.y + dy / d * step)
        if lifeguardTrial != nil || e.ignoresWater || !illegalRiver(np) || illegalRiver(e.pos) {
            e.pos = np
        }
        if e.gait != nil { return }
        if abs(dx / d) > 0.25 { e.facing = dx < 0 ? -1 : 1 }
        if e.backClip != nil, abs(dy) > abs(dx) * 0.28 {
            e.dir = dy > 0 ? "back" : "front"
        }
        if !e.dirFrames.isEmpty {
            // vista in base alla direzione, con un margine per non cambiare di continuo
            let ax = abs(dx), ay = abs(dy)
            if e.dir == "side" {
                if ax < ay * 0.9 { e.dir = dy > 0 ? "back" : "front" }
            } else if ax > ay * 1.4 {
                e.dir = "side"
            } else {
                e.dir = dy > 0 ? "back" : "front"
            }
        }
    }

    func attackFactor(_ e: Entity) -> CGFloat {
        if e.isTower { return 1 }
        if e.buff > 0 { return 1.4 }
        if e.frenzy > 0 { return 2 }
        for o in entities where !o.dead && o.beh == "dj" && o.team == e.team && dist(o.pos, e.pos) < 85 {
            return 1.35
        }
        return 1
    }

    func speedFactor(_ e: Entity) -> CGFloat {
        var f: CGFloat = e.buff > 0 ? 1.4 : 1
        for o in entities where !o.dead && o.beh == "dj" && o.team == e.team && dist(o.pos, e.pos) < 85 {
            f *= 1.25
            break
        }
        if e.slow > 0 { f *= 0.6 }
        if !e.flying {
            for o in entities where !o.dead && o.beh == "nonna" && o.team != e.team && dist(o.pos, e.pos) < 50 {
                f *= 0.6
                break
            }
        }
        for o in entities where !o.dead && o.beh == "animatore" && o.team == e.team && o !== e && dist(o.pos, e.pos) < 55 {
            f *= 1.3
            break
        }
        return f
    }

    func splashDamage(center: CGPoint, radius: CGFloat, amount: CGFloat, team: Int, hitsAir: Bool, except: Entity?, source: String) {
        for o in entities where o.team != team && !o.dead && o !== except && dist(o.pos, center) < radius + o.radius {
            if o.flying && !hitsAir { continue }
            applyDamage(o, amount, source: source, from: center)
        }
        let ring = SKShapeNode(circleOfRadius: radius)
        ring.strokeColor = UIColor(white: 1, alpha: 0.7)
        ring.lineWidth = 2
        ring.fillColor = UIColor(white: 1, alpha: 0.12)
        ring.position = center
        ring.zPosition = 68
        ring.setScale(0.3)
        fx.addChild(ring)
        ring.run(SKAction.sequence([SKAction.group([SKAction.scale(to: 1, duration: 0.15), SKAction.fadeOut(withDuration: 0.25)]), SKAction.removeFromParent()]))
    }

    func attack(_ a: Entity, _ t: Entity, onMeleeContact: (() -> Void)? = nil) {
        if a.beh == "barbecue" {
            playAttackAnim(a, t)
            splashDamage(center: a.pos, radius: a.range + a.radius, amount: a.dmg, team: a.team, hitsAir: false, except: nil, source: a.sourceId)
            for _ in 0..<8 {
                let fl = Art.circle(CGFloat.random(in: 3...6), fill: UIColor(red: 1, green: CGFloat.random(in: 0.4...0.8), blue: 0.1, alpha: 0.9))
                let ang = CGFloat.random(in: 0...6.28), d = CGFloat.random(in: 10...(a.range + a.radius))
                fl.position = CGPoint(x: a.pos.x + cos(ang) * d, y: a.pos.y + sin(ang) * d)
                fl.zPosition = 69
                fx.addChild(fl)
                fl.run(SKAction.sequence([SKAction.group([SKAction.moveBy(x: 0, y: 14, duration: 0.4), SKAction.fadeOut(withDuration: 0.4), SKAction.scale(to: 0.3, duration: 0.4)]), SKAction.removeFromParent()]))
            }
            return
        }
        faceTarget(a, t)
        if a.range > 30 {
            let kind = a.isKing ? "cannon" : Art.projectileKind(source: a.sourceId, beh: a.beh, isTower: a.isTower)
            if a.isTower {
                fireRanged(a, t, kind: kind)
                return
            }
            // prima il gesto (carica il braccio), poi parte il colpo: così il lancio coincide con l'animazione
            let windup: CGFloat = (kind == "water" || kind == "light" || kind == "flash") ? 0.1 : 0.17
            playAttackAnim(a, t, windup: windup)
            later(windup) { [weak self, weak a, weak t] in
                guard let self = self, let a = a, let t = t, !a.dead, !t.dead else { return }
                self.fireRanged(a, t, kind: kind)
            }
        } else {
            let windup = a.contactDelay
            playAttackAnim(a, t, windup: windup)
            let dx = t.pos.x - a.pos.x, dy = t.pos.y - a.pos.y
            let distance = max(0.01, hypot(dx, dy))
            let reach = min(10, 4 + 0.22 * a.radius)
            a.lungeDir = CGPoint(x: dx / distance * reach, y: dy / distance * reach)
            a.lungeDuration = windup + a.recoveryDuration
            a.lungeT = a.lungeDuration
            later(windup) { [weak self, weak a, weak t] in
                guard let self = self, let a = a, let t = t, !a.dead, !t.dead, a.stun <= 0,
                      dist(a.pos, t.pos) <= a.range + a.radius + t.radius + 3 else { return }
                a.contactFrame = true
                self.resolveMelee(a, t)
                onMeleeContact?()
            }
        }
    }

    private func resolveMelee(_ a: Entity, _ t: Entity) {
        var dmg = a.dmg
        if a.firstHit {
            if a.beh == "surfista" { dmg *= 2 }
            if a.beh == "bagnino" && !t.isStructure {
                t.stun = max(t.stun, 0.8)
                floatText("Fiii!", at: CGPoint(x: a.pos.x, y: a.pos.y + 18), color: .white)
                whistleFX(at: a.pos)
            }
            a.firstHit = false
        }
        let mk = Art.meleeKind(a.sourceId)
        applyDamage(t, dmg, source: a.sourceId, from: a.pos)
        meleeFX(kind: mk, from: a, to: t)
        if let sp = a.def?.splash, sp > 0 {
            splashDamage(center: t.pos, radius: sp, amount: dmg * 0.8, team: a.team, hitsAir: a.canHitAir, except: t, source: a.sourceId)
        }
        if a.beh == "polpo" {
            for o in entities where o.team != a.team && !o.dead && o !== t && !o.flying && dist(o.pos, a.pos) < a.radius + o.radius + 26 {
                applyDamage(o, dmg * 0.8, source: a.sourceId, from: a.pos)
            }
        }
    }

    /// Ritardo in tempo di gioco (si ferma con la partita)
    func later(_ t: CGFloat, _ f: @escaping () -> Void) {
        pendingActions.append((t, f))
    }

    func updatePending(dt: CGFloat) {
        guard !pendingActions.isEmpty else { return }
        var keep: [(CGFloat, () -> Void)] = []
        var fire: [() -> Void] = []
        for (t, f) in pendingActions {
            if t - dt <= 0 { fire.append(f) } else { keep.append((t - dt, f)) }
        }
        pendingActions = keep
        fire.forEach { $0() }
    }

    /// Si gira verso il bersaglio prima di colpire
    private func orientFigure(_ e: Entity, dx: CGFloat, dy: CGFloat) {
        if abs(dx) > 0.24 { e.facing = dx >= 0 ? 1 : -1 }
        guard e.sideClip != nil else {
            if e.backClip != nil && abs(dy) > abs(dx) * 0.30 { e.dir = dy > 0 ? "back" : "front" }
            return
        }
        let threshold: CGFloat = e.dir == "side" ? 0.95 : 1.25
        e.dir = abs(dx) > abs(dy) * threshold ? "side" : (dy > 0 ? "back" : "front")
    }

    func faceTarget(_ a: Entity, _ t: Entity) {
        guard !a.isStructure else { return }
        let dx = t.pos.x - a.pos.x, dy = t.pos.y - a.pos.y
        if a.gait != nil {
            let d = max(0.001, hypot(dx, dy))
            a.travelHeading = atan2(dy, dx)
            orientFigure(a, dx: dx / d, dy: dy / d)
            return
        }
        if abs(dx) > 2 { a.facing = dx < 0 ? -1 : 1 }
        if a.backClip != nil, abs(dy) > abs(dx) * 0.28 {
            a.dir = dy > 0 ? "back" : "front"
        }
        if !a.dirFrames.isEmpty {
            if abs(dx) > abs(dy) * 1.2 { a.dir = "side" } else { a.dir = dy > 0 ? "back" : "front" }
        }
    }

    func playAttackAnim(_ a: Entity, _ t: Entity, windup: CGFloat = 0) {
        if a.frontClip != nil {
            a.windup = windup
            a.strikeTime = 0
            return
        }
        if let atkF = a.dirFrames["atk"], let sp = Art.sprite(of: a.art) {
            sp.removeAction(forKey: "walk")
            a.animDir = ""
            let idle = a.dirFrames[a.dir]?.first
            // l'attacco dura circa mezzo secondo qualunque sia il numero di fotogrammi
            let atkStep = max(0.03, min(0.09, 0.5 / Double(atkF.count)))
            sp.run(SKAction.sequence([SKAction.animate(with: atkF, timePerFrame: atkStep, resize: false, restore: false),
                                      SKAction.run { if let i = idle { sp.texture = i } }]), withKey: "atk")
        } else if a.gait == nil, let atk = Sprites.attackFrame(a.id), let sp = Art.sprite(of: a.art) {
            sp.removeAction(forKey: "walk")
            let base = a.baseTexture
            sp.run(SKAction.sequence([SKAction.setTexture(atk), SKAction.wait(forDuration: 0.22),
                                      SKAction.run { if let b = base { sp.texture = b } }]), withKey: "atk")
        } else if let sp = Art.sprite(of: a.art), sp.action(forKey: "atk") == nil, sp.action(forKey: "spawn") == nil {
            // illustrazione singola: scatto d'attacco (carica, colpo, ritorno)
            let lean: CGFloat = (t.pos.x < a.pos.x ? 1 : -1) * 0.18
            sp.run(SKAction.sequence([
                SKAction.group([SKAction.scaleY(to: 0.86, duration: 0.07), SKAction.rotate(toAngle: -lean * 0.5, duration: 0.07)]),
                SKAction.group([SKAction.scaleY(to: 1.12, duration: 0.06), SKAction.rotate(toAngle: lean, duration: 0.06)]),
                SKAction.group([SKAction.scaleY(to: 1.0, duration: 0.14), SKAction.rotate(toAngle: 0, duration: 0.14)])
            ]), withKey: "atk")
        }
    }

    func fireRanged(_ a: Entity, _ t: Entity, kind: String) {
        Sfx.play("shoot", on: self, minGap: 0.09)
        let stun: CGFloat = a.beh == "fotografo" ? 0.5 : (a.beh == "gelataio" ? 0.25 : 0)
        let slow: CGFloat = a.beh == "bagnina" ? 2.5 : 0
        // il colpo parte dalla mano, dal lato verso cui guarda
        let hand: CGFloat = a.isStructure ? 0 : a.facing * a.radius * 0.6
        let from = CGPoint(x: a.pos.x + hand, y: a.pos.y + (a.isTower ? 26 : a.radius + 4))
        if kind == "water" || kind == "flash" || kind == "light" {
            beamFX(kind: kind, from: from, to: t.pos, team: a.team)
            let delay: CGFloat = kind == "water" ? 0.1 : 0
            let dmg = a.dmg, src = a.sourceId, team = a.team, spl = a.def?.splash ?? 0, air = a.canHitAir
            later(delay) { [weak self, weak t] in
                guard let self = self, let t = t, !t.dead else { return }
                self.landHit(t, dmg: dmg, source: src, team: team, splash: spl, hitsAir: air, stun: stun, slow: slow, kind: kind, from: from)
            }
        } else {
            let node = Art.projectileNode(kind: kind, team: a.team)
            let p = Projectile(from: from, target: t, dmg: a.dmg, source: a.sourceId, team: a.team, node: node)
            p.kind = kind
            p.splash = a.def?.splash ?? 0
            p.stunOnHit = stun
            p.slowOnHit = slow
            p.hitsAir = a.canHitAir
            switch kind {
            case "coconut", "melon", "slipper", "juggle": p.arc = 34; p.spin = 9; p.speed = 260
            case "scoop", "sand": p.arc = 30; p.speed = 270
            case "buoy", "volley", "soccer": p.arc = 30; p.spin = 7; p.speed = 280
            case "cannon": p.arc = 44; p.speed = 240
            case "harpoon", "hook": p.faceDir = true; p.speed = 420
            case "ball": p.arc = 10; p.speed = 430
            case "note", "bubble": p.wobble = true; p.speed = 220
            case "gust": p.wobble = true; p.spin = -10; p.speed = 300
            case "wrench": p.spin = 12; p.arc = 20; p.speed = 300
            default: p.speed = a.isTower ? 380 : 340
            }
            if a.isTower { p.arc = a.isKing ? 30 : 18; p.speed = a.isKing ? 300 : 340; p.spin = a.isKing ? 0 : 3 }
            // ombra a terra per i colpi lanciati in aria: fa capire dove cadranno
            if p.arc > 12 && !t.flying {
                let sh = SKShapeNode(ellipseOf: CGSize(width: 10, height: 4))
                sh.fillColor = UIColor(white: 0, alpha: 0.28)
                sh.strokeColor = .clear
                sh.position = from
                sh.zPosition = 8
                fx.addChild(sh)
                p.shadow = sh
            }
            if kind == "cannon" { Sfx.play("boom", on: self, minGap: 0.2); muzzleFX(at: from, dir: CGPoint(x: t.pos.x - from.x, y: t.pos.y - from.y)) }
            // il proiettile "esce" dalla mano: parte piccolo e cresce subito
            node.setScale(0.4)
            node.run(SKAction.scale(to: 1, duration: 0.08))
            fx.addChild(p.node)
            projectiles.append(p)
        }
        if a.isTower { a.art?.run(SKAction.sequence([SKAction.scale(to: 1.06, duration: 0.05), SKAction.scale(to: 1.0, duration: 0.1)])) }
    }

    /// Schiacciata del bersaglio colpito (non le torri, che già tremano)
    func squash(_ t: Entity, amount: CGFloat) {
        guard !t.isStructure, let art = t.art, art.action(forKey: "squash") == nil else { return }
        art.run(SKAction.sequence([SKAction.group([SKAction.scaleX(to: 1 + amount * 0.6, duration: 0.05), SKAction.scaleY(to: 1 - amount, duration: 0.05)]),
                                   SKAction.group([SKAction.scaleX(to: 1, duration: 0.12), SKAction.scaleY(to: 1, duration: 0.12)])]), withKey: "squash")
    }

    func muzzleFX(at p: CGPoint, dir: CGPoint) {
        let d = max(hypot(dir.x, dir.y), 0.01)
        let f = Art.circle(7, fill: UIColor(red: 1, green: 0.85, blue: 0.4, alpha: 0.95))
        f.position = p
        f.zPosition = 72
        fx.addChild(f)
        f.run(SKAction.sequence([SKAction.group([SKAction.scale(to: 1.8, duration: 0.08), SKAction.fadeOut(withDuration: 0.12)]), SKAction.removeFromParent()]))
        for _ in 0..<4 {
            let sm = Art.circle(CGFloat.random(in: 3...5), fill: UIColor(white: 0.85, alpha: 0.7))
            sm.position = p
            sm.zPosition = 71
            fx.addChild(sm)
            sm.run(SKAction.sequence([SKAction.group([SKAction.moveBy(x: dir.x / d * 10 + CGFloat.random(in: -5...5), y: dir.y / d * 10 + CGFloat.random(in: 2...8), duration: 0.45),
                                                      SKAction.fadeOut(withDuration: 0.45), SKAction.scale(to: 2, duration: 0.45)]), SKAction.removeFromParent()]))
        }
    }

    func whistleFX(at p: CGPoint) {
        for i in 0..<2 {
            let r = Art.circle(10, fill: .clear, stroke: UIColor(white: 1, alpha: 0.9), width: 1.5)
            r.position = CGPoint(x: p.x, y: p.y + 14)
            r.zPosition = 75
            r.alpha = 0
            fx.addChild(r)
            r.run(SKAction.sequence([SKAction.wait(forDuration: Double(i) * 0.12), SKAction.fadeIn(withDuration: 0.01),
                                     SKAction.group([SKAction.scale(to: 2.6, duration: 0.35), SKAction.fadeOut(withDuration: 0.35)]), SKAction.removeFromParent()]))
        }
    }

    /// Effetto del colpo corpo a corpo, diverso per tipo: chele, morso, botta, fendente, carica…
    func meleeFX(kind: String, from a: Entity, to t: Entity) {
        let dx = t.pos.x - a.pos.x, dy = t.pos.y - a.pos.y
        let d = max(hypot(dx, dy), 0.01)
        let ang = atan2(dy, dx)
        let hit = CGPoint(x: t.pos.x - dx / d * t.radius * 0.5, y: t.pos.y - dy / d * t.radius * 0.5 + 4)
        func arc(_ r: CGFloat, _ a0: CGFloat, _ a1: CGFloat, color: UIColor, width: CGFloat) -> SKShapeNode {
            let path = CGMutablePath()
            path.addArc(center: .zero, radius: r, startAngle: a0, endAngle: a1, clockwise: false)
            let s = SKShapeNode(path: path)
            s.strokeColor = color
            s.lineWidth = width
            s.lineCap = .round
            s.zPosition = 78
            return s
        }
        switch kind {
        case "pinch":
            // due chele che si chiudono sul bersaglio
            for side in [-1.0, 1.0] as [CGFloat] {
                let c = arc(7, -0.9, 0.9, color: UIColor(red: 1, green: 0.4, blue: 0.25, alpha: 1), width: 2.5)
                c.position = hit
                c.zRotation = ang + .pi + side * 0.9
                fx.addChild(c)
                c.run(SKAction.sequence([SKAction.rotate(byAngle: -side * 0.8, duration: 0.08), SKAction.fadeOut(withDuration: 0.12), SKAction.removeFromParent()]))
            }
            starBurst(at: hit, color: UIColor(red: 1, green: 0.9, blue: 0.6, alpha: 1), n: 4, size: 0.8)
        case "bite":
            // fauci che si chiudono: due archi bianchi, sopra e sotto
            for side in [1.0, -1.0] as [CGFloat] {
                let j = arc(10, .pi * 0.15, .pi * 0.85, color: .white, width: 3)
                j.position = CGPoint(x: hit.x, y: hit.y + side * 9)
                j.yScale = side
                fx.addChild(j)
                j.run(SKAction.sequence([SKAction.moveBy(x: 0, y: -side * 7, duration: 0.07), SKAction.fadeOut(withDuration: 0.12), SKAction.removeFromParent()]))
            }
            for _ in 0..<3 {
                let dr = Art.circle(1.8, fill: UIColor(red: 0.55, green: 0.85, blue: 1, alpha: 1))
                dr.position = hit
                dr.zPosition = 79
                fx.addChild(dr)
                dr.run(SKAction.sequence([SKAction.moveBy(x: CGFloat.random(in: -14...14), y: CGFloat.random(in: 4...14), duration: 0.25),
                                          SKAction.fadeOut(withDuration: 0.1), SKAction.removeFromParent()]))
            }
        case "smash":
            // botta pesante: polvere a terra e onda d'urto
            dustRing(at: t.pos, radius: t.radius + 6)
            let ring = Art.circle(t.radius + 4, fill: .clear, stroke: UIColor(white: 1, alpha: 0.85), width: 2.5)
            ring.position = t.pos
            ring.zPosition = 77
            ring.setScale(0.5)
            fx.addChild(ring)
            ring.run(SKAction.sequence([SKAction.group([SKAction.scale(to: 1.5, duration: 0.18), SKAction.fadeOut(withDuration: 0.22)]), SKAction.removeFromParent()]))
            starBurst(at: hit, color: UIColor(red: 1, green: 0.85, blue: 0.4, alpha: 1), n: 6, size: 1.2)
            if a.maxHp >= 2000 { shake(2) }
        case "slash":
            // fendente: scia bianca curva
            let s = arc(14, -1.1, 1.1, color: UIColor(white: 1, alpha: 0.95), width: 3.5)
            s.position = hit
            s.zRotation = ang + .pi
            s.glowWidth = 2
            fx.addChild(s)
            s.run(SKAction.sequence([SKAction.group([SKAction.rotate(byAngle: -0.8, duration: 0.1), SKAction.fadeOut(withDuration: 0.16)]), SKAction.removeFromParent()]))
        case "bonk":
            // padella o racchetta: "dong" con stelline
            let r = Art.circle(6, fill: .clear, stroke: UIColor(red: 1, green: 0.95, blue: 0.5, alpha: 1), width: 2)
            r.position = hit
            r.zPosition = 78
            fx.addChild(r)
            r.run(SKAction.sequence([SKAction.group([SKAction.scale(to: 2.4, duration: 0.16), SKAction.fadeOut(withDuration: 0.18)]), SKAction.removeFromParent()]))
            starBurst(at: hit, color: UIColor(red: 1, green: 0.95, blue: 0.4, alpha: 1), n: 5, size: 1)
        case "ram":
            // carica: linee di velocità dietro e polvere all'urto
            for i in 0..<3 {
                let l = SKShapeNode(rectOf: CGSize(width: 14, height: 1.6), cornerRadius: 0.8)
                l.fillColor = UIColor(white: 1, alpha: 0.8)
                l.strokeColor = .clear
                l.zRotation = ang
                l.position = CGPoint(x: a.pos.x - dx / d * 12 + CGFloat(i - 1) * -dy / d * 6, y: a.pos.y - dy / d * 12 + CGFloat(i - 1) * dx / d * 6)
                l.zPosition = 30
                fx.addChild(l)
                l.run(SKAction.sequence([SKAction.group([SKAction.moveBy(x: -dx / d * 10, y: -dy / d * 10, duration: 0.18), SKAction.fadeOut(withDuration: 0.18)]), SKAction.removeFromParent()]))
            }
            puff(at: hit, count: 4)
        case "sting":
            spark(at: hit, color: UIColor(red: 1, green: 0.4, blue: 0.4, alpha: 1))
        default:
            starBurst(at: hit, color: UIColor(red: 1, green: 0.95, blue: 0.6, alpha: 1), n: 4, size: 0.9)
        }
    }

    /// Stellina a raggi (colpo a segno)
    func starBurst(at p: CGPoint, color: UIColor, n: Int, size: CGFloat) {
        let path = CGMutablePath()
        let pts = n * 2
        for i in 0..<pts {
            let r: CGFloat = (i % 2 == 0 ? 9 : 3.5) * size
            let a = CGFloat(i) / CGFloat(pts) * 2 * .pi + .pi / 2
            let q = CGPoint(x: cos(a) * r, y: sin(a) * r)
            if i == 0 { path.move(to: q) } else { path.addLine(to: q) }
        }
        path.closeSubpath()
        let st = SKShapeNode(path: path)
        st.fillColor = color
        st.strokeColor = UIColor(white: 1, alpha: 0.9)
        st.lineWidth = 1
        st.position = p
        st.zPosition = 79
        st.setScale(0.4)
        st.zRotation = CGFloat.random(in: 0...1)
        fx.addChild(st)
        st.run(SKAction.sequence([SKAction.scale(to: 1.2, duration: 0.06), SKAction.group([SKAction.scale(to: 0.8, duration: 0.12), SKAction.fadeOut(withDuration: 0.12)]),
                                  SKAction.removeFromParent()]))
    }

    func applyDamage(_ t: Entity, _ amount: CGFloat, source: String, from origin: CGPoint? = nil) {
        guard !t.dead else { return }
        t.hp -= amount
        if !t.isStructure && amount > 0 {
            let from = origin ?? CGPoint(x: t.pos.x, y: t.pos.y + (t.team == 0 ? 1 : -1))
            let dx = t.pos.x - from.x, dy = t.pos.y - from.y
            let d = max(0.01, hypot(dx, dy))
            let impulse = (1.1 + 6.4 * pow(1 - t.visualMass, 2)) * min(1, 0.55 + amount / 160)
            t.recoilVector = CGPoint(x: dx / d * impulse, y: dy / d * impulse)
            t.recoilTime = 0.27
        }
        if amount >= 20 { Sfx.play("hit", on: self, minGap: 0.08) }
        if source != "torre" { matchDealt[1 - t.team][source, default: 0] += amount }
        if let tid = t.def?.id, !t.isTower { matchTaken[t.team][tid, default: 0] += min(amount, max(0, t.hp + amount)) }
        if t.isKing { t.active = true }
        if t.team == 0 && t.isTower {
            damageBy[source, default: 0] += amount
        }
        if t.id != "medusa" && t.id != "riccio" {
            t.barBg.isHidden = false
            t.hpFill.isHidden = false
        }
        if let sp = Art.sprite(of: t.art) {
            sp.removeAction(forKey: "hit")
            sp.run(SKAction.sequence([SKAction.colorize(with: UIColor(red: 1, green: 0.25, blue: 0.2, alpha: 1), colorBlendFactor: 0.65, duration: 0.04),
                                      SKAction.colorize(withColorBlendFactor: 0, duration: 0.14)]), withKey: "hit")
        }
        if t.isTower {
            t.art?.removeAction(forKey: "shake")
            t.art?.run(SKAction.sequence([SKAction.moveBy(x: 1.5, y: 0, duration: 0.03), SKAction.moveBy(x: -3, y: 0, duration: 0.05),
                                          SKAction.moveBy(x: 1.5, y: 0, duration: 0.03)]), withKey: "shake")
        }
        if amount >= 25 {
            damageText(amount, at: CGPoint(x: t.pos.x + CGFloat.random(in: -6...6), y: t.pos.y + t.radius + 6), onMine: t.team == 0)
        }
        if t.isTower && t.crackLevel >= 1 && CGFloat.random(in: 0...1) < 0.35 { chips(from: t, count: 2) }
    }

    func updateProjectiles(dt: CGFloat) {
        var keep: [Projectile] = []
        for p in projectiles {
            // se il bersaglio muore in volo il colpo prosegue fino all'ultimo punto e cade a terra
            if let t = p.target, !t.dead { p.aim = t.pos } else { p.target = nil }
            let dx = p.aim.x - p.pos.x
            let dy = p.aim.y - p.pos.y
            let d = hypot(dx, dy)
            let step: CGFloat = p.speed * dt
            if d <= max(step, 6) {
                if let t = p.target {
                    landHit(t, dmg: p.dmg, source: p.source, team: p.team, splash: p.splash, hitsAir: p.hitsAir, stun: p.stunOnHit, slow: p.slowOnHit, kind: p.kind, from: p.pos)
                } else {
                    impactFX(kind: p.kind, at: p.aim)
                    if p.splash > 0 {
                        splashDamage(center: p.aim, radius: p.splash, amount: p.dmg * 0.8, team: p.team, hitsAir: p.hitsAir, except: nil, source: p.source)
                    }
                }
                p.node.removeFromParent()
                p.shadow?.removeFromParent()
                continue
            }
            p.pos = CGPoint(x: p.pos.x + dx / d * step + windX * dt * 0.7, y: p.pos.y + dy / d * step)
            // traiettoria: ad arco per chi lancia, dritta per arpione e amo, ondeggiante per note e bolle
            let prog = max(0, min(1, 1 - d / max(p.total, d)))
            var off = CGPoint.zero
            var h: CGFloat = 0
            if p.arc > 0 { h = sin(prog * .pi) * p.arc * min(1, p.total / 110); off.y = h }
            if p.wobble { off.x = sin(prog * 14) * 4; off.y = cos(prog * 11) * 3 }
            p.node.position = CGPoint(x: p.pos.x + off.x, y: p.pos.y + off.y)
            // in alto il proiettile sembra più vicino (più grande), l'ombra si stringe
            if p.arc > 12 { p.node.setScale(1 + h / 110) }
            if let sh = p.shadow {
                sh.position = p.pos
                sh.setScale(max(0.45, 1 - h / 70))
                sh.alpha = max(0.4, 1 - h / 90)
            }
            if p.spin != 0 { p.node.zRotation += p.spin * dt * (dx < 0 ? 1 : -1) }
            if p.faceDir {
                // con l'arco la punta segue la curva
                let slope = p.arc > 0 ? cos(prog * .pi) * p.arc * .pi / max(p.total, 1) * min(1, p.total / 110) : 0
                p.node.zRotation = atan2(dy / d + slope, dx / d)
            }
            p.trail += dt
            if p.trail > 0.035 && ["drop", "cannon", "bubble", "harpoon", "note"].contains(p.kind) {
                p.trail = 0
                let c: UIColor
                switch p.kind {
                case "cannon": c = UIColor(white: 0.85, alpha: 0.6)
                case "note": c = UIColor(red: 1, green: 0.8, blue: 0.95, alpha: 0.6)
                case "harpoon": c = UIColor(white: 1, alpha: 0.5)
                default: c = UIColor(red: 0.6, green: 0.88, blue: 1, alpha: 0.7)
                }
                let dot = Art.circle(p.kind == "cannon" ? 3.5 : 1.8, fill: c)
                dot.position = p.node.position
                dot.zPosition = 59
                fx.addChild(dot)
                dot.run(SKAction.sequence([SKAction.group([SKAction.fadeOut(withDuration: 0.25), SKAction.scale(to: p.kind == "cannon" ? 1.8 : 0.3, duration: 0.25)]), SKAction.removeFromParent()]))
            }
            keep.append(p)
        }
        projectiles = keep
    }

    /// Colpo arrivato: danno, effetti speciali e l'impatto del tipo giusto (schizzo, cocco che si rompe, esplosione…)
    func landHit(_ t: Entity, dmg: CGFloat, source: String, team: Int, splash: CGFloat, hitsAir: Bool, stun: CGFloat, slow: CGFloat, kind: String, from origin: CGPoint) {
        applyDamage(t, dmg, source: source, from: origin)
        impactFX(kind: kind, at: t.pos)
        if kind == "water" || kind == "drop" || kind == "bubble" { puddle(at: t.pos, size: kind == "water" ? 1 : 0.6) }
        if slow > 0 && !t.isStructure { t.slow = max(t.slow, slow) }
        if stun > 0 && !t.isTower {
            t.stun = max(t.stun, stun)
            let fl = Art.circle(14, fill: UIColor(white: 1, alpha: 0.85))
            fl.position = t.pos
            fl.zPosition = 80
            fx.addChild(fl)
            fl.run(SKAction.sequence([SKAction.group([SKAction.scale(to: 1.8, duration: 0.15), SKAction.fadeOut(withDuration: 0.15)]), SKAction.removeFromParent()]))
        }
        if splash > 0 {
            splashDamage(center: t.pos, radius: splash, amount: dmg * 0.8, team: team, hitsAir: hitsAir, except: t, source: source)
        }
    }

    func impactFX(kind: String, at p: CGPoint) {
        switch kind {
        case "drop", "water", "bubble", "buoy": Sfx.play("splash", on: self, minGap: 0.12)
        case "note", "scoop", "volley", "soccer", "ball": Sfx.play("pop", on: self, minGap: 0.1)
        case "cannon": Sfx.play("boom", on: self, minGap: 0.15)
        default: break
        }
        let bits: [UIColor]
        var n = 6, sp: CGFloat = 26, r: ClosedRange<CGFloat> = 1.6...3
        switch kind {
        case "drop", "water", "bubble": bits = [UIColor(red: 0.45, green: 0.82, blue: 1, alpha: 1), .white]; n = 8
        case "coconut": bits = [UIColor(red: 0.48, green: 0.29, blue: 0.13, alpha: 1), UIColor(white: 0.97, alpha: 1)]; n = 7; r = 2...3.6
        case "melon": bits = [UIColor(red: 1, green: 0.31, blue: 0.37, alpha: 1), UIColor(red: 0.18, green: 0.62, blue: 0.24, alpha: 1)]; n = 7
        case "scoop": bits = [UIColor(red: 1, green: 0.62, blue: 0.76, alpha: 1), UIColor(red: 0.56, green: 0.88, blue: 0.78, alpha: 1), .white]; n = 8
        case "sand": bits = [UIColor(red: 0.91, green: 0.76, blue: 0.48, alpha: 1)]; n = 9; sp = 20
        case "cannon":
            let ring = Art.circle(10, fill: UIColor(red: 1, green: 0.75, blue: 0.3, alpha: 0.85))
            ring.position = p
            ring.zPosition = 79
            fx.addChild(ring)
            ring.run(SKAction.sequence([SKAction.group([SKAction.scale(to: 2.4, duration: 0.2), SKAction.fadeOut(withDuration: 0.25)]), SKAction.removeFromParent()]))
            bits = [UIColor(white: 0.8, alpha: 0.9), UIColor(white: 0.55, alpha: 0.9)]; n = 8; sp = 34; r = 2.5...4.5
        case "note": bits = [UIColor(red: 1, green: 0.44, blue: 0.63, alpha: 1), UIColor(red: 0.5, green: 0.82, blue: 0.96, alpha: 1)]; n = 5
        case "flash", "light": bits = [.white, UIColor(red: 1, green: 0.95, blue: 0.6, alpha: 1)]; n = 8
        case "gust": bits = [UIColor(white: 1, alpha: 0.9), UIColor(red: 0.8, green: 0.93, blue: 1, alpha: 0.9)]; n = 6; sp = 30
        default: spark(at: p, color: UIColor(white: 1, alpha: 0.95)); return
        }
        for i in 0..<n {
            let c = Art.circle(CGFloat.random(in: r), fill: bits[i % bits.count])
            c.position = p
            c.zPosition = 80
            fx.addChild(c)
            let a = CGFloat.random(in: 0...(2 * .pi)), d = CGFloat.random(in: sp * 0.5...sp)
            c.run(SKAction.sequence([SKAction.group([SKAction.moveBy(x: cos(a) * d, y: sin(a) * d + 6, duration: 0.3),
                                                     SKAction.fadeOut(withDuration: 0.3)]), SKAction.removeFromParent()]))
        }
    }

    /// Effetti istantanei: getto della pistola ad acqua, flash del fotografo, raggio del faro
    func beamFX(kind: String, from: CGPoint, to: CGPoint, team: Int) {
        let path = CGMutablePath()
        path.move(to: from)
        let mid = CGPoint(x: (from.x + to.x) / 2, y: (from.y + to.y) / 2 + (kind == "water" ? 12 : 0))
        path.addQuadCurve(to: to, control: mid)
        if kind == "water" {
            // getto vero: si allunga dalla pistola al bersaglio, poi le gocce cadono
            func q(_ u: CGFloat) -> CGPoint {
                let v = 1 - u
                return CGPoint(x: v * v * from.x + 2 * v * u * mid.x + u * u * to.x, y: v * v * from.y + 2 * v * u * mid.y + u * u * to.y)
            }
            let layers: [(CGFloat, UIColor)] = [(5.5, UIColor(red: 0.18, green: 0.52, blue: 0.92, alpha: 0.85)), (2.6, UIColor(red: 0.78, green: 0.96, blue: 1, alpha: 1))]
            let steps = 6
            for i in 1...steps {
                let u = CGFloat(i) / CGFloat(steps)
                let part = CGMutablePath()
                part.move(to: from)
                for j in 1...(i * 3) { part.addLine(to: q(u * CGFloat(j) / CGFloat(i * 3))) }
                for (w, c) in layers {
                    let sn = SKShapeNode(path: part)
                    sn.strokeColor = c
                    sn.lineWidth = w
                    sn.lineCap = .round
                    sn.zPosition = 70
                    sn.alpha = 0
                    fx.addChild(sn)
                    let show = Double(i - 1) * 0.016
                    sn.run(SKAction.sequence([SKAction.wait(forDuration: show), SKAction.fadeIn(withDuration: 0),
                                              SKAction.wait(forDuration: i == steps ? 0.12 : 0.017), SKAction.fadeOut(withDuration: i == steps ? 0.14 : 0),
                                              SKAction.removeFromParent()]))
                }
            }
            for k in 0..<5 {
                let u = CGFloat.random(in: 0.2...0.95)
                let pt = q(u)
                let dr = Art.circle(CGFloat.random(in: 1.2...2.2), fill: UIColor(red: 0.7, green: 0.92, blue: 1, alpha: 0.9))
                dr.position = pt
                dr.zPosition = 69
                dr.alpha = 0
                fx.addChild(dr)
                dr.run(SKAction.sequence([SKAction.wait(forDuration: 0.1 + Double(k) * 0.02), SKAction.fadeIn(withDuration: 0),
                                          SKAction.group([SKAction.moveBy(x: CGFloat.random(in: -4...4), y: -10, duration: 0.25), SKAction.fadeOut(withDuration: 0.25)]),
                                          SKAction.removeFromParent()]))
            }
        } else {
            let s = SKShapeNode(path: path)
            s.strokeColor = kind == "light" ? UIColor(red: 1, green: 0.95, blue: 0.55, alpha: 0.75) : UIColor(white: 1, alpha: 0.9)
            s.lineWidth = kind == "light" ? 9 : 3
            s.lineCap = .round
            s.glowWidth = 4
            s.zPosition = 70
            fx.addChild(s)
            s.run(SKAction.sequence([SKAction.fadeOut(withDuration: 0.2), SKAction.removeFromParent()]))
            let fl = Art.circle(kind == "light" ? 10 : 8, fill: UIColor(white: 1, alpha: 0.95))
            fl.position = from
            fl.zPosition = 71
            fx.addChild(fl)
            fl.run(SKAction.sequence([SKAction.group([SKAction.scale(to: 2, duration: 0.12), SKAction.fadeOut(withDuration: 0.15)]), SKAction.removeFromParent()]))
        }
    }

    /// Cerchio a terra che segna dove arriverà l'incantesimo
    func castMarker(at p: CGPoint, radius: CGFloat, team: Int) {
        let col = team == 0 ? UIColor(red: 0.4, green: 0.8, blue: 1, alpha: 1) : UIColor(red: 1, green: 0.45, blue: 0.5, alpha: 1)
        let m = SKShapeNode(ellipseOf: CGSize(width: radius * 2, height: radius * 1.4))
        m.fillColor = col.withAlphaComponent(0.12)
        m.strokeColor = col.withAlphaComponent(0.85)
        m.lineWidth = 2
        m.position = p
        m.zPosition = 7
        m.setScale(1.3)
        m.alpha = 0
        fx.addChild(m)
        m.run(SKAction.sequence([SKAction.group([SKAction.fadeIn(withDuration: 0.08), SKAction.scale(to: 1, duration: 0.25)]),
                                 SKAction.wait(forDuration: 0.35), SKAction.fadeOut(withDuration: 0.25), SKAction.removeFromParent()]))
    }

    /// Lancio ad arco dalla torre del Re (anguria): ritorna la durata del volo
    @discardableResult
    func lobFromKing(kind: String, size: CGFloat, team: Int, to p: CGPoint) -> CGFloat {
        let from = CGPoint(x: W / 2, y: team == 0 ? 186 : 664)
        let d = dist(from, p)
        let t = Double(min(0.75, max(0.4, d / 520)))
        let holder = SKNode()
        holder.position = from
        holder.zPosition = 88
        let sh = SKShapeNode(ellipseOf: CGSize(width: size * 0.9, height: size * 0.32))
        sh.fillColor = UIColor(white: 0, alpha: 0.28)
        sh.strokeColor = .clear
        holder.addChild(sh)
        let body = Art.projectileNode(kind: kind, team: team)
        if let sp = body as? SKSpriteNode { sp.size = CGSize(width: size, height: size) } else { body.setScale(size / 18) }
        holder.addChild(body)
        fx.addChild(holder)
        let h = min(120, 40 + d * 0.25)
        let up = SKAction.moveBy(x: 0, y: h, duration: t / 2); up.timingMode = .easeOut
        let dn = SKAction.moveBy(x: 0, y: -h, duration: t / 2); dn.timingMode = .easeIn
        body.run(SKAction.group([SKAction.sequence([up, dn]), SKAction.rotate(byAngle: -6, duration: t),
                                 SKAction.sequence([SKAction.scale(by: 1.5, duration: t / 2), SKAction.scale(by: 1 / 1.5, duration: t / 2)])]))
        sh.run(SKAction.sequence([SKAction.group([SKAction.scale(to: 0.5, duration: t / 2), SKAction.fadeAlpha(to: 0.5, duration: t / 2)]),
                                  SKAction.group([SKAction.scale(to: 1, duration: t / 2), SKAction.fadeAlpha(to: 1, duration: t / 2)])]))
        holder.run(SKAction.sequence([SKAction.move(to: p, duration: t), SKAction.removeFromParent()]))
        return CGFloat(t)
    }

    /// Secchio che si rovescia sopra il punto
    func bucketFX(at p: CGPoint) {
        let b = SKNode()
        b.position = CGPoint(x: p.x - 10, y: p.y + 58)
        b.zPosition = 90
        let body = CGMutablePath()
        body.move(to: CGPoint(x: -11, y: 10)); body.addLine(to: CGPoint(x: 11, y: 10)); body.addLine(to: CGPoint(x: 8, y: -10)); body.addLine(to: CGPoint(x: -8, y: -10)); body.closeSubpath()
        let bs = SKShapeNode(path: body)
        bs.fillColor = UIColor(red: 0.2, green: 0.55, blue: 0.95, alpha: 1)
        bs.strokeColor = UIColor(red: 0.1, green: 0.2, blue: 0.4, alpha: 1)
        bs.lineWidth = 1.5
        b.addChild(bs)
        let rim = SKShapeNode(rectOf: CGSize(width: 24, height: 3), cornerRadius: 1.5)
        rim.fillColor = UIColor(red: 0.85, green: 0.95, blue: 1, alpha: 1)
        rim.strokeColor = .clear
        rim.position = CGPoint(x: 0, y: 10)
        b.addChild(rim)
        let handle = CGMutablePath()
        handle.addArc(center: CGPoint(x: 0, y: 10), radius: 12, startAngle: 0.2, endAngle: .pi - 0.2, clockwise: false)
        let hs = SKShapeNode(path: handle)
        hs.strokeColor = UIColor(white: 0.85, alpha: 1)
        hs.lineWidth = 1.2
        b.addChild(hs)
        b.alpha = 0
        b.setScale(0.6)
        fx.addChild(b)
        b.run(SKAction.sequence([SKAction.group([SKAction.fadeIn(withDuration: 0.08), SKAction.scale(to: 1, duration: 0.1)]),
                                 SKAction.rotate(toAngle: -2.3, duration: 0.18),
                                 SKAction.wait(forDuration: 0.25), SKAction.fadeOut(withDuration: 0.2), SKAction.removeFromParent()]))
        // cascata d'acqua
        for k in 0..<14 {
            let dr = Art.circle(CGFloat.random(in: 2...4), fill: UIColor(red: 0.5, green: 0.85, blue: 1, alpha: 0.9))
            dr.position = CGPoint(x: p.x + 6 + CGFloat.random(in: -6...6), y: p.y + 56)
            dr.zPosition = 89
            dr.alpha = 0
            fx.addChild(dr)
            let fall = SKAction.moveBy(x: CGFloat.random(in: -8...8), y: -54, duration: 0.16)
            fall.timingMode = .easeIn
            dr.run(SKAction.sequence([SKAction.wait(forDuration: 0.17 + Double(k) * 0.012), SKAction.fadeIn(withDuration: 0), fall, SKAction.removeFromParent()]))
        }
    }

    /// Cresta d'onda con la schiuma che attraversa l'area
    func waveCrestFX(at p: CGPoint, width: CGFloat, height: CGFloat, up: Bool) {
        let dir: CGFloat = up ? 1 : -1
        let w = min(width, W)
        let crest = SKNode()
        crest.position = CGPoint(x: p.x, y: p.y - dir * height / 2)
        crest.zPosition = 71
        let body = CGMutablePath()
        let n = max(4, Int(w / 22))
        body.move(to: CGPoint(x: -w / 2, y: -dir * 16))
        body.addLine(to: CGPoint(x: -w / 2, y: 0))
        for i in 0..<n {
            let x0 = -w / 2 + CGFloat(i) * w / CGFloat(n)
            let x1 = x0 + w / CGFloat(n)
            body.addQuadCurve(to: CGPoint(x: x1, y: 0), control: CGPoint(x: (x0 + x1) / 2 + dir * 4, y: dir * 10))
        }
        body.addLine(to: CGPoint(x: w / 2, y: -dir * 16))
        body.closeSubpath()
        let bs = SKShapeNode(path: body)
        bs.fillColor = UIColor(red: 0.2, green: 0.6, blue: 0.95, alpha: 0.75)
        bs.strokeColor = .white
        bs.lineWidth = 3
        crest.addChild(bs)
        for _ in 0..<Int(w / 12) {
            let f = Art.circle(CGFloat.random(in: 1.5...3), fill: .white)
            f.position = CGPoint(x: CGFloat.random(in: -w / 2...w / 2), y: dir * CGFloat.random(in: 2...9))
            crest.addChild(f)
        }
        crest.alpha = 0
        fx.addChild(crest)
        let go = SKAction.moveBy(x: 0, y: dir * height, duration: 0.38)
        go.timingMode = .easeOut
        crest.run(SKAction.sequence([SKAction.fadeIn(withDuration: 0.06), go, SKAction.fadeOut(withDuration: 0.2), SKAction.removeFromParent()]))
    }

    /// Pozzanghera che si allarga e svanisce sotto chi è stato bagnato
    func puddle(at p: CGPoint, size: CGFloat) {
        let pd = SKShapeNode(ellipseOf: CGSize(width: 22 * size, height: 8 * size))
        pd.fillColor = UIColor(red: 0.35, green: 0.7, blue: 1, alpha: 0.45)
        pd.strokeColor = UIColor(red: 0.75, green: 0.93, blue: 1, alpha: 0.7)
        pd.lineWidth = 1
        pd.position = CGPoint(x: p.x, y: p.y - 6)
        pd.zPosition = 7
        pd.setScale(0.3)
        fx.addChild(pd)
        pd.run(SKAction.sequence([SKAction.scale(to: 1, duration: 0.15), SKAction.wait(forDuration: 0.4), SKAction.fadeOut(withDuration: 0.5), SKAction.removeFromParent()]))
    }

    func separate() {
        let movers = entities.filter { !$0.dead && !$0.isStructure }
        let structures = entities.filter { !$0.dead && $0.isStructure && $0.id != "medusa" && $0.id != "riccio" }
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
        if e.ignoresWater || !illegalRiver(np) { e.pos = np }
    }

    func cleanup(dt: CGFloat) {
        for e in entities {
            if e.dead {
                if e.isTower { towerDestroyed(e) }
                if let dd = e.def?.deathDmg, dd > 0 {
                    splashDamage(center: e.pos, radius: 60, amount: dd, team: e.team, hitsAir: false, except: nil, source: e.sourceId)
                    shake(5)
                }
                if e.beh == "pedalo", let crab = Cards.live("granchi") {
                    var two = crab
                    two.count = 2
                    spawn(two, team: e.team, at: e.pos, deployDelay: 0.3)
                }
                puff(at: e.pos, count: e.isTower ? 16 : 7)
                e.barBg.isHidden = true
                e.hpFill.isHidden = true
                if e.isStructure {
                    e.node.run(SKAction.sequence([
                        SKAction.group([SKAction.scale(to: 1.35, duration: 0.18), SKAction.fadeOut(withDuration: 0.18)]),
                        SKAction.removeFromParent()]))
                } else {
                    // KO: lampo bianco, salta all'indietro girando e svanisce
                    if let sp = Art.sprite(of: e.art) {
                        sp.removeAllActions()
                        sp.run(SKAction.colorize(with: .white, colorBlendFactor: 0.9, duration: 0.03))
                    }
                    let back: CGFloat = e.team == 0 ? -1 : 1
                    let side: CGFloat = CGFloat.random(in: -1...1)
                    let hop = SKAction.sequence([SKAction.moveBy(x: side * 6, y: back * 6 + 12, duration: 0.14), SKAction.moveBy(x: side * 4, y: -10, duration: 0.14)])
                    e.node.run(SKAction.sequence([
                        SKAction.group([hop, SKAction.rotate(byAngle: side >= 0 ? -1.2 : 1.2, duration: 0.28),
                                        SKAction.sequence([SKAction.wait(forDuration: 0.12), SKAction.fadeOut(withDuration: 0.16)]),
                                        SKAction.scale(to: 0.8, duration: 0.28)]),
                        SKAction.removeFromParent()]))
                    starBurst(at: CGPoint(x: e.pos.x, y: e.pos.y + e.radius), color: UIColor(red: 1, green: 0.95, blue: 0.6, alpha: 1), n: 5, size: 1.1)
                    if !e.flying { ghost(at: e.pos) }
                }
            } else {
                // affondo d'attacco: avanti veloce, ritorno morbido
                var off = CGPoint.zero
                if e.lungeT > 0 {
                    e.lungeT = max(0, e.lungeT - dt)
                    let elapsed = e.lungeDuration - e.lungeT
                    let t = elapsed <= e.windup ? elapsed / max(0.001, e.windup) : e.lungeT / e.recoveryDuration
                    let prof = t * t * (3 - 2 * t)
                    off = CGPoint(x: e.lungeDir.x * prof, y: e.lungeDir.y * prof)
                }
                if e.recoilTime > 0 {
                    e.recoilTime = max(0, e.recoilTime - dt)
                    let phase = (0.27 - e.recoilTime) / 0.27
                    let recoil = min(1, phase / 0.20) * pow(1 - phase, 1.6)
                    off.x += e.recoilVector.x * recoil
                    off.y += e.recoilVector.y * recoil
                }
                e.node.position = CGPoint(x: e.pos.x + off.x, y: e.pos.y + off.y)
                if e.isTower { updateTowerDamage(e) } else { groundShadow(e); updateTrail(e) }
                e.node.zPosition = e.flying ? 50 : 10 + (H - e.pos.y) * 0.01
                let ratio = max(0, e.hp / e.maxHp)
                e.hpFill.size = CGSize(width: e.barWidth * ratio, height: 4)
                if e.isTower {
                    if let hl = e.node.childNode(withName: "hpLabel") as? SKLabelNode {
                        hl.text = "\(Int(ceil(e.hp)))"
                        (hl.children.first as? SKLabelNode)?.text = hl.text
                    }
                } else {
                    e.hpFill.color = ratio > 0.5 ? teamColors[e.team] : (ratio > 0.25 ? UIColor(red: 1, green: 0.8, blue: 0.2, alpha: 1) : UIColor(red: 1, green: 0.3, blue: 0.25, alpha: 1))
                }
                // camminata: leggero dondolio
                if let gait = e.gait, let sp = Art.sprite(of: e.art) {
                    updateLidoPose(e, sprite: sp, gait: gait, dt: dt)
                } else if let art = e.art, !e.isStructure, e.def != nil {
                    let sp = Art.sprite(of: art)
                    // gira il personaggio verso dove cammina, con una transizione morbida
                    if let sp = sp, sp.action(forKey: "spawn") == nil {
                        // larghezza sempre 1 (o -1 se guarda a sinistra): la rotazione passa per lo zero senza fermarcisi
                        let target = e.facing >= 0 ? 1.0 : -1.0
                        let step = CGFloat(min(1, dt * 12)) * 2
                        if abs(target - sp.xScale) <= step { sp.xScale = CGFloat(target) }
                        else { sp.xScale += target > Double(sp.xScale) ? step : -step }
                    }
                    if e.moving {
                        e.walk += dt * 9
                        if e.walkFrames.isEmpty && e.dirFrames.isEmpty, let sp = sp, sp.action(forKey: "atk") == nil, sp.action(forKey: "spawn") == nil {
                            sp.yScale = 1 + 0.04 * CGFloat(abs(sin(e.walk)))
                        }
                        if !e.dirFrames.isEmpty, let sp = sp {
                            if sp.action(forKey: "atk") == nil && (sp.action(forKey: "walk") == nil || e.animDir != e.dir) {
                                sp.removeAction(forKey: "walk")
                                e.animDir = e.dir
                                if let fr = e.dirFrames[e.dir] {
                                    // un passo completo dura circa 0,45 s ogni 4 fotogrammi, più fluido con 8 o 16
                                    let step = fr.count <= 4 ? 0.11 : (fr.count <= 8 ? 0.075 : 0.055)
                                    sp.run(SKAction.repeatForever(SKAction.animate(with: fr, timePerFrame: step, resize: false, restore: false)), withKey: "walk")
                                }
                            }
                            art.zRotation += (sin(e.walk) * 0.03 - art.zRotation) * min(1, dt * 10)
                            art.position = CGPoint(x: 0, y: art.position.y + (abs(sin(e.walk)) * 0.8 - art.position.y) * min(1, dt * 12))
                        } else if !e.walkFrames.isEmpty, let sp = sp {
                            if sp.action(forKey: "walk") == nil {
                                sp.run(SKAction.repeatForever(SKAction.animate(with: e.walkFrames, timePerFrame: 0.11, resize: false, restore: false)), withKey: "walk")
                            }
                            art.zRotation += (sin(e.walk) * 0.04 - art.zRotation) * min(1, dt * 10)
                            art.position = CGPoint(x: 0, y: art.position.y + (abs(sin(e.walk)) * 1.2 - art.position.y) * min(1, dt * 12))
                        } else {
                            art.zRotation += (sin(e.walk) * 0.12 - art.zRotation) * min(1, dt * 12)
                            art.position = CGPoint(x: 0, y: art.position.y + (abs(sin(e.walk)) * 2.2 - art.position.y) * min(1, dt * 14))
                        }
                    } else {
                        if let sp = sp, sp.action(forKey: "walk") != nil {
                            sp.removeAction(forKey: "walk")
                            e.animDir = ""
                            if sp.action(forKey: "atk") == nil {
                                if let idle = e.dirFrames[e.dir]?.first { sp.texture = idle }
                                else if let base = e.baseTexture { sp.texture = base }
                            }
                        }
                        art.zRotation += (0 - art.zRotation) * min(1, dt * 10)
                        art.position = CGPoint(x: 0, y: art.position.y * max(0, 1 - dt * 10))
                        // respiro da fermi per le illustrazioni singole
                        if e.walkFrames.isEmpty && e.dirFrames.isEmpty, let sp = sp, sp.action(forKey: "atk") == nil, sp.action(forKey: "spawn") == nil {
                            e.walk += dt * 3
                            sp.yScale = 1 + 0.025 * CGFloat(sin(e.walk))
                        }
                    }
                }
            }
        }
        entities.removeAll { $0.dead }
        layOutUnitBars()
    }

    private func layOutUnitBars() {
        var occupied: [CGRect] = []
        for e in entities where !e.isTower && !e.barBg.isHidden {
            let pos = e.node.position
            let w = e.barWidth + 4
            var rect = CGRect(x: pos.x - w / 2, y: pos.y + e.restBarY - 3, width: w, height: 7)
            while let other = occupied.first(where: { $0.intersects(rect) }) {
                rect.origin.y = other.maxY + 1
            }
            occupied.append(rect)
            e.barBg.position.y = rect.midY - pos.y
            e.hpFill.position.y = e.barBg.position.y
        }
    }

    func towerDestroyed(_ t: Entity) {
        let winner = 1 - t.team
        Sfx.play("boom", on: self, minGap: 0.2)
        collapseFX(t)
        if t.isKing || overtime { startSlowMo(0.9) }
        shake(t.isKing ? 9 : 6)
        let wreck = Art.brokenUmbrella(radius: t.radius)
        wreck.position = t.pos
        wreck.zPosition = 6
        world.addChild(wreck)
        flyCrown(from: t.pos, team: winner)
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        for k in 0..<10 {
            let plank = SKSpriteNode(color: UIColor(red: 0.6, green: 0.42, blue: 0.24, alpha: 1), size: CGSize(width: CGFloat.random(in: 6...12), height: 3))
            plank.position = CGPoint(x: t.pos.x, y: t.pos.y + 20)
            plank.zPosition = 72
            fx.addChild(plank)
            let a = CGFloat(k) / 10 * .pi * 2
            let jump = SKAction.moveBy(x: cos(a) * CGFloat.random(in: 25...50), y: sin(a) * 20 + 30, duration: 0.35)
            jump.timingMode = .easeOut
            let fall = SKAction.moveBy(x: cos(a) * 8, y: -40, duration: 0.35)
            fall.timingMode = .easeIn
            plank.run(SKAction.sequence([SKAction.group([SKAction.sequence([jump, fall]), SKAction.rotate(byAngle: CGFloat.random(in: -8...8), duration: 0.7)]),
                                         SKAction.fadeOut(withDuration: 0.6), SKAction.removeFromParent()]))
        }
        for k in 0..<8 {
            let smoke = Art.circle(CGFloat.random(in: 10...18), fill: UIColor(white: 0.55, alpha: 0.55))
            smoke.position = CGPoint(x: t.pos.x + CGFloat.random(in: -15...15), y: t.pos.y + 10)
            smoke.zPosition = 73
            smoke.setScale(0.3)
            fx.addChild(smoke)
            smoke.run(SKAction.sequence([SKAction.wait(forDuration: Double(k) * 0.12),
                                         SKAction.group([SKAction.moveBy(x: CGFloat.random(in: -10...20), y: 60, duration: 1.6),
                                                         SKAction.scale(to: 1.6, duration: 1.6), SKAction.fadeOut(withDuration: 1.6)]),
                                         SKAction.removeFromParent()]))
        }
        if t.isKing {
            crowns[winner] = 3
            pendingEnd = true
            return
        }
        crowns[winner] = min(3, crowns[winner] + 1)
        flash(winner == 0 ? "Ombrellone abbattuto!" : "Hai perso un ombrellone!")
        for k in entities where k.team == t.team && k.isKing { k.active = true }
        if t.team == 0 {
            if t.pos.x < W / 2 { lostLeft = true } else { lostRight = true }
        }
        if overtime { pendingEnd = true }
    }

    // MARK: - Effetti

    func puff(at p: CGPoint, count: Int) {
        for _ in 0..<count {
            let s = Art.circle(CGFloat.random(in: 2...4.5), fill: UIColor(red: 0.96, green: 0.86, blue: 0.62, alpha: 0.95))
            s.position = p
            s.zPosition = 70
            fx.addChild(s)
            let a = CGFloat.random(in: 0...(2 * .pi))
            let r = CGFloat.random(in: 10...(count > 10 ? 46 : 24))
            s.run(SKAction.sequence([
                SKAction.group([SKAction.moveBy(x: cos(a) * r, y: sin(a) * r, duration: 0.4), SKAction.fadeOut(withDuration: 0.45),
                                SKAction.scale(to: 0.4, duration: 0.45)]),
                SKAction.removeFromParent()
            ]))
        }
    }

    func spark(at p: CGPoint, color: UIColor) {
        for k in 0..<4 {
            let l = SKShapeNode(rectOf: CGSize(width: 2, height: 7), cornerRadius: 1)
            l.fillColor = color
            l.strokeColor = .clear
            l.position = p
            l.zPosition = 75
            let a = CGFloat(k) * .pi / 2 + CGFloat.random(in: -0.4...0.4)
            l.zRotation = a - .pi / 2
            fx.addChild(l)
            l.run(SKAction.sequence([SKAction.group([SKAction.moveBy(x: cos(a) * 9, y: sin(a) * 9, duration: 0.15), SKAction.fadeOut(withDuration: 0.18)]), SKAction.removeFromParent()]))
        }
    }

    func dustRing(at p: CGPoint, radius: CGFloat) {
        let ring = SKShapeNode(ellipseOf: CGSize(width: radius * 2.4, height: radius * 1.2))
        ring.fillColor = .clear
        ring.strokeColor = UIColor(red: 0.95, green: 0.85, blue: 0.62, alpha: 0.9)
        ring.lineWidth = 3
        ring.position = CGPoint(x: p.x, y: p.y - radius * 0.7)
        ring.zPosition = 8
        fx.addChild(ring)
        ring.run(SKAction.sequence([SKAction.group([SKAction.scale(to: 1.8, duration: 0.3), SKAction.fadeOut(withDuration: 0.3)]),
                                    SKAction.removeFromParent()]))
        puff(at: CGPoint(x: p.x, y: p.y - radius * 0.6), count: 4)
    }

    func ghost(at p: CGPoint) {
        let g = Art.circle(6, fill: UIColor(white: 1, alpha: 0.7))
        g.position = p
        g.zPosition = 71
        fx.addChild(g)
        g.run(SKAction.sequence([SKAction.group([SKAction.moveBy(x: 0, y: 26, duration: 0.6), SKAction.fadeOut(withDuration: 0.6),
                                                 SKAction.scale(to: 1.8, duration: 0.6)]), SKAction.removeFromParent()]))
    }

    func flyCrown(from p: CGPoint, team: Int) {
        let c = SKSpriteNode(texture: Sprites.crown(team: team))
        c.size = CGSize(width: 30, height: 24)
        c.position = p
        c.zPosition = 97
        addChild(c)
        let target = CGPoint(x: team == 0 ? 40 : 130, y: H - 16)
        let up = SKAction.group([SKAction.moveBy(x: 0, y: 40, duration: 0.35), SKAction.scale(to: 2.2, duration: 0.35)])
        up.timingMode = .easeOut
        let go = SKAction.group([SKAction.move(to: target, duration: 0.5), SKAction.scale(to: 0.8, duration: 0.5)])
        go.timingMode = .easeIn
        c.run(SKAction.sequence([up, SKAction.wait(forDuration: 0.25), go, SKAction.run { [weak self] in
            self?.scoreLabel.run(SKAction.sequence([SKAction.scale(to: 1.3, duration: 0.1), SKAction.scale(to: 1, duration: 0.15)]))
        }, SKAction.removeFromParent()]))
    }

    func confetti() {
        let cols = [UIColor(red: 1, green: 0.4, blue: 0.35, alpha: 1), UIColor(red: 1, green: 0.85, blue: 0.25, alpha: 1),
                    UIColor(red: 0.2, green: 0.7, blue: 1, alpha: 1), UIColor(red: 0.3, green: 0.85, blue: 0.45, alpha: 1),
                    UIColor(red: 1, green: 0.5, blue: 0.8, alpha: 1)]
        for k in 0..<70 {
            let piece = SKSpriteNode(color: cols[k % cols.count], size: CGSize(width: 6, height: 10))
            piece.position = CGPoint(x: CGFloat.random(in: 0...W), y: H + CGFloat.random(in: 0...200))
            piece.zPosition = 150
            piece.zRotation = CGFloat.random(in: 0...3)
            addChild(piece)
            let dur = Double.random(in: 2.2...3.6)
            piece.run(SKAction.sequence([SKAction.group([
                SKAction.moveBy(x: CGFloat.random(in: -60...60), y: -(H + 260), duration: dur),
                SKAction.rotate(byAngle: CGFloat.random(in: -10...10), duration: dur)]), SKAction.removeFromParent()]))
        }
    }

    func floatText(_ text: String, at p: CGPoint, color: UIColor) {
        let l = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        l.text = text
        l.fontSize = 11
        l.fontColor = color
        l.position = p
        l.zPosition = 85
        let sh = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        sh.text = text
        sh.fontSize = 11
        sh.fontColor = UIColor(white: 0, alpha: 0.6)
        sh.position = CGPoint(x: 1, y: -1)
        sh.zPosition = -1
        l.addChild(sh)
        fx.addChild(l)
        l.run(SKAction.sequence([SKAction.group([SKAction.moveBy(x: 0, y: 18, duration: 0.6), SKAction.fadeOut(withDuration: 0.6)]),
                                 SKAction.removeFromParent()]))
    }

    func shake(_ amount: CGFloat) {
        stage.removeAction(forKey: "shake")
        var seq: [SKAction] = []
        for i in 0..<6 {
            let k = amount * CGFloat(6 - i) / 6
            seq.append(SKAction.move(to: CGPoint(x: CGFloat.random(in: -k...k), y: CGFloat.random(in: -k...k)), duration: 0.035))
        }
        seq.append(SKAction.move(to: .zero, duration: 0.04))
        stage.run(SKAction.sequence(seq), withKey: "shake")
    }

    func updateUI() {
        let w = 270 * elixir[0] / 10
        elixirFill.size = CGSize(width: max(w, 0.1), height: 14)
        if let crop = shimmerNode, let m = crop.maskNode as? SKSpriteNode { m.size = elixirFill.size }
        elixirLabel.text = "\(Int(elixir[0]))"
        let secs = max(0, Int(ceil(timeLeft)))
        timeLabel.text = (overtime ? "SUPPL. " : "") + String(format: "%d:%02d", secs / 60, secs % 60)
        timeLabel.fontColor = (overtime || timeLeft < 60) ? UIColor(red: 1, green: 0.8, blue: 0.3, alpha: 1) : .white
        if timeLeft <= 10 && countdown <= 0 {
            timeLabel.fontColor = UIColor(red: 1, green: 0.35, blue: 0.3, alpha: 1)
            timeLabel.setScale(1 + 0.15 * abs(sin(timeLeft * .pi)))
        } else {
            timeLabel.setScale(1)
        }
        elixirFill.color = elixir[0] >= 10 ? UIColor(red: 1, green: 0.55, blue: 0.8, alpha: 1) : UIColor(red: 1, green: 0.35, blue: 0.65, alpha: 1)
        scoreLabel.text = GameScene.aehtraDeck != nil ? "TU  vs  AEHTRA" : "TU  vs  BOT"
        updateHeroButton()
        for team in 0..<2 {
            for k in 0..<3 {
                let on = k < crowns[team]
                if let c = ui.childNode(withName: "crown-\(team)-\(k)") {
                    if on && c.alpha < 1 {
                        c.alpha = 1
                        c.run(SKAction.sequence([SKAction.scale(to: 1.6, duration: 0.12), SKAction.scale(to: 1.0, duration: 0.15)]))
                    } else if !on {
                        c.alpha = 0.25
                    }
                }
            }
        }
        for (i, slot) in cardSlots.enumerated() where i < hands[0].count {
            slot.alpha = elixir[0] >= CGFloat(hands[0][i].cost) ? 1.0 : 0.8
        }
        updateElixirExtras()
    }

    func flash(_ text: String) {
        // messaggio su più righe dentro un riquadro scuro che lo contiene tutto: leggibile anche sulla sabbia chiara
        let n = SKNode()
        n.position = CGPoint(x: W / 2, y: riverY + 52)
        n.zPosition = 90
        let l = SKLabelNode(fontNamed: "AvenirNext-Bold")
        l.text = text
        l.fontSize = 13
        l.fontColor = .white
        l.numberOfLines = 0
        l.preferredMaxLayoutWidth = 290
        l.horizontalAlignmentMode = .center
        l.verticalAlignmentMode = .center
        let size = CGSize(width: min(330, l.frame.width + 28), height: l.frame.height + 18)
        let bg = SKShapeNode(rectOf: size, cornerRadius: 14)
        bg.fillColor = UIColor(red: 0.16, green: 0.10, blue: 0.07, alpha: 0.88)
        bg.strokeColor = UIColor(white: 1, alpha: 0.85)
        bg.lineWidth = 1.5
        n.addChild(bg)
        n.addChild(l)
        n.setScale(0.6)
        addChild(n)
        n.run(SKAction.sequence([SKAction.scale(to: 1, duration: 0.15), SKAction.wait(forDuration: 2.6),
                                 SKAction.fadeOut(withDuration: 0.4), SKAction.removeFromParent()]))
    }

    // MARK: - Bot

    func botThink() {
        if let h = heroEntity(team: 1), let ab = Heroes.abilities[h.id], elixir[1] >= CGFloat(ab.cost),
           entities.contains(where: { $0.team == 0 && !$0.dead && dist($0.pos, h.pos) < 70 }) {
            useHeroAbility(team: 1)
            return
        }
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
            if near.count >= 3 { pick = find(["anguria", "onda", "pallone", "secchiata", "maremoto", "tromba", "temporale", "granita", "barbecue", "polpo", "pallavolista", "cuoco", "scimmia", "bagnino"]) }
            if pick == nil && th.flying { pick = find(["scimmia", "pistola", "gelataio", "bagnina", "cavalluccio", "fotografo", "pellicano", "pescatore", "zanzare", "aquilone", "sirena", "gabbiani", "castello"]) }
            if pick == nil && th.maxHp > 500 { pick = find(["granchi", "stelle", "vongole", "zanzare", "medusa", "riccio", "fenicottero", "granita", "squalo", "bodybuilder", "castello", "bagnino", "gabbiani", "fuochi"]) }
            if pick == nil { pick = hand.firstIndex(where: { afford($0) && !$0.isSpell && !$0.isBuilding }) }
            if pick == nil { pick = find(["paguro", "foca", "tartaruga", "bagnino", "ciclista", "racchettoni", "fotografo", "scimmia", "pistola", "pescatore", "sub", "animatore", "granchi", "gabbiani", "castello", "medusa", "fenicottero", "barbecue"]) }
            guard let i = pick else { return }
            let c = hand[i]
            var p: CGPoint
            if c.isSpell {
                p = th.pos
            } else if c.behavior == "medusa" || c.behavior == "riccio" || c.behavior == "fenicottero" || c.behavior == "barbecue" {
                p = CGPoint(x: th.pos.x, y: th.pos.y + 35)
            } else if c.isBuilding {
                p = CGPoint(x: W / 2 + (th.pos.x < W / 2 ? -40 : 40), y: 600)
            } else {
                p = CGPoint(x: th.pos.x + CGFloat.random(in: -20...20), y: th.pos.y + 50)
            }
            play(team: 1, index: i, at: clampBot(p, c))
            return
        }

        if let hurt = entities.first(where: { $0.team == 1 && $0.isTower && !$0.dead && $0.hp < $0.maxHp * 0.6 }), let i = find(["crema"]) {
            play(team: 1, index: i, at: hurt.pos)
            return
        }
        if elixir[1] >= 7, let i = find(["carretto", "cabina", "dj", "faro"]), Int.random(in: 0..<3) == 0 {
            play(team: 1, index: i, at: CGPoint(x: W / 2 + CGFloat.random(in: -50...50), y: 600))
            return
        }
        if elixir[1] >= 5, let i = find(["retata", "fuochi"]), Int.random(in: 0..<4) == 0 {
            let targets = entities.filter { $0.team == 0 && $0.isTower && !$0.dead }
            if let t = targets.min(by: { $0.hp < $1.hp }) {
                play(team: 1, index: i, at: CGPoint(x: t.pos.x, y: t.pos.y + 30))
                return
            }
        }

        let pushAt = 9.3 - CGFloat(botProfile.aggression) * 2.2
        if elixir[1] >= pushAt || (elixir[1] >= 6 && Int.random(in: 0..<5) == 0) {
            let order = ["orca", "capitano", "pirata", "aragosta", "re", "balena", "granchione", "polpo", "pellicano", "tartaruga", "bagnanti", "nonna", "bodybuilder", "pedalo", "squalo", "delfino", "moto", "surfista", "sirena", "bagnino", "aquilone", "animatore", "pallavolista", "pescatore", "racchettoni", "gabbiani", "granchi", "scimmia"].shuffled()
            guard let i = find(order) else { return }
            let c = hand[i]
            let towers = entities.filter { $0.team == 0 && $0.isTower && !$0.isKing && !$0.dead }
            var laneX: CGFloat = Int.random(in: 0..<10) < 7 ? (botProfile.attackLeft ? bridgeXs[0] : bridgeXs[1]) : (Bool.random() ? bridgeXs[0] : bridgeXs[1])
            if let soft = towers.min(by: { $0.hp < $1.hp }), soft.hp < soft.maxHp * 0.8 {
                laneX = soft.pos.x < W / 2 ? bridgeXs[0] : bridgeXs[1]
            }
            let slowTank = c.behavior == "nonna" || c.behavior == "re" || c.behavior == "balena"
            let y: CGFloat = slowTank ? H - 70 : riverY + 70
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
        if p.y <= riverY - max(20, riverHalf + 2) { return true }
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
            let r = SKSpriteNode(color: UIColor(white: 1, alpha: 0.2), size: CGSize(width: W, height: h))
            r.position = CGPoint(x: W / 2, y: arenaBottom + h / 2)
            z.addChild(r)
            for left in [true, false] {
                let laneDown = !entities.contains { $0.team == 1 && $0.isTower && !$0.isKing && !$0.dead && ($0.pos.x < W / 2) == left }
                if laneDown {
                    let pocket = SKSpriteNode(color: UIColor(white: 1, alpha: 0.2), size: CGSize(width: W / 2, height: 140))
                    pocket.position = CGPoint(x: left ? W / 4 : W * 0.75, y: riverY + 50)
                    z.addChild(pocket)
                }
            }
        }
        z.alpha = 0
        z.run(SKAction.fadeIn(withDuration: 0.15))
        world.addChild(z)
        zone = z
    }

    func spellRadius(_ id: String) -> CGFloat {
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

    func tappedName(at p: CGPoint) -> String? {
        for n in nodes(at: p) {
            if let name = n.name, name.hasPrefix("btn") || name.hasPrefix("deck:") || name.hasPrefix("emo:") { return name }
        }
        return nil
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let p = touch.location(in: self)
        if let trial = lifeguardTrial { trial.command(at: p, in: self); return }
        if let trial = bridgeTrial { trial.command(at: p, in: self); return }
        if phase != .playing {
            guard let name = tappedName(at: p) else { return }
            switch name {
            case "btnPlay":
                let game = GameScene(size: size)
                game.scaleMode = scaleMode
                game.backgroundColor = backgroundColor
                view?.presentScene(game, transition: SKTransition.fade(withDuration: 0.5))
            case "btnMenu":
                let menu = MenuScene(size: size)
                menu.scaleMode = scaleMode
                view?.presentScene(menu, transition: SKTransition.doorsCloseHorizontal(withDuration: 0.6))
            default:
                break
            }
            return
        }
        if let name = tappedName(at: p) {
            switch name {
            case "btnSurrender": showSurrender(); return
            case "btnYesSurrender":
                confirmPanel?.removeFromParent()
                confirmPanel = nil
                isPaused = false
                crowns[1] = 3
                surrendered = true
                pendingEnd = true
                return
            case "btnNoSurrender":
                confirmPanel?.removeFromParent()
                confirmPanel = nil
                isPaused = false
                return
            case "btnEmote": toggleEmotes(); return
            case "btnHero": useHeroAbility(team: 0); return
            default:
                if name.hasPrefix("emo:") {
                    showEmote(String(name.dropFirst(4)), team: 0)
                    emotePanel?.removeFromParent()
                    emotePanel = nil
                    if Int.random(in: 0..<2) == 0 {
                        let replies = ["😂", "👍", "😡", "😭", "😎"]
                        run(SKAction.sequence([SKAction.wait(forDuration: 1.2), SKAction.run { [weak self] in
                            self?.showEmote(replies.randomElement()!, team: 1)
                        }]))
                    }
                    return
                }
            }
        }
        if confirmPanel != nil { return }
        if countdown > 0 { return }
        if let i = cardIndex(at: p) {
            pressStart = p
            removeAction(forKey: "longpress")
            run(SKAction.sequence([SKAction.wait(forDuration: 0.45), SKAction.run { [weak self] in
                guard let self = self, self.selected == i, i < self.hands[0].count, self.ghost?.isHidden ?? true else { return }
                self.showStats(Levels.apply(Balance.adjusted(self.hands[0][i]), level: Levels.level(self.hands[0][i].id)))
            }]), withKey: "longpress")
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
            if !c.isSpell && c.range > 30 || c.isSpell {
                let rad: CGFloat = c.isSpell ? spellRadius(c.behavior) : c.range + c.radius
                let ring = SKShapeNode(circleOfRadius: rad)
                ring.strokeColor = UIColor(white: 1, alpha: 0.8)
                ring.lineWidth = 1.5
                ring.fillColor = UIColor(white: 1, alpha: 0.08)
                g.addChild(ring)
                rangeRing = ring
            }
            showZone(for: c)
            refreshHand()
        } else if let i = selected, p.y >= arenaBottom {
            tryDeploy(i, at: p)
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard phase == .playing, let touch = touches.first, let i = selected, let g = ghost, i < hands[0].count else { return }
        let p = touch.location(in: self)
        if dist(p, pressStart) > 12 {
            removeAction(forKey: "longpress")
            hideStats()
        }
        g.position = CGPoint(x: p.x, y: p.y + 24)
        g.isHidden = p.y < arenaBottom
        g.alpha = validDeploy(hands[0][i], g.position) ? 0.7 : 0.25
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        removeAction(forKey: "longpress")
        hideStats()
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

    func showSurrender() {
        guard confirmPanel == nil, phase == .playing else { return }
        let o = SKNode()
        o.zPosition = 130
        let dim = SKSpriteNode(color: UIColor(white: 0, alpha: 0.5), size: CGSize(width: W, height: H))
        dim.position = CGPoint(x: W / 2, y: H / 2)
        o.addChild(dim)
        let panel = SKShapeNode(rectOf: CGSize(width: 280, height: 190), cornerRadius: 20)
        panel.fillColor = UIColor(red: 0.05, green: 0.27, blue: 0.34, alpha: 0.98)
        panel.strokeColor = UIColor(red: 0.97, green: 0.87, blue: 0.64, alpha: 1)
        panel.lineWidth = 3
        panel.position = CGPoint(x: W / 2, y: H / 2)
        o.addChild(panel)
        let t = outlinedLabel("Vuoi arrenderti?", size: 22, fill: .white, thickness: 1.8)
        t.position = CGPoint(x: W / 2, y: H / 2 + 55)
        o.addChild(t)
        let sub = SKLabelNode(fontNamed: "AvenirNext-Medium")
        sub.text = "La partita conterà come sconfitta."
        sub.fontSize = 13
        sub.position = CGPoint(x: W / 2, y: H / 2 + 22)
        o.addChild(sub)
        let yes = chunkyButton("MI ARRENDO", name: "btnYesSurrender", color: UIColor(red: 0.85, green: 0.3, blue: 0.3, alpha: 1), size: CGSize(width: 120, height: 44), fontSize: 14)
        yes.position = CGPoint(x: W / 2 - 66, y: H / 2 - 40)
        o.addChild(yes)
        let no = chunkyButton("CONTINUA", name: "btnNoSurrender", color: UIColor(red: 0.2, green: 0.75, blue: 0.4, alpha: 1), size: CGSize(width: 120, height: 44), fontSize: 14)
        no.position = CGPoint(x: W / 2 + 66, y: H / 2 - 40)
        o.addChild(no)
        addChild(o)
        confirmPanel = o
        isPaused = true
    }

    func toggleEmotes() {
        if let p = emotePanel {
            p.removeFromParent()
            emotePanel = nil
            return
        }
        let o = SKNode()
        o.zPosition = 110
        let emos = ["😂", "👍", "😡", "😭", "😎", "🔥"]
        for (k, e) in emos.enumerated() {
            let b = SKShapeNode(circleOfRadius: 19)
            b.fillColor = UIColor(white: 1, alpha: 0.95)
            b.strokeColor = UIColor(red: 0.05, green: 0.27, blue: 0.34, alpha: 1)
            b.lineWidth = 2
            b.position = CGPoint(x: W - 24 - CGFloat(k % 3) * 44, y: arenaBottom + 70 + CGFloat(k / 3) * 44)
            b.name = "emo:" + e
            let l = SKLabelNode(text: e)
            l.fontSize = 20
            l.verticalAlignmentMode = .center
            l.name = "emo:" + e
            b.addChild(l)
            b.setScale(0.2)
            b.run(SKAction.sequence([SKAction.wait(forDuration: Double(k) * 0.03), SKAction.scale(to: 1, duration: 0.12)]))
            o.addChild(b)
        }
        ui.addChild(o)
        emotePanel = o
    }

    func showEmote(_ e: String, team: Int) {
        let bubble = SKNode()
        bubble.position = team == 0 ? CGPoint(x: 115, y: 200) : CGPoint(x: 245, y: 720)
        bubble.zPosition = 115
        let bg = SKShapeNode(rectOf: CGSize(width: 54, height: 46), cornerRadius: 14)
        bg.fillColor = .white
        bg.strokeColor = teamColors[team]
        bg.lineWidth = 2.5
        bubble.addChild(bg)
        let l = SKLabelNode(text: e)
        l.fontSize = 28
        l.verticalAlignmentMode = .center
        bubble.addChild(l)
        bubble.setScale(0.2)
        addChild(bubble)
        bubble.run(SKAction.sequence([SKAction.scale(to: 1.15, duration: 0.15), SKAction.scale(to: 1.0, duration: 0.08),
                                      SKAction.repeat(SKAction.sequence([SKAction.rotate(toAngle: 0.08, duration: 0.15), SKAction.rotate(toAngle: -0.08, duration: 0.15)]), count: 3),
                                      SKAction.wait(forDuration: 0.6), SKAction.fadeOut(withDuration: 0.3), SKAction.removeFromParent()]))
    }

    func heroEntity(team: Int) -> Entity? {
        return entities.first { $0.team == team && !$0.dead && !$0.abilityUsed && Heroes.abilities[$0.id] != nil && $0.stun <= 0 }
    }

    func updateHeroButton() {
        let hero = heroEntity(team: 0)
        if hero == nil {
            heroButton?.removeFromParent()
            heroButton = nil
            return
        }
        guard let h = hero, let ab = Heroes.abilities[h.id] else { return }
        if heroButton == nil {
            let b = SKNode()
            b.name = "btnHero"
            b.position = CGPoint(x: W - 52, y: arenaBottom + 74)
            b.zPosition = 5
            let ring = SKShapeNode(circleOfRadius: 26)
            ring.fillColor = UIColor(red: 1, green: 0.8, blue: 0.2, alpha: 0.95)
            ring.strokeColor = .white
            ring.lineWidth = 3
            ring.glowWidth = 3
            ring.name = "btnHero"
            b.addChild(ring)
            if let d = h.def {
                let art = SKSpriteNode(texture: Sprites.unit(d))
                art.size = CGSize(width: 40, height: 40)
                art.name = "btnHero"
                b.addChild(art)
            }
            let cost = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            cost.text = "\(ab.cost)"
            cost.fontSize = 13
            cost.fontColor = .white
            cost.position = CGPoint(x: -20, y: 14)
            cost.name = "btnHero"
            b.addChild(cost)
            let nm = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            nm.text = ab.name
            nm.fontSize = 9
            nm.position = CGPoint(x: 0, y: -40)
            nm.name = "btnHero"
            b.addChild(nm)
            b.run(SKAction.repeatForever(SKAction.sequence([SKAction.scale(to: 1.08, duration: 0.5), SKAction.scale(to: 1, duration: 0.5)])))
            ui.addChild(b)
            heroButton = b
        }
        heroButton?.alpha = elixir[0] >= CGFloat(ab.cost) ? 1 : 0.5
    }

    func useHeroAbility(team: Int) {
        guard let h = heroEntity(team: team), let ab = Heroes.abilities[h.id], elixir[team] >= CGFloat(ab.cost) else { return }
        elixir[team] -= CGFloat(ab.cost)
        h.abilityUsed = true
        banner(ab.name.uppercased(), color: team == 0 ? UIColor(red: 1, green: 0.85, blue: 0.25, alpha: 1) : teamColors[1], hold: 0.4)
        let aura = Art.circle(70, fill: UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 0.3), stroke: .white, width: 2)
        aura.position = h.pos
        aura.zPosition = 67
        aura.setScale(0.2)
        fx.addChild(aura)
        aura.run(SKAction.sequence([SKAction.group([SKAction.scale(to: 1, duration: 0.25), SKAction.fadeOut(withDuration: 0.5)]), SKAction.removeFromParent()]))
        switch h.id {
        case "bagnino":
            for e in entities where e.team != team && !e.dead && dist(e.pos, h.pos) < 70 { e.stun = max(e.stun, 1.5) }
            floatText("FIIIIII!", at: CGPoint(x: h.pos.x, y: h.pos.y + 24), color: .white)
        case "nonna":
            for e in entities where e.team != team && !e.dead && dist(e.pos, h.pos) < 60 + e.radius {
                applyDamage(e, e.isTower ? 80 : 180, source: "nonna")
                if !e.isStructure {
                    let dx = e.pos.x - h.pos.x, dy = e.pos.y - h.pos.y
                    let d = max(hypot(dx, dy), 0.01)
                    let np = CGPoint(x: e.pos.x + dx / d * 35, y: e.pos.y + dy / d * 35)
                    if e.ignoresWater || !illegalRiver(np) { e.pos = np }
                }
            }
            shake(3)
        case "squalo":
            h.frenzy = 5
        case "sirena":
            for e in entities where e.team == team && !e.dead && dist(e.pos, h.pos) < 80 + e.radius {
                e.hp = min(e.maxHp, e.hp + (e.isTower ? 200 : 400))
            }
        case "re":
            if let b = Cards.live("bagnino") {
                spawn(b, team: team, at: CGPoint(x: h.pos.x - 18, y: h.pos.y), deployDelay: 0.2)
                spawn(b, team: team, at: CGPoint(x: h.pos.x + 18, y: h.pos.y), deployDelay: 0.2)
            }
        default: break
        }
        if team == 0 {
            heroButton?.removeFromParent()
            heroButton = nil
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }
    }

    func hideStats() {
        statsPanel?.removeFromParent()
        statsPanel = nil
    }

    func showStats(_ c: CardDef) {
        hideStats()
        let o = cardStatsPanel(c)
        o.zPosition = 120
        o.position = CGPoint(x: W / 2, y: arenaBottom + 120)
        addChild(o)
        statsPanel = o
        UISelectionFeedbackGenerator().selectionChanged()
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
        // festa di vittoria: le truppe rimaste della squadra vincente saltano
        let celebrate = crowns[0] == crowns[1] ? -1 : (crowns[0] > crowns[1] ? 0 : 1)
        for e in entities where !e.dead && !e.isStructure && e.team == celebrate {
            guard let art = e.art else { continue }
            art.removeAllActions()
            let hop = SKAction.sequence([SKAction.moveBy(x: 0, y: 9, duration: 0.16), SKAction.moveBy(x: 0, y: -9, duration: 0.14),
                                         SKAction.wait(forDuration: Double.random(in: 0.05...0.3))])
            art.run(SKAction.repeatForever(hop))
            if let sp = Art.sprite(of: art) {
                sp.removeAllActions()
                sp.warpGeometry = nil
                if e.gait != nil { sp.texture = e.baseTexture }
                if let idle = e.dirFrames["front"]?.first { sp.texture = idle }
                sp.run(SKAction.repeatForever(SKAction.sequence([SKAction.rotate(toAngle: 0.12, duration: 0.15), SKAction.rotate(toAngle: -0.12, duration: 0.3), SKAction.rotate(toAngle: 0, duration: 0.15)])))
            }
        }
        let tips = coachTips().map { "• " + $0 }.joined(separator: "\n")
        var delta = 0
        if crowns[0] > crowns[1] {
            delta = 30
            Profile.wins += 1
            confetti()
        } else if crowns[0] < crowns[1] {
            delta = -20
            Profile.losses += 1
        }
        let before = Profile.trophies
        Profile.trophies = before + delta
        let winnerTeam: Int? = crowns[0] > crowns[1] ? 0 : (crowns[1] > crowns[0] ? 1 : nil)
        Style.record(left: laneL, right: laneR, attack: attackPlays, defense: defensePlays, surrendered: surrendered,
                     seconds: Double(overtime ? 180 + (60 - timeLeft) : 180 - timeLeft), firstDeploy: max(0, firstDeploy))
        Chronicle.bestTrophies = Chronicle.bestTrophies
        BotBrain.askAehtra()
        Missions.report(MatchReport(won: winnerTeam == 0, towers: crowns[0], deployed: deployedCount, spells: spellCount, plays: matchPlays[0]))
        let coinsWin = winnerTeam == 0 ? 20 : 5
        Missions.coins += coinsWin
        var prizeText = ""
        // copie a ogni partita (di più se vinci), più il baule se c'è un posto libero
        let prize = Levels.reward(won: winnerTeam == 0, deck: Profile.deck)
        prizeText = "\n\nCarte vinte: " + prize.map { "+\($0.n) \(Cards.byId($0.id)?.name ?? $0.id)" }.joined(separator: ", ")
        if winnerTeam == 0, let ct = Chests.award() {
            prizeText += "\nE un baule: \(Chests.types[ct].icon) \(Chests.types[ct].name)!"
        }
        prizeText += spiceEndGame(winnerTeam: winnerTeam)
        let ups = Levels.autoUpgrade()
        if !ups.isEmpty { prizeText += "\n⬆ Salite di livello: " + Levels.upgradeText(ups) }
        let myLv = matchPlays[0].keys.map { CGFloat(Levels.level($0)) }
        let avgLv = myLv.isEmpty ? CGFloat(botLevel) : myLv.reduce(0, +) / CGFloat(myLv.count)
        let gap = avgLv - CGFloat(botLevel)
        let changes = Balance.record(plays: matchPlays, dealt: matchDealt, taken: matchTaken, winner: winnerTeam, levelGap: [0: gap, 1: -gap])
        if winnerTeam == 0 { Sfx.play("win", on: self) } else if winnerTeam == 1 { Sfx.play("lose", on: self) }
        if winnerTeam == 0 { UINotificationFeedbackGenerator().notificationOccurred(.success) }
        else if winnerTeam == 1 { UINotificationFeedbackGenerator().notificationOccurred(.error) }
        let balanceText = changes.isEmpty ? "" : "\n\nBilanciatore IA:\n" + changes.prefix(3).map { "• " + $0 }.joined(separator: "\n")
        let trophyText = (delta == 0 ? "Trofei invariati" : (delta > 0 ? "+\(delta) trofei" : "\(delta) trofei")) + " · +\(coinsWin) 🐚"
        // archivio della partita per Aehtra (impara dal gioco)
        Aehtra.archive([
            "esito": winnerTeam == 0 ? "vittoria" : (winnerTeam == 1 ? "sconfitta" : "pareggio"),
            "corone": crowns, "contro": GameScene.aehtraDeck != nil ? "aehtra" : "bot",
            "modalita": GameScene.doubleMode ? "doppio" : "classica",
            "mazzo": Profile.deck, "carte_giocate": matchPlays[0], "carte_avversario": matchPlays[1],
            "danni_subiti_da": damageBy.mapValues { Int($0) }, "ghiaccioli_sprecati_secondi": Int(leak),
            "trofei": Profile.trophies
        ])
        let aehtraOn = Aehtra.online
        showOverlay(title: title,
                    subtitle: "Corone \(crowns[0]) – \(crowns[1])  ·  \(trophyText)",
                    body: (aehtraOn ? "✦ Aehtra sta analizzando la partita…\n\nIntanto il coach dice:\n" : "Il coach dice:\n") + tips + balanceText + prizeText,
                    buttons: [("RIVINCITA", "btnPlay", UIColor(red: 1, green: 0.36, blue: 0.31, alpha: 1)),
                              ("MENU", "btnMenu", UIColor(red: 0.10, green: 0.62, blue: 0.80, alpha: 1))])
        endFlourish(won: winnerTeam.map { $0 == 0 }, myCrowns: crowns[0])
        if aehtraOn {
            let dati: [String: Any] = [
                "risultato": title, "corone_tu": crowns[0], "corone_avversario": crowns[1],
                "mazzo": Profile.deck.compactMap { Cards.byId($0)?.name },
                "carte_giocate": matchPlays[0].map { "\(Cards.byId($0.key)?.name ?? $0.key) x\($0.value)" },
                "carte_avversario": matchPlays[1].map { "\(Cards.byId($0.key)?.name ?? $0.key) x\($0.value)" },
                "danni_alle_tue_torri_da": damageBy.map { "\(Cards.byId($0.key)?.name ?? $0.key): \(Int($0.value))" },
                "secondi_con_ghiaccioli_pieni": Int(leak)
            ]
            Aehtra.ask("coach", dati: dati) { [weak self] j in
                guard let self = self, let body = self.overlayBody else { return }
                if let list = j?["consigli"] as? [String], !list.isEmpty {
                    body.text = "✦ Aehtra dice:\n" + list.prefix(3).map { "• " + String($0.prefix(140)) }.joined(separator: "\n") + balanceText
                } else {
                    body.text = "Il coach dice:\n" + tips + balanceText
                }
                body.alpha = 0
                body.run(SKAction.fadeIn(withDuration: 0.3))
            }
            Aehtra.proposeBalance { notes in
                guard !notes.isEmpty else { return }
                self.flash("Aehtra ha ribilanciato \(notes.count) carte")
            }
        }
    }

    func coachTips() -> [String] {
        var tips: [String] = []
        if leak > 6 {
            tips.append("Sei rimasto a 10 ghiaccioli per \(Int(leak)) secondi: circa \(Int(leak / 2.8)) ghiaccioli sprecati. Gioca prima che la barra sia piena.")
        }
        let advice: [String: String] = [
            "nonna": "Contro la Nonna usa i Granchi o una Medusa: tanti colpi battono un tank lento.",
            "surfista": "Il Surfista punta solo gli edifici: un Castello di sabbia al centro lo devia.",
            "gabbiani": "I Gabbiani volano: rispondi con la Scimmia o con un Castello.",
            "granchi": "Contro i Granchi l'Onda o il Pallone li spazzano via.",
            "bagnino": "Il Bagnino stordisce al primo colpo: fermalo con i Granchi.",
            "scimmia": "La Scimmia ha pochi punti vita: i Gabbiani la raggiungono in fretta.",
            "onda": "L'Onda fa poco danno alle torri: non ammassare le truppe.",
            "castello": "Il Castello si sgretola da solo in 30 secondi: a volte basta aspettare.",
            "pallone": "Il Pallone colpisce solo 3 bersagli: dividi le truppe.",
            "animatore": "L'Animatore velocizza gli alleati: eliminalo per primo.",
            "pedalo": "Il Pedalò arriva dal mare: tieni una difesa vicino ai lettini.",
            "medusa": "Le Meduse sono quasi invisibili: manda prima un'unità sacrificabile.",
            "carretto": "Il carretto dei Gelati dà ghiaccioli al bot: distruggilo presto.",
            "squalo": "Lo Squalo nuota ovunque: Granchi e Medusa lo fermano bene.",
            "temporale": "Il Temporale colpisce un'area grande: non tenere tutto vicino.",
            "re": "Il Re del Lido chiama Bagnini: attaccalo con tanti colpi rapidi.",
            "fenicottero": "Il Fenicottero è solo un'esca: ignoralo con truppe che puntano agli edifici.",
            "pescatore": "Il Pescatore colpisce da lontano: mandagli contro Gabbiani o Surfista.",
            "moto": "La Moto d'acqua è velocissima: tieni un Castello o una Medusa pronti.",
            "crema": "Il bot cura le torri con la Crema: concentra i danni su un solo ombrellone.",
            "tromba": "La Tromba d'aria raggruppa le truppe: entra da più direzioni.",
            "polpo": "Il Polpo colpisce tutti attorno: usa truppe a distanza come la Scimmia.",
            "paguro": "Il Paguro costa poco ma resiste: non sprecare carte costose contro di lui.",
            "pistola": "La Pistola d'acqua ha pochi punti vita: un Pallone la elimina.",
            "zanzare": "Le Zanzare cadono con un colpo ad area: Pallone, Secchiata o Pallavolista.",
            "secchiata": "La Secchiata stordisce poco: rischiera subito dopo.",
            "racchettoni": "I Racchettoni sono due: un colpo ad area li ferma entrambi.",
            "vongole": "Le Vongole sono tante e fragili: usa danni ad area.",
            "pallavolista": "La Pallavolista colpisce ad area: non ammassare truppe piccole.",
            "cabina": "La Cabina sforna Bagnini: distruggila con i Fuochi o con truppe da edificio.",
            "aquilone": "L'Aquilone vola: serve chi colpisce in aria, come la Scimmia.",
            "bodybuilder": "Il Bodybuilder è lento: le Zanzare o i Granchi lo logorano.",
            "cuoco": "Il Grigliatore colpisce ad area: usa truppe singole e resistenti.",
            "sub": "Il Sub arriva dall'acqua: tieni la Scimmia vicino agli ombrelloni.",
            "barbecue": "Il Barbecue brucia a terra ma non in aria: usa i Gabbiani.",
            "granita": "La Granita congela: tieni ghiaccioli per dopo.",
            "fuochi": "I Fuochi fanno danni enormi in poco spazio: tieni le truppe sparse.",
            "delfino": "Il Delfino punta gli edifici: una Medusa o un Fenicottero lo fermano.",
            "retata": "La Retata lancia Granchi vicino alle torri: tieni un Pallone pronto.",
            "sirena": "La Sirena cura i compagni: eliminala per prima.",
            "balena": "Quando cade, la Balena colpisce tutti attorno: allontanati prima.",
            "dj": "Il DJ potenzia gli alleati: distruggilo prima che arrivino le truppe.",
            "anguria": "L'Anguria respinge le truppe piccole: schiera più indietro.",
            "bagnanti": "I Bagnanti arrivano dall'acqua: un colpo ad area li ferma.",
            "tartaruga": "La Tartaruga è lenta: ignorala e attacca l'altra corsia.",
            "riccio": "I Ricci sono nascosti: manda avanti un'unità economica.",
            "pellicano": "Il Pellicano vola ed è resistente: usa più truppe anti-aeree.",
            "fotografo": "Il Fotografo stordisce col flash: attaccalo con truppe veloci.",
            "granchione": "Il Granchio gigante colpisce ad area: usa truppe singole resistenti.",
            "cocktail": "Il Cocktail velocizza il bot: rispondi subito, non aspettare.",
            "faro": "Il Faro tira lontanissimo: attaccalo con incantesimi o truppe resistenti.",
            "maremoto": "Il Maremoto prende tutta la larghezza: non ammassare le truppe.",
            "stelle": "Le Stelle marine sono quattro e fragili: un colpo ad area le spazza.",
            "foca": "La Foca nuota ovunque: tieni una difesa vicino ai lettini.",
            "ciclista": "Il Ciclista è velocissimo ma fragile: Granchi o Bagnino lo fermano.",
            "bagnina": "La Bagnina rallenta le tue truppe: attaccala con unità resistenti.",
            "gelataio": "Il Gelataio congela per un attimo: non contare troppo sui colpi lenti.",
            "cavalluccio": "Il Cavalluccio colpisce da lontano: i Gabbiani lo raggiungono in fretta.",
            "aragosta": "L'Aragosta colpisce ad area: usa truppe singole e resistenti.",
            "pirata": "Il Pirata fa danni ad area: non ammassare truppe piccole davanti a lui.",
            "capitano": "Il Capitano spara da lontano ad area: avvicinati con truppe veloci.",
            "orca": "L'Orca punta solo le torri: Medusa, Granchi e Fenicottero la rallentano."
        ]
        if let worst = damageBy.max(by: { $0.value < $1.value }), let def = Cards.byId(worst.key), let a = advice[worst.key] {
            tips.append("La carta che ti ha fatto più danni è \(def.name). " + a)
        }
        let tanks = ["nonna", "bagnino", "re", "tartaruga", "granchione", "pellicano", "pedalo", "squalo", "polpo", "moto", "bodybuilder", "balena", "delfino", "paguro"].reduce(0) { $0 + (played[$1] ?? 0) }
        if tanks == 0 {
            tips.append("Non hai giocato tank: metti un'unità resistente davanti e la Scimmia dietro.")
        }
        if lostLeft != lostRight {
            tips.append("Hai perso il lettino \(lostLeft ? "sinistro" : "destro"): tieni 3 ghiaccioli per difendere quella corsia.")
        }
        if tips.isEmpty {
            tips.append("Ottima partita! Spingi su una corsia subito dopo che il bot ha speso molti ghiaccioli.")
        }
        return Array(tips.prefix(3))
    }
}

/// Etichetta del livello sulla carta
func levelBadge(_ level: Int, at p: CGPoint) -> SKNode {
    let n = SKNode()
    n.position = p
    n.zPosition = 4
    let bg = SKShapeNode(rectOf: CGSize(width: 26, height: 15), cornerRadius: 7)
    bg.fillColor = level >= 10 ? UIColor(red: 1, green: 0.72, blue: 0.1, alpha: 1) : UIColor(red: 0.12, green: 0.2, blue: 0.45, alpha: 0.95)
    bg.strokeColor = UIColor(white: 1, alpha: 0.85)
    bg.lineWidth = 1.2
    n.addChild(bg)
    let l = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    l.text = level >= 10 ? "MAX" : "Liv\(level)"
    l.fontSize = 8.5
    l.fontColor = .white
    l.verticalAlignmentMode = .center
    n.addChild(l)
    return n
}
