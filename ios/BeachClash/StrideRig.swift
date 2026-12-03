import SpriteKit

/// Movimento locale sovrapposto alle pose disegnate. Le coordinate partono dal piede.
enum StrideRig {
    private static let divisions = 8
    private static let cache: NSCache<NSNumber, SKWarpGeometryGrid> = {
        let cache = NSCache<NSNumber, SKWarpGeometryGrid>()
        cache.countLimit = 1024
        return cache
    }()

    static func grid(gait: LidoGait, cycle: CGFloat, side: Bool, weight: CGFloat,
                     turn: CGFloat) -> SKWarpGeometryGrid? {
        let strength = max(0, min(4, Int((weight * 4).rounded())))
        guard gait != .stationary, strength > 0 else { return nil }
        let phase = Int(((cycle - floor(cycle)) * 32).rounded()) % 32
        let bend = gait == .swim && side ? max(-4, min(4, Int((turn * 4).rounded()))) : 0
        let view = gait.rawValue * 2 + (side ? 1 : 0)
        let sample = (view * 32 + phase) * 5 + strength
        let key = NSNumber(value: sample * 9 + bend + 4)
        if let grid = cache.object(forKey: key) { return grid }
        let angle = 2 * CGFloat.pi * CGFloat(phase) / 32
        let amplitude = CGFloat(strength) / 4
        let swing = sin(angle)
        var source = [SIMD2<Float>](), destination = [SIMD2<Float>]()
        for row in 0...divisions {
            let y = CGFloat(row) / CGFloat(divisions)
            for col in 0...divisions {
                let x = CGFloat(col) / CGFloat(divisions)
                let flank = 2 * x - 1
                let feet = max(0, 1 - y / 0.52)
                var dx: CGFloat = 0, dy: CGFloat = 0
                switch gait {
                case .step:
                    // Le spalle seguono il bacino in controfase. Il cranio resta stabile.
                    let hips = max(0, 1 - abs(y - 0.41) * 4.8)
                    let chest = max(0, 1 - abs(y - 0.65) * 5.2)
                    dx = 0.017 * hips * swing - 0.021 * chest * sin(angle - 0.32)
                    dy = 0.018 * chest * flank * swing - 0.014 * hips * flank * swing
                case .scuttle:
                    // Coppie di zampe sfasate lungo il carapace.
                    let leg = angle + x * 2.8 * .pi
                    dx = 0.038 * feet * sin(leg)
                    dy = 0.039 * feet * max(0, cos(leg))
                case .flight:
                    let wing = abs(flank) * abs(flank)
                    let beat = sin(angle - 0.9 * abs(flank))
                    dy = 0.064 * wing * beat
                    dx = -0.024 * flank * wing * max(0, -beat)
                case .swim:
                    if side {
                        let tail = (1 - x) * (1 - x)
                        dy = tail * (0.058 * sin(angle - 3.4 * x) + 0.083 * CGFloat(bend) / 4)
                    } else {
                        dx = 0.040 * (1 - y) * sin(angle - 3.1 * y)
                    }
                case .glide:
                    // Scafo e ruote restano rigidi mentre chi guida assorbe il movimento.
                    let rider = AttackGesture.smooth((y - 0.32) / 0.5)
                    dx = 0.021 * rider * sin(angle - 0.55)
                    dy = -0.017 * rider * (0.5 + 0.5 * cos(2 * angle - 0.35))
                case .stationary: break
                }
                source.append(SIMD2(Float(x), Float(y)))
                destination.append(SIMD2(Float(x + dx * amplitude), Float(y + dy * amplitude)))
            }
        }
        let grid = SKWarpGeometryGrid(columns: divisions, rows: divisions,
                                      sourcePositions: source, destinationPositions: destination)
        cache.setObject(grid, forKey: key)
        return grid
    }
}
