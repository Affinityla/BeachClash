import SpriteKit

/// Deforma la sagoma in coordinate locali. Tutte le unità della stessa famiglia
/// condividono le pose, anche quando avanzano a velocità diverse.
enum LidoGait: CaseIterable {
    case step, scuttle, swim, flight, glide

    init(_ card: CardDef) {
        switch card.id {
        case "moto", "pedalo", "ciclista", "surfista", "kitesurf", "windsurf", "maestra_surf", "aquilone": self = .glide
        case "polpo", "paguro", "vongole", "granchi", "granchi_veloci", "aragosta", "granchione", "stelle", "tartaruga": self = .scuttle
        default: self = card.flying ? .flight : (card.swims ? .swim : .step)
        }
    }

    private static let frames = 49
    private static let poses: [Self: [SKWarpGeometryGrid]] = {
        var result: [Self: [SKWarpGeometryGrid]] = [:]
        for gait in allCases {
            result[gait] = (0..<frames).map { gait.pose(2 * Float($0) / Float(frames - 1) - 1) }
        }
        return result
    }()

    private func pose(_ wave: Float) -> SKWarpGeometryGrid {
        let grid = SKWarpGeometryGrid(columns: 4, rows: 4)
        var points: [SIMD2<Float>] = []
        for j in 0...4 {
            for i in 0...4 {
                let x = Float(i) / 4, y = Float(j) / 4
                let side = 2 * x - 1
                let feet = max(0, 1 - 2 * y)
                var dx: Float = 0, dy: Float = 0
                switch self {
                case .step:
                    dx = wave * (feet * side * 0.095 - y * 0.022)
                    dy = max(0, wave * side) * feet * 0.105
                case .scuttle:
                    dx = wave * feet * side * 0.09
                    dy = max(0, wave * side) * feet * 0.09
                case .swim:
                    dy = wave * (1 - x) * (1 - x) * 0.16
                case .flight:
                    dy = wave * side * side * 0.19
                case .glide:
                    dx = wave * y * y * 0.035
                }
                points.append(SIMD2(x + dx, y + dy))
            }
        }
        return grid.replacingByDestinationPositions(positions: points)
    }

    func apply(to sprite: SKSpriteNode, amplitude: CGFloat) {
        let normalized = (1 + max(-1, min(1, amplitude))) * 0.5
        let index = Int((normalized * CGFloat(Self.frames - 1)).rounded())
        sprite.warpGeometry = Self.poses[self]?[index]
    }
}

extension GameScene {
    func updateLidoPose(_ e: Entity, sprite: SKSpriteNode, gait: LidoGait, dt: CGFloat) {
        let distance = hypot(e.pos.x - e.posePosition.x, e.pos.y - e.posePosition.y)
        e.posePosition = e.pos
        let travel = e.moving ? min(distance, dt * 160) : 0
        let blend = 1 - exp(-dt * 14)
        let target: CGFloat = travel > 0.001 ? 1 : 0
        e.strideWeight += (target - e.strideWeight) * blend
        let stride = max(7, e.radius * (gait == .scuttle ? 1.3 : 2.2))
        e.walk += travel * 2 * .pi / stride
        e.breathPhase += dt * (gait == .flight ? 5 : 2.5)
        guard sprite.action(forKey: "spawn") == nil else { return }
        // Un cambio di direzione di tre quarti non schiaccia il corpo fino a farlo sparire.
        let width = abs(sprite.xScale)
        sprite.xScale = (sprite.xScale * e.facing < 0 ? 0.84 : width + (1 - width) * blend) * e.facing
        guard sprite.action(forKey: "atk") == nil else {
            sprite.warpGeometry = nil
            return
        }
        let wave = sin(e.walk)
        // Riduce gradualmente l'ampiezza della posa mentre il piede si ferma.
        let amplitude = wave * e.strideWeight
        gait.apply(to: sprite, amplitude: amplitude)
        let lift = gait == .step ? amplitude * amplitude : abs(amplitude) * 0.55
        let breath = sin(e.breathPhase) * (1 - e.strideWeight)
        sprite.position.y = e.radius * (0.25 + 0.12 * lift + (gait == .flight ? 0.10 : 0.018) * breath)
        sprite.zRotation = amplitude * (gait == .glide ? 0.065 : 0.025)
        sprite.yScale = 1 + 0.014 * breath
    }
}
