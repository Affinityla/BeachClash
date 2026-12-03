import SpriteKit

/// Ogni foglio contiene un ciclo di 16 pose e 8 pose dal riposo all'impatto.
/// Le entità contemporaneamente in campo condividono la stessa texture.
final class LidoClip {
    let walk: [SKTexture]
    let strike: [SKTexture]
    private static let cache: NSCache<NSString, LidoClip> = {
        let c = NSCache<NSString, LidoClip>()
        c.totalCostLimit = 32 * 1024 * 1024
        return c
    }()

    static func load(_ id: String, back: Bool = false) -> LidoClip? {
        let name = "motion_" + (back ? "back_" : "front_") + id
        if let clip = cache.object(forKey: name as NSString) { return clip }
        guard let path = Bundle.main.path(forResource: name, ofType: "webp"),
              let image = UIImage(contentsOfFile: path) else { return nil }
        let clip = LidoClip(texture: SKTexture(image: image))
        cache.setObject(clip, forKey: name as NSString, cost: 768 * 512 * 4)
        return clip
    }

    private init(texture: SKTexture) {
        let frames: [SKTexture] = (0..<24).map { i in
            let rect = CGRect(x: CGFloat(i % 6) / 6, y: CGFloat(3 - i / 6) / 4,
                              width: 1.0 / 6.0, height: 0.25)
            let frame = SKTexture(rect: rect, in: texture)
            frame.filteringMode = .linear
            return frame
        }
        walk = Array(frames[..<16])
        strike = Array(frames[16...])
    }
}

enum LidoGait {
    case step, scuttle, swim, flight, glide, stationary

    init(_ card: CardDef) {
        if card.isBuilding { self = .stationary; return }
        switch card.id {
        case "moto", "pedalo", "moto_turbo", "pedalo_corazzato", "banana_boat", "barca_capitano", "kayak", "ciclista", "surfista", "kitesurf", "windsurf", "maestra_surf", "aquilone": self = .glide
        case "polpo", "paguro", "vongole", "granchi", "granchi_veloci", "aragosta", "granchione", "stelle", "tartaruga", "tartaruga_corazzata", "polpo_gigante": self = .scuttle
        default: self = card.flying ? .flight : (card.swims ? .swim : .step)
        }
    }

    var stride: CGFloat {
        switch self {
        case .scuttle: return 1.65
        case .flight: return 2.9
        case .glide, .swim: return 3.8
        default: return 2.75
        }
    }
}

extension GameScene {
    func updateLidoPose(_ e: Entity, sprite: SKSpriteNode, gait: LidoGait, dt: CGFloat) {
        guard let clip = (e.dir == "back" ? e.backClip : nil) ?? e.frontClip else { return }
        let dx = e.pos.x - e.posePosition.x
        let distance = hypot(dx, e.pos.y - e.posePosition.y)
        e.posePosition = e.pos
        let travel = e.moving ? min(distance, dt * 160) : 0
        let smoothing = 1 - exp(-dt * 16)
        e.strideWeight += ((travel > 0.001 ? 1 : 0) - e.strideWeight) * smoothing
        let lateralSpeed = e.moving && dt > 0 ? dx / dt : 0
        let targetLean = -0.07 * max(-1, min(1, lateralSpeed / 65))
        e.travelLean += (targetLean - e.travelLean) * smoothing
        e.walk += travel * 2 * .pi / max(7, e.radius * gait.stride)
        if travel == 0 && (gait == .step || gait == .scuttle || gait == .glide) {
            // Completa l'appoggio quando la squadra si arresta davanti a un bersaglio.
            let planted = (e.walk / (2 * .pi)).rounded() * 2 * .pi
            e.walk += (planted - e.walk) * smoothing
        }
        e.breathPhase += dt * (gait == .flight ? 6.8 : 2.4)
        guard sprite.action(forKey: "spawn") == nil else { return }

        let turnWidth = sprite.xScale * e.facing < 0 ? 0.87 : abs(sprite.xScale)
        sprite.xScale = (turnWidth + (1 - turnWidth) * smoothing) * e.facing

        var lift: CGFloat = 0
        var lean: CGFloat = 0
        let frame: SKTexture
        if e.strikeTime >= 0 {
            e.strikeTime += dt
            let recovery = min(0.38, max(0.18, e.rate * 0.22))
            let progress: CGFloat
            if e.strikeTime < e.windup {
                progress = e.strikeTime / e.windup
            } else {
                progress = max(0, 1 - (e.strikeTime - e.windup) / recovery)
            }
            let eased = progress * progress * (3 - 2 * progress)
            frame = clip.strike[Int((7 * eased).rounded())]
            lean = -0.035 * eased * e.facing
            if e.strikeTime >= e.windup + recovery { e.strikeTime = -1 }
        } else if gait == .stationary || gait == .flight || gait == .swim || e.strideWeight > 0.08 {
            // Le ali battono e le pinne remano anche mentre l'unità si mantiene sul posto.
            let cruise = gait == .stationary ? 2.0 : (gait == .flight ? 8.0 : (gait == .swim ? 2.7 : 0))
            e.walk += dt * cruise * (1 - e.strideWeight)
            let phase = e.walk / (2 * .pi)
            frame = clip.walk[min(15, Int((phase - floor(phase)) * 16))]
            if gait == .flight { lift = 0.13 * cos(e.walk) }
            if gait == .step { lift = 0.09 * abs(sin(e.walk)) * e.strideWeight }
            if gait == .glide { lean = 0.045 * sin(e.walk) * e.strideWeight }
        } else {
            // Un leggero trasferimento di peso anima l'attesa senza simulare una marcia sul posto.
            let idle = (1 - cos(e.breathPhase)) * 0.5
            frame = clip.walk[Int((2 * idle).rounded())]
            lift = 0.025 * idle
        }
        if sprite.texture !== frame { sprite.texture = frame }
        let brace = e.meleePreparation
        sprite.position.y = e.radius * (0.25 + lift - 0.10 * brace)
        sprite.zRotation += (lean + e.travelLean + 0.075 * brace * e.facing - sprite.zRotation) * smoothing
        sprite.yScale = 1 - 0.06 * brace
    }
}
