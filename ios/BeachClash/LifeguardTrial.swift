import SpriteKit

/// Un Bagnino e un bersaglio. Movimento, pose e impatto passano dallo stesso
/// GameScene della partita, senza avviare bot, timer, mazzi o progressione.
final class LifeguardTrial {
    private(set) var fighter: Entity?
    private(set) var target: Entity?
    private(set) var hits = 0
    private(set) var halfSpeed = false
    private var destination: CGPoint?
    private var aiming = false
    private var preparation: CGFloat = 0
    private let counter = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    private let marker = SKShapeNode(ellipseOf: CGSize(width: 23, height: 11))
    private var speedLabel: SKLabelNode?
    private let readyTime: CGFloat = 0.30

    private func button(_ title: String, _ key: String, _ x: CGFloat, _ y: CGFloat, _ width: CGFloat,
                        in scene: GameScene) -> SKLabelNode {
        let button = SKShapeNode(rectOf: CGSize(width: width, height: 43), cornerRadius: 13)
        button.fillColor = UIColor(red: 0.06, green: 0.20, blue: 0.22, alpha: 0.96)
        button.strokeColor = UIColor(white: 1, alpha: 0.25)
        button.position = CGPoint(x: x, y: y)
        button.name = key
        scene.ui.addChild(button)
        let label = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        label.fontSize = 14
        label.text = title
        label.verticalAlignmentMode = .center
        label.name = key
        button.addChild(label)
        return label
    }

    func start(in game: GameScene) {
        let field = SKSpriteNode(texture: Sprites.external("guard_training_sand"), size: game.size)
        field.position = CGPoint(x: W / 2, y: H / 2)
        game.arena.addChild(field)
        game.ui.zPosition = 100
        _ = button("‹ Home", "btnTrialHome", 53, 713, 82, in: game)
        let heading = outlinedLabel("Prova Bagnino", size: 23, fill: .white, thickness: 1.5)
        heading.position = CGPoint(x: 235, y: 712)
        game.ui.addChild(heading)
        let controls = SKSpriteNode(color: UIColor(red: 0.04, green: 0.14, blue: 0.17, alpha: 0.97),
                                    size: CGSize(width: W, height: 121))
        controls.position = CGPoint(x: W / 2, y: 60)
        controls.zPosition = -1
        game.ui.addChild(controls)
        let hint = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        hint.fontSize = 13
        hint.text = "Tocca la sabbia per muoverti o la boa per colpire."
        hint.position = CGPoint(x: W / 2, y: 91)
        game.ui.addChild(hint)
        _ = button("Ricomincia", "btnTrialReset", 70, 52, 116, in: game)
        speedLabel = button("Velocità 1×", "btnTrialSpeed", 196, 52, 120, in: game)
        counter.fontSize = 14
        counter.verticalAlignmentMode = .center
        counter.position = CGPoint(x: 307, y: 52)
        game.ui.addChild(counter)
        marker.fillColor = UIColor.white.withAlphaComponent(0.20)
        marker.strokeColor = UIColor(red: 0.07, green: 0.39, blue: 0.40, alpha: 0.75)
        marker.lineWidth = 2
        marker.zPosition = 2
        game.arena.addChild(marker)
        game.phase = .playing
        reset(in: game)
    }

    func reset(in game: GameScene) {
        game.world.removeAllChildren()
        game.entities.removeAll()
        game.fx.removeAllChildren()
        game.arena.children.filter { $0 !== marker && $0.zPosition > 0 }.forEach { $0.removeFromParent() }
        destination = nil
        aiming = false
        preparation = 0
        marker.isHidden = true
        hits = 0
        counter.text = "Colpi 0"
        guard var card = Cards.byId("bagnino") else { return }
        // Ingrandimento uniforme per osservare appoggi e rotazione delle spalle.
        let zoom: CGFloat = 1.95
        card.radius *= zoom
        card.range *= zoom
        card.speed *= zoom
        game.spawn(card, team: 0, at: CGPoint(x: 96, y: 355), deployDelay: 0.15)
        fighter = game.entities.first
        fighter?.dir = "front"
        let dummy = Entity(team: 1, pos: CGPoint(x: 261, y: 451), hp: 10000, radius: 20,
                           isTower: false, isKing: false, def: nil, dmg: 0, rate: 0, range: 0)
        let body = SKNode()
        let prop = SKSpriteNode(texture: Sprites.external("guard_training_buoy"), size: CGSize(width: 88, height: 104))
        prop.anchorPoint = CGPoint(x: 0.5, y: 0.12)
        prop.name = "sprite"
        body.addChild(prop)
        let shadow = SKShapeNode(ellipseOf: CGSize(width: 44, height: 10))
        shadow.fillColor = UIColor(white: 0, alpha: 0.2)
        shadow.strokeColor = .clear
        shadow.zPosition = -1
        body.addChild(shadow)
        dummy.art = body
        dummy.node.addChild(body)
        game.add(dummy)
        target = dummy
    }

    func command(at point: CGPoint, in game: GameScene) {
        switch game.tappedName(at: point) {
        case "btnTrialHome":
            let menu = MenuScene(size: game.size)
            menu.scaleMode = game.scaleMode
            game.view?.presentScene(menu, transition: .fade(withDuration: 0.25))
            return
        case "btnTrialReset": reset(in: game); return
        case "btnTrialSpeed":
            halfSpeed.toggle()
            game.stage.speed = halfSpeed ? 0.5 : 1
            speedLabel?.text = halfSpeed ? "Velocità ½×" : "Velocità 1×"
            return
        default: break
        }
        guard point.y > 122 && point.y < 680, let target = target else { return }
        let delta = CGPoint(x: point.x - target.pos.x, y: point.y - target.pos.y)
        aiming = abs(delta.x) <= 42 && delta.y >= -15 && delta.y <= 92
        preparation = 0
        let p = aiming ? target.pos : CGPoint(x: min(W - 25, max(25, point.x)), y: min(630, max(145, point.y)))
        destination = p
        marker.position = p
        marker.isHidden = aiming
    }

    func update(in game: GameScene, dt: CGFloat) {
        guard let fighter = fighter, let target = target else { return }
        fighter.moving = false
        fighter.meleePreparation = 0
        if let goal = destination, fighter.strikeTime < 0 {
            let distance = dist(fighter.pos, goal)
            let reach = aiming ? (fighter.range + fighter.radius + target.radius) : 0
            let remaining = max(0, distance - reach)
            if remaining > 0.5 {
                let fraction = remaining / max(0.001, distance)
                let stop = CGPoint(x: fighter.pos.x + (goal.x - fighter.pos.x) * fraction,
                                   y: fighter.pos.y + (goal.y - fighter.pos.y) * fraction)
                game.move(fighter, toward: stop, speed: fighter.def?.speed ?? 80, dt: dt)
                fighter.moving = true
            } else if aiming {
                game.faceTarget(fighter, target)
                preparation += dt
                fighter.meleePreparation = min(1, preparation / readyTime)
                if preparation >= readyTime {
                    game.attack(fighter, target)
                    target.hp = target.maxHp
                    hits += 1
                    counter.text = "Colpi \(hits)"
                    aiming = false
                    destination = nil
                }
            } else {
                destination = nil
                marker.isHidden = true
            }
        }
        game.cleanup(dt: dt)
    }
}
