import SpriteKit

/// Tutti i tempi sono in secondi di simulazione. La posa di contatto è anche il rilascio del proiettile.
enum AttackGesture: Int, CaseIterable {
    case jab, fist, claw, bite, swing, charge, cast, toss, kick, aim, pulse, dive

    init(card: CardDef?) {
        guard let card = card else { self = .aim; return }
        let kind = Art.projectileKind(source: card.id, beh: card.behavior, isTower: false)
        if card.range > 30 {
            switch kind {
            case "hook": self = .cast
            case "soccer": self = .kick
            case "ball": self = .swing
            case "note", "bubble", "gust": self = .pulse
            case "harpoon", "water", "light", "flash", "cannon": self = .aim
            default: self = .toss
            }
        } else {
            switch Art.meleeKind(card.behavior) {
            case "pinch": self = .claw
            case "bite", "sting": self = card.flying ? .dive : .bite
            case "smash": self = .fist
            case "slash", "bonk": self = .swing
            case "ram": self = .charge
            default: self = card.flying ? .dive : .jab
            }
        }
    }

    struct Stroke {
        let delay, settle, gather, reach, spine, arm, height: CGFloat
        init(_ delay: CGFloat, _ settle: CGFloat, _ gather: CGFloat, _ reach: CGFloat,
             _ spine: CGFloat, _ arm: CGFloat, _ height: CGFloat) {
            self.delay = delay
            self.settle = settle
            self.gather = gather
            self.reach = reach
            self.spine = spine
            self.arm = arm
            self.height = height
        }
    }
    // Durata della carica, recupero, frazione di preparazione, avanzamento,
    // torsione del tronco, escursione dell'arto e altezza al momento del colpo.
    var stroke: Stroke {
        switch self {
        case .jab:    return Stroke(0.20, 0.24, 0.58, 0.58, 0.065, 0.11, 0.01)
        case .fist:   return Stroke(0.34, 0.46, 0.72, 0.68, 0.10, 0.16, -0.07)
        case .claw:   return Stroke(0.13, 0.18, 0.50, 0.24, 0.02, 0.16, 0.02)
        case .bite:   return Stroke(0.21, 0.29, 0.66, 0.86, 0.08, 0.10, 0.04)
        case .swing:  return Stroke(0.27, 0.36, 0.63, 0.39, 0.13, 0.18, -0.04)
        case .charge: return Stroke(0.19, 0.38, 0.42, 0.94, 0.05, 0.02, 0.04)
        case .cast:   return Stroke(0.36, 0.43, 0.74, 0.17, 0.11, 0.18, 0.07)
        case .toss:   return Stroke(0.26, 0.31, 0.65, 0.16, 0.08, 0.14, 0.08)
        case .kick:   return Stroke(0.25, 0.35, 0.66, 0.30, 0.06, 0.16, 0.04)
        case .aim:    return Stroke(0.14, 0.22, 0.76, 0, 0.04, 0.06, 0.01)
        case .pulse:  return Stroke(0.28, 0.33, 0.57, 0.04, 0.04, 0.06, 0.06)
        case .dive:   return Stroke(0.23, 0.34, 0.46, 0.81, 0.08, 0.07, -0.07)
        }
    }

    static func smooth(_ value: CGFloat) -> CGFloat {
        let t = min(1, max(0, value))
        return t * t * (3 - 2 * t)
    }

    struct Pose {
        var load: CGFloat = 0
        var extensionAmount: CGFloat = 0
        var clip: CGFloat = 0
        var returnFrame: CGFloat = 0
    }

    func pose(time: CGFloat, contact: CGFloat, recovery: CGFloat) -> Pose {
        let gather = stroke.gather
        if time <= contact {
            let t = time / max(0.001, contact)
            let fire = Self.smooth((t - gather) / (1 - gather))
            let load = Self.smooth(t / gather) * (1 - fire)
            // La tavola passa dalla posa neutra alla carica, poi al contatto.
            // Anche i gesti brevi mostrano i fotogrammi della preparazione.
            let gathered = 0.45 * Self.smooth(t / gather)
            return Pose(load: load, extensionAmount: fire, clip: gathered + 0.55 * fire)
        }
        let t = min(1, (time - contact) / max(0.001, recovery))
        let release = Self.smooth((t - 0.08) / 0.92)
        // Il braccio termina il gesto dopo il contatto, poi il peso torna sul piede posteriore.
        let follow = 1 - release + 0.12 * sin(.pi * min(1, t / 0.32))
        return Pose(load: 0, extensionAmount: follow, clip: 1, returnFrame: release)
    }
}

/// Griglie condivise per tronco e arti. Il bordo inferiore conserva l'appoggio dei piedi.
enum GestureRig {
    private static let columns = 6, rows = 6
    private static var grids: [Int: SKWarpGeometryGrid] = [:]

    static func grid(gesture: AttackGesture, amount: CGFloat, side: Bool, alternate: Bool) -> SKWarpGeometryGrid? {
        let index = max(-20, min(22, Int((amount * 20).rounded())))
        guard index != 0 else { return nil }
        let key = ((gesture.rawValue * 2 + (side ? 1 : 0)) * 2 + (alternate ? 1 : 0)) * 64 + index + 20
        if let grid = grids[key] { return grid }
        let stroke = gesture.stroke
        var source = [SIMD2<Float>](), destination = [SIMD2<Float>]()
        let amount = CGFloat(index) / 20
        let handSide: CGFloat = alternate && !side ? -1 : 1
        for row in 0...rows {
            let y = CGFloat(row) / CGFloat(rows)
            let upper = AttackGesture.smooth((y - 0.12) / 0.55)
            for column in 0...columns {
                let x = CGFloat(column) / CGFloat(columns)
                let lateral = (x - 0.5) * 2
                let leading = (1 + lateral * handSide) * 0.5
                let shoulders = max(0, 1 - abs(y - 0.53) * 3.8)
                var dx = stroke.spine * upper * (side ? 1 : handSide * 0.65)
                var dy = stroke.height * upper
                switch gesture {
                case .claw:
                    dx = -lateral * shoulders * stroke.arm
                    dy = shoulders * (0.03 + 0.04 * leading)
                case .kick:
                    dx += leading * max(0, 1 - abs(y - 0.28) * 5) * stroke.arm
                    dy += leading * max(0, 1 - abs(y - 0.24) * 5) * 0.10
                case .bite, .charge, .dive:
                    dx += stroke.arm * leading * upper
                case .cast:
                    // La punta della canna chiude il lancio dopo la spalla.
                    let tip = upper * upper * leading
                    dx += handSide * stroke.arm * (0.55 * shoulders + 0.75 * tip)
                    dy = -0.07 * shoulders * leading + 0.035 * tip
                case .toss:
                    dx += stroke.arm * leading * upper * handSide
                    dy = 0.11 * leading * upper - 0.045 * shoulders
                case .aim:
                    // Rinculo corto sul torace, senza spostare i piedi.
                    dx -= 0.09 * upper * (side ? 1 : handSide)
                    dy = 0.025 * shoulders * leading
                case .pulse:
                    dx = lateral * upper * 0.065
                default:
                    dx += stroke.arm * shoulders * leading * handSide
                    dy += shoulders * leading * 0.035
                }
                let anchored = AttackGesture.smooth((y - 0.09) / 0.15)
                source.append(SIMD2(Float(x), Float(y)))
                destination.append(SIMD2(Float(x + dx * amount * anchored), Float(y + dy * amount * anchored)))
            }
        }
        let grid = SKWarpGeometryGrid(columns: columns, rows: rows, sourcePositions: source, destinationPositions: destination)
        grids[key] = grid
        return grid
    }
}
