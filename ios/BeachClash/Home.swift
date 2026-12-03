import SpriteKit

private let seaInk = UIColor(red: 0.045, green: 0.14, blue: 0.17, alpha: 1)
private let seaPanel = UIColor(red: 0.09, green: 0.23, blue: 0.26, alpha: 1)
private let foam = UIColor(red: 1, green: 0.96, blue: 0.86, alpha: 1)
private let coral = UIColor(red: 1, green: 0.49, blue: 0.32, alpha: 1)
private let seaMist = UIColor(red: 0.66, green: 0.83, blue: 0.80, alpha: 1)

extension MenuScene {
    private func homeLabel(_ text: String, _ size: CGFloat, _ color: UIColor, bold: Bool = false) -> SKLabelNode {
        let label = SKLabelNode(fontNamed: bold ? "AvenirNext-Heavy" : "AvenirNext-DemiBold")
        label.text = text
        label.fontSize = size
        label.fontColor = color
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .left
        return label
    }

    private func homeButton(_ title: String, action: String, x: CGFloat, y: CGFloat, width: CGFloat,
                            height: CGFloat, primary: Bool = false, in parent: SKNode) {
        let button = SKShapeNode(rectOf: CGSize(width: width, height: height), cornerRadius: primary ? 15 : 10)
        button.fillColor = primary ? coral : seaPanel
        button.strokeColor = primary ? .clear : seaMist.withAlphaComponent(0.24)
        button.position = CGPoint(x: x, y: y)
        button.name = action
        let label = homeLabel(title, primary ? 22 : 13, primary ? seaInk : foam, bold: primary)
        label.horizontalAlignmentMode = .center
        label.name = action
        button.addChild(label)
        parent.addChild(button)
    }

    private func addDeckCharacterOnPier() {
        let deck = Profile.deck.compactMap { Cards.byId($0) }
        guard let card = deck.first(where: { !$0.isBuilding && !$0.isSpell }),
              let front = LidoClip.load(card.id) else { return }
        let back = LidoClip.load(card.id, back: true) ?? front
        let actor = SKNode()
        actor.name = "navDeck"
        actor.position = CGPoint(x: 251, y: 481)
        actor.zPosition = 0.1
        content.addChild(actor)
        let shade = SKShapeNode(ellipseOf: CGSize(width: 31, height: 7))
        shade.fillColor = UIColor(white: 0.06, alpha: 0.27)
        shade.strokeColor = .clear
        actor.addChild(shade)
        let body = SKSpriteNode(texture: front.walk[0])
        body.size = CGSize(width: 55, height: 55)
        body.anchorPoint.y = 0.08
        body.name = "navDeck"
        actor.addChild(body)
        let patrol = SKAction.customAction(withDuration: 6) { node, time in
            let phi = 2 * CGFloat.pi * time / 6
            let progress = (1 - cos(phi)) * 0.5
            node.position = CGPoint(x: 251 + 56 * progress, y: 481 - 13 * progress)
            let returning = time > 3
            let cycle = (returning ? 1 - progress : progress) * 2
            let frame = Int(cycle * 16) % 16
            body.texture = (returning ? back : front).walk[frame]
            body.xScale = returning ? -1 : 1
        }
        actor.run(.repeatForever(patrol))
    }

    func buildBattle() {
        let base = SKSpriteNode(color: seaInk, size: CGSize(width: W, height: H))
        base.position = CGPoint(x: W / 2, y: H / 2)
        base.zPosition = -3
        content.addChild(base)

        let title = homeLabel("Beach Clash", 32, foam, bold: true)
        title.position = CGPoint(x: 18, y: 669)
        content.addChild(title)

        let panorama = kit("home_lido", width: W)
        panorama.size = CGSize(width: W, height: 224)
        panorama.position = CGPoint(x: W / 2, y: 526)
        content.addChild(panorama)
        addDeckCharacterOnPier()
        let shade = SKSpriteNode(texture: Sprites.make("home-sea-fade", CGSize(width: 4, height: 112)) { g, size in
            if let gr = Sprites.gradient([seaInk.withAlphaComponent(0), seaInk.withAlphaComponent(0.98)], [0, 1]) {
                g.drawLinearGradient(gr, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
            }
        }, size: CGSize(width: W, height: 112))
        shade.position = CGPoint(x: W / 2, y: 470)
        content.addChild(shade)
        homeButton("Prova Bagnino  ›", action: "btnTrial", x: 83, y: 609, width: 136, height: 42, in: content)
        homeButton("Prova ponte  ›", action: "btnBridgeTrial", x: 279, y: 609, width: 130, height: 42, in: content)
        let arena = Profile.arenas[Profile.arenaIndex]
        let index = homeLabel("ARENA \(Profile.arenaIndex + 1)", 12, foam, bold: true)
        index.position = CGPoint(x: 18, y: 468)
        content.addChild(index)
        let name = homeLabel(arena.name, 24, .white, bold: true)
        name.position = CGPoint(x: 18, y: 440)
        name.setScale(min(1, 228 / max(1, name.frame.width)))
        content.addChild(name)
        let prize = TrophyRoad.claimable.count
        homeButton(prize > 0 ? "Premi · \(prize) ›" : "Trofei ›", action: "btnRoad",
                   x: 301, y: 440, width: 84, height: 42, in: content)
        homeButton("Gioca battaglia  ›", action: "btnBattle", x: 180, y: 384, width: 328, height: 56,
                   primary: true, in: content)
        homeButton(GameScene.doubleMode ? "Modalità · Doppia" : "Modalità · Classica", action: "btnModeToggle",
                   x: 96, y: 327, width: 160, height: 43, in: content)
        homeButton(Aehtra.online ? "Sfida Aehtra  ›" : "Aehtra offline", action: "btnAehtra",
                   x: 264, y: 327, width: 160, height: 43, in: content)

        homeButton("Esplora il lido  ›", action: "btnActivities", x: 96, y: 272, width: 160, height: 48, in: content)
        homeButton("Il mio mazzo  ›", action: "navDeck", x: 264, y: 272, width: 160, height: 48, in: content)
        let chests = homeLabel("I tuoi bauli", 19, foam, bold: true)
        chests.position = CGPoint(x: 17, y: 213)
        content.addChild(chests)
        buildChestSlots()
    }

    func showHomeActivities() {
        let panel = advPanel("Esplora il lido", height: 500, color: seaMist)
        let items = [
            ("Campagna · \(Campaign.progress)/\(Campaign.lidi.count)", "btnLidi"),
            ("Nemesi", "btnNemesi"), ("Giallo del lido", "btnGiallo"),
            ("Album · \(Album.stickers.count)", "btnAlbum"),
            (Meteo.name(Meteo.today), "btnMeteo"), ("Mercante", "btnMercante")
        ]
        for (i, item) in items.enumerated() {
            homeButton(item.0, action: "homeRoute-" + item.1, x: i.isMultiple(of: 2) ? 102 : 258,
                       y: 528 - CGFloat(i / 2) * 55, width: 147, height: 46, in: panel)
        }
        _ = advText(Pronostico.phrase, at: CGPoint(x: W / 2, y: 363), size: 14, in: panel)
        let stake = Pronostico.stake
        let label = Pronostico.accepted ? "Puntata attiva · \(stake) 🐚" : "Punta \(stake) 🐚 · vinci \(stake * 2)"
        homeButton(label, action: "homeRoute-btnBet", x: W / 2, y: 234, width: 290, height: 44, in: panel)
        homeButton("Chiudi", action: "homeClose", x: W / 2, y: 174, width: 124, height: 42, in: panel)
    }
}
