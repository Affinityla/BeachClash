import SpriteKit

/// La stessa arena e lo stesso combattimento della partita, con uno schieramento ripetibile.
final class BridgeTrial {
    private(set) var halfSpeed = false
    private var speedLabel: SKLabelNode?
    private var fixtures = Set<SKNode>()

    func start(in game: GameScene) {
        fixtures = Set(game.arena.children)
        game.ui.zPosition = 100
        _ = game.trialButton("‹ Home", "btnTrialHome", 53, 713, 82)
        let title = outlinedLabel("Mischia sul ponte", size: 23, fill: .white, thickness: 1.5)
        title.position = CGPoint(x: 229, y: 712)
        game.ui.addChild(title)
        let band = SKSpriteNode(color: UIColor(red: 0.04, green: 0.14, blue: 0.17, alpha: 1),
                                size: CGSize(width: W, height: arenaBottom))
        band.position = CGPoint(x: W / 2, y: arenaBottom / 2)
        band.zPosition = -1
        game.ui.addChild(band)
        _ = game.trialButton("Rigioca", "btnTrialReset", 90, 59, 130)
        speedLabel = game.trialButton("Velocità 1×", "btnTrialSpeed", 266, 59, 145)
        reset(in: game)
    }

    func reset(in game: GameScene) {
        game.world.removeAllChildren()
        game.fx.removeAllChildren()
        game.arena.children.filter { !fixtures.contains($0) }.forEach { $0.removeFromParent() }
        game.entities.removeAll()
        game.pendingActions.removeAll()
        game.stage.removeAction(forKey: "shake")
        game.stage.position = .zero
        game.phase = .playing
        for (id, team, offset, y) in [("bagnino", 0, -22, -32), ("granchi", 0, 7, -47),
                                       ("bodybuilder", 1, 15, 42)] {
            if let card = Cards.byId(id) {
                let position = CGPoint(x: bridgeXs[0] + CGFloat(offset), y: riverY + CGFloat(y))
                game.spawn(card, team: team, at: position, deployDelay: 0.20)
            }
        }
        for (i, unit) in game.entities.enumerated() {
            unit.walk = CGFloat(i) * 1.8
            unit.breathPhase = CGFloat(i) * 0.61
        }
    }

    func update(in game: GameScene, dt: CGFloat) {
        game.updateCombat(dt: halfSpeed ? dt * 0.5 : dt)
    }

    func command(at point: CGPoint, in game: GameScene) {
        switch game.tappedName(at: point) {
        case "btnTrialHome":
            let menu = MenuScene(size: game.size)
            menu.scaleMode = game.scaleMode
            game.view?.presentScene(menu, transition: .fade(withDuration: 0.2))
        case "btnTrialReset": reset(in: game)
        case "btnTrialSpeed":
            halfSpeed.toggle()
            game.stage.speed = halfSpeed ? 0.5 : 1
            speedLabel?.text = halfSpeed ? "Velocità ½×" : "Velocità 1×"
        default: break
        }
    }
}
