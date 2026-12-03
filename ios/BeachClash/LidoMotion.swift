import SpriteKit

/// Misure in punti arena; la tavola conserva i margini trasparenti di ogni figura.
struct BattleFigure: Decodable {
    let canvas: CGFloat
    let height: CGFloat
    let measure: CGFloat

    static let all: [String: BattleFigure] = {
        guard let url = Bundle.main.url(forResource: "BattleFigures", withExtension: "plist"),
              let data = try? Data(contentsOf: url) else { return [:] }
        return (try? PropertyListDecoder().decode([String: BattleFigure].self, from: data)) ?? [:]
    }()
}

final class LidoClip {
    let walk: [SKTexture]
    let strike: [SKTexture]
    let recovery: [SKTexture]
    let rest: SKTexture
    // Più truppe della stessa carta riusano anche le tavole espulse dalla cache ma ancora in scena.
    private static let inUse = NSMapTable<NSString, LidoClip>.strongToWeakObjects()
    private static let cacheLock = NSLock()
    private static let cache: NSCache<NSString, LidoClip> = {
        let c = NSCache<NSString, LidoClip>()
        c.totalCostLimit = 32 * 1024 * 1024
        return c
    }()

    static func load(_ id: String, back: Bool = false) -> LidoClip? {
        return load(id, view: back ? "back" : "front")
    }

    static func load(_ id: String, view: String) -> LidoClip? {
        let name = "motion_" + view + "_" + id
        cacheLock.lock()
        defer { cacheLock.unlock() }
        let key = name as NSString
        if let clip = cache.object(forKey: key) ?? inUse.object(forKey: key) { return clip }
        guard let path = Bundle.main.path(forResource: name, ofType: "webp"),
              let image = UIImage(contentsOfFile: path) else { return nil }
        let clip = LidoClip(texture: SKTexture(image: image))
        inUse.setObject(clip, forKey: key)
        cache.setObject(clip, forKey: key, cost: Int(image.size.width * image.size.height) * 4)
        return clip
    }

    private init(texture: SKTexture) {
        let frames: [SKTexture] = (0..<56).map { i in
            let rect = CGRect(x: CGFloat(i % 8) / 8, y: CGFloat(6 - i / 8) / 7,
                              width: 1.0 / 8, height: 1.0 / 7)
            let frame = SKTexture(rect: rect, in: texture)
            frame.filteringMode = .linear
            return frame
        }
        walk = Array(frames[..<32])
        strike = Array(frames[32..<48])
        recovery = Array(frames[48..<55])
        rest = frames[55]
    }
}

enum LidoGait: Int {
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

private enum SunProjection {
    // La luce resta fissa quando il personaggio cambia lato.
    static let grids = [-1, 1].map { sign in
        let source: [SIMD2<Float>] = [SIMD2(0, 0), SIMD2(1, 0), SIMD2(0, 1), SIMD2(1, 1)]
        let skew = Float(sign) * 0.26
        let end: [SIMD2<Float>] = [SIMD2(0, 0), SIMD2(1, 0), SIMD2(skew, 1), SIMD2(1 + skew, 1)]
        return SKWarpGeometryGrid(columns: 1, rows: 1, sourcePositions: source, destinationPositions: end)
    }
}

extension GameScene {
    func updateLidoPose(_ e: Entity, sprite: SKSpriteNode, gait: LidoGait, dt: CGFloat) {
        let articulated = e.leftSideClip != nil
        let sideClip = e.facing < 0 ? (e.leftSideClip ?? e.sideClip) : e.sideClip
        let directional = e.dir == "side" ? sideClip : (e.dir == "back" ? e.backClip : nil)
        guard let clip = directional ?? e.frontClip else { return }
        if !e.moving { e.travelSpeed = 0 }
        let dx = e.pos.x - e.posePosition.x
        let distance = hypot(dx, e.pos.y - e.posePosition.y)
        e.posePosition = e.pos
        let travel = e.moving ? min(distance, dt * 160) : 0
        let smoothing = 1 - exp(-dt * 16)
        e.strideWeight += ((travel > 0.001 ? 1 : 0) - e.strideWeight) * smoothing
        let lateralSpeed = e.moving && dt > 0 ? dx / dt : 0
        let targetLean = -0.07 * max(-1, min(1, lateralSpeed / 65))
        e.travelLean += (targetLean - e.travelLean) * smoothing
        e.walk += travel * 2 * .pi / max(7, e.radius * gait.stride * e.strideScale)
        if travel == 0 && (gait == .step || gait == .scuttle || gait == .glide) {
            // Completa l'appoggio quando la squadra si arresta davanti a un bersaglio.
            let planted = (e.walk / .pi).rounded() * .pi
            e.walk += (planted - e.walk) * smoothing
        }
        e.breathPhase += dt * (gait == .flight ? 6.8 : 2.4)
        guard sprite.action(forKey: "spawn") == nil else { return }

        // Il corpo si stringe e si riapre sul piede di perno.
        e.turnBlend += (e.facing - e.turnBlend) * (1 - exp(-dt * 14))
        let pivot: CGFloat = articulated ? 0 : 1 - abs(e.turnBlend)
        sprite.xScale = articulated ? 1 : (e.turnBlend < 0 ? -1 : 1) * (1 - 0.24 * pivot)

        var warp: SKWarpGeometryGrid?
        var lateral: CGFloat = 0
        var lift: CGFloat = 0
        var lean: CGFloat = 0
        let frame: SKTexture
        if e.strikeTime >= 0 {
            e.strikeTime += dt
            let recovery = e.recoveryDuration
            let pose = e.gesture.pose(time: e.strikeTime, contact: e.windup, recovery: recovery)
            if e.contactFrame {
                frame = clip.strike[15]
                e.contactFrame = false
            } else if e.strikeTime > e.windup {
                let progress = articulated ? min(1, (e.strikeTime - e.windup) / recovery) : pose.returnFrame
                frame = clip.recovery[Int((6 * progress).rounded())]
            } else {
                let progress = articulated ? min(1, e.strikeTime / max(0.001, e.windup)) : pose.clip
                frame = clip.strike[Int((15 * progress).rounded())]
            }
            let articulation = pose.extensionAmount - 0.84 * pose.load
            if gait != .stationary && !articulated {
                warp = GestureRig.grid(gesture: e.gesture, amount: articulation,
                    side: e.dir == "side", alternate: e.alternateHand)
            }
            if !articulated {
                lean = -e.gesture.stroke.spine * articulation * e.facing
                lift = e.gesture.stroke.height * pose.extensionAmount - 0.10 * pose.load
            }
            if e.strikeTime >= e.windup + recovery { e.strikeTime = -1 }
        } else if gait == .stationary || gait == .flight || gait == .swim || e.strideWeight > 0.08 {
            // Le ali battono e le pinne remano anche mentre l'unità si mantiene sul posto.
            let cruise = gait == .stationary ? 2.0 : (gait == .flight ? 8.0 : (gait == .swim ? 2.7 : 0))
            e.walk += dt * cruise * (1 - e.strideWeight)
            let phase = e.walk / (2 * .pi)
            let cycle = phase - floor(phase)
            let stride = sin(e.walk)
            let doubleStep = sin(2 * e.walk)
            var filmPhase = cycle
            switch gait {
            case .step where articulated: break // Appoggi, bacino e spalle sono già animati nella tavola 3D.
            case .step:
                // Piede piantato, passaggio del bacino e trasferimento sull'altra gamba.
                let weight = e.strideWeight
                let mass = e.visualMass
                filmPhase -= (0.035 + mass * 0.025) * doubleStep
                lateral = stride * e.radius * (0.055 + mass * 0.08) * weight
                lift = (1 - cos(2 * e.walk)) * (0.055 + 0.07 * (1 - mass)) * weight
                lean = -stride * (0.027 + 0.035 * mass) * weight
            case .scuttle:
                filmPhase -= 0.055 * doubleStep
                lateral = e.radius * 0.13 * stride * e.strideWeight
                lean = doubleStep * 0.046 * e.strideWeight
                lift = 0.038 * abs(stride) * e.strideWeight
            case .flight:
                filmPhase -= 0.075 * stride
                lift = 0.21 * cos(e.walk - 0.42)
                lean = 0.055 * stride
            case .swim:
                let breaching = e.beh == "delfino" || e.beh == "orca"
                lean = (breaching ? 0.12 : 0.065) * stride
                lift = (breaching ? 0.19 : 0.05) * cos(e.walk - 0.5)
            case .glide:
                switch e.beh {
                case "ciclista", "pedalo":
                    lateral = e.radius * 0.055 * stride * e.strideWeight
                    lean = -0.07 * stride * e.strideWeight
                    lift = 0.045 * abs(stride) * e.strideWeight
                case "surfista", "kitesurf", "windsurf":
                    lean = 0.10 * stride * e.strideWeight
                    lift = 0.09 * cos(e.walk - 0.4) * e.strideWeight
                default:
                    lean = 0.035 * stride * e.strideWeight
                    lift = 0.025 * doubleStep * e.strideWeight
                }
            case .stationary: break
            }
            if !articulated && gait != .stationary {
                let continuous = gait == .flight || gait == .swim
                let bend = gait == .swim && e.dir == "side" ? e.turnLoad * e.facing : 0
                e.tailBend += (bend - e.tailBend) * (1 - exp(-dt * 6))
                warp = StrideRig.grid(gait: gait, cycle: filmPhase, side: e.dir == "side",
                                      weight: continuous ? 1 : e.strideWeight, turn: e.tailBend)
            }
            frame = clip.walk[min(31, Int((filmPhase - floor(filmPhase)) * 32))]
        } else {
            // Un leggero trasferimento di peso anima l'attesa senza simulare una marcia sul posto.
            let idle = (1 - cos(e.breathPhase)) * 0.5
            frame = clip.rest
            lift = 0.025 * idle
        }
        if sprite.texture !== frame { sprite.texture = frame }
        let charging = e.strikeTime >= 0 && e.strikeTime < e.windup
        let loading = charging ? sin(.pi * min(1, e.strikeTime / max(0.001, e.windup))) : 0
        let brace = (articulated ? 0 : loading) * (e.beh == "bodybuilder" ? 1.55 : 0.74)
        let bank: CGFloat = gait == .glide ? 0.16 : (gait == .swim ? 0.075 : 0.025)
        if !e.moving { e.turnLoad *= 1 - smoothing }
        lean -= bank * e.turnLoad
        if sprite.warpGeometry !== warp { sprite.warpGeometry = warp }
        lean += e.recoilVector.x * 0.016 * sin(.pi * min(1, e.recoilTime / 0.27))
        let ground: CGFloat = e.flying ? 0.5 : -0.70
        sprite.position.x = lateral
        sprite.position.y = e.radius * (ground + lift + 0.065 * pivot - 0.10 * brace)
        sprite.zRotation += (lean + e.travelLean + 0.075 * brace * e.facing - sprite.zRotation) * smoothing
        sprite.yScale = 1 - 0.045 * brace - 0.035 * pivot + 0.009 * sin(e.breathPhase) * (1 - e.strideWeight)
        if let cast = e.castShadow {
            if cast.texture !== frame { cast.texture = frame }
            let height = max(0, e.art?.position.y ?? 0)
            cast.position = CGPoint(x: (e.flying ? 7 : 1) + height * 0.18, y: -e.radius * 0.70 - height)
            cast.xScale = sprite.xScale
            cast.yScale = -0.22 * sprite.yScale
            let grid = SunProjection.grids[sprite.xScale < 0 ? 0 : 1]
            if cast.warpGeometry !== grid { cast.warpGeometry = grid }
        }
    }
}
