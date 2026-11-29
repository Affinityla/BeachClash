import SpriteKit
import UIKit

enum Art {
    static func circle(_ r: CGFloat, fill: UIColor, stroke: UIColor = .clear, width: CGFloat = 0) -> SKShapeNode {
        let c = SKShapeNode(circleOfRadius: r)
        c.fillColor = fill
        c.strokeColor = stroke
        c.lineWidth = width
        return c
    }

    static func rect(_ w: CGFloat, _ h: CGFloat, fill: UIColor, corner: CGFloat = 0, at p: CGPoint = .zero) -> SKShapeNode {
        let r = SKShapeNode(rectOf: CGSize(width: w, height: h), cornerRadius: corner)
        r.fillColor = fill
        r.strokeColor = .clear
        r.position = p
        return r
    }

    static func shadow(_ r: CGFloat) -> SKShapeNode {
        let s = SKShapeNode(ellipseOf: CGSize(width: r * 2.2, height: r * 1.3))
        s.fillColor = UIColor(white: 0, alpha: 0.2)
        s.strokeColor = .clear
        s.position = CGPoint(x: 3, y: -r * 0.7)
        return s
    }

    static func highlight(_ r: CGFloat) -> SKShapeNode {
        let h = SKShapeNode(ellipseOf: CGSize(width: r * 0.9, height: r * 0.5))
        h.fillColor = UIColor(white: 1, alpha: 0.35)
        h.strokeColor = .clear
        h.position = CGPoint(x: -r * 0.3, y: r * 0.45)
        return h
    }

    // MARK: Arena disegnata una volta sola come texture

    static func arenaTexture() -> SKTexture {
        let size = CGSize(width: W, height: H - arenaBottom)
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 3
        let img = UIGraphicsImageRenderer(size: size, format: fmt).image { ctx in
            let g = ctx.cgContext
            let cs = CGColorSpaceCreateDeviceRGB()
            let ry = H - riverY   // coordinate immagine (y verso il basso)

            let sandColors = [UIColor(red: 0.99, green: 0.90, blue: 0.70, alpha: 1).cgColor,
                              UIColor(red: 0.95, green: 0.82, blue: 0.57, alpha: 1).cgColor] as CFArray
            if let sand = CGGradient(colorsSpace: cs, colors: sandColors, locations: [0, 1]) {
                g.drawLinearGradient(sand, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
            }

            // corsie battute dai passi
            for bx in bridgeXs {
                UIColor(white: 1, alpha: 0.16).setFill()
                UIBezierPath(roundedRect: CGRect(x: bx - 17, y: 40, width: 34, height: size.height - 80), cornerRadius: 17).fill()
            }

            // sabbia bagnata vicino all'acqua
            let wetColors = [UIColor(red: 0.78, green: 0.64, blue: 0.44, alpha: 0).cgColor,
                             UIColor(red: 0.78, green: 0.64, blue: 0.44, alpha: 0.6).cgColor] as CFArray
            if let wet = CGGradient(colorsSpace: cs, colors: wetColors, locations: [0, 1]) {
                g.drawLinearGradient(wet, start: CGPoint(x: 0, y: ry - 70), end: CGPoint(x: 0, y: ry - 14), options: [])
                g.drawLinearGradient(wet, start: CGPoint(x: 0, y: ry + 70), end: CGPoint(x: 0, y: ry + 14), options: [])
            }

            // increspature del vento
            UIColor(red: 0.86, green: 0.73, blue: 0.50, alpha: 0.55).setStroke()
            for _ in 0..<110 {
                let x = CGFloat.random(in: 0...size.width)
                let y = CGFloat.random(in: 0...size.height)
                if abs(y - ry) < 30 { continue }
                let p = UIBezierPath()
                p.move(to: CGPoint(x: x, y: y))
                p.addQuadCurve(to: CGPoint(x: x + 14, y: y), controlPoint: CGPoint(x: x + 7, y: y - 3))
                p.lineWidth = 1
                p.stroke()
            }

            // conchiglie e sassolini
            let pebbles = [UIColor(red: 1.0, green: 0.80, blue: 0.78, alpha: 1), UIColor(white: 0.97, alpha: 1),
                           UIColor(red: 0.80, green: 0.72, blue: 0.62, alpha: 1), UIColor(red: 0.98, green: 0.88, blue: 0.80, alpha: 1)]
            for i in 0..<50 {
                let x = CGFloat.random(in: 6...(size.width - 6))
                let y = CGFloat.random(in: 6...(size.height - 6))
                if abs(y - ry) < 26 { continue }
                pebbles[i % pebbles.count].setFill()
                UIBezierPath(ovalIn: CGRect(x: x, y: y, width: CGFloat.random(in: 2...5), height: CGFloat.random(in: 2...4))).fill()
            }

            // stelle marine
            for (sx, sy) in [(CGFloat(24), CGFloat(150)), (CGFloat(336), CGFloat(500))] {
                UIColor(red: 1.0, green: 0.55, blue: 0.35, alpha: 1).setFill()
                let star = UIBezierPath()
                for k in 0..<10 {
                    let a = CGFloat(k) * .pi / 5 - .pi / 2
                    let r: CGFloat = k % 2 == 0 ? 8 : 3.5
                    let pt = CGPoint(x: sx + cos(a) * r, y: sy + sin(a) * r)
                    if k == 0 { star.move(to: pt) } else { star.addLine(to: pt) }
                }
                star.close()
                star.fill()
            }

            // teli da mare ai bordi
            func towel(_ c: CGPoint, _ angle: CGFloat, _ a: UIColor, _ b: UIColor) {
                g.saveGState()
                g.translateBy(x: c.x, y: c.y)
                g.rotate(by: angle)
                for k in 0..<6 {
                    (k % 2 == 0 ? a : b).setFill()
                    UIBezierPath(rect: CGRect(x: -11, y: -26 + CGFloat(k) * 8.67, width: 22, height: 8.67)).fill()
                }
                g.restoreGState()
            }
            towel(CGPoint(x: 20, y: 400), 0.25, UIColor(red: 0.2, green: 0.6, blue: 0.9, alpha: 0.9), UIColor(white: 1, alpha: 0.9))
            towel(CGPoint(x: 340, y: 230), -0.3, UIColor(red: 1.0, green: 0.45, blue: 0.45, alpha: 0.9), UIColor(red: 1, green: 0.9, blue: 0.4, alpha: 0.9))

            // acqua della battigia
            let waterColors = [UIColor(red: 0.10, green: 0.55, blue: 0.75, alpha: 1).cgColor,
                               UIColor(red: 0.30, green: 0.80, blue: 0.90, alpha: 1).cgColor,
                               UIColor(red: 0.10, green: 0.55, blue: 0.75, alpha: 1).cgColor] as CFArray
            if let water = CGGradient(colorsSpace: cs, colors: waterColors, locations: [0, 0.5, 1]) {
                g.saveGState()
                g.clip(to: CGRect(x: 0, y: ry - 14, width: size.width, height: 28))
                g.drawLinearGradient(water, start: CGPoint(x: 0, y: ry - 14), end: CGPoint(x: 0, y: ry + 14), options: [])
                g.restoreGState()
            }
            UIColor(white: 1, alpha: 0.6).setFill()
            for _ in 0..<25 {
                let x = CGFloat.random(in: 0...size.width)
                let y = ry + CGFloat.random(in: -9...9)
                UIBezierPath(ovalIn: CGRect(x: x, y: y, width: 3, height: 1.2)).fill()
            }

            // passerelle di legno
            for bx in bridgeXs {
                UIColor(white: 0, alpha: 0.18).setFill()
                UIBezierPath(rect: CGRect(x: bx - 19, y: ry - 22, width: 44, height: 48)).fill()
                for k in 0..<6 {
                    let wood = k % 2 == 0 ? UIColor(red: 0.66, green: 0.45, blue: 0.26, alpha: 1)
                                          : UIColor(red: 0.60, green: 0.40, blue: 0.22, alpha: 1)
                    wood.setFill()
                    UIBezierPath(roundedRect: CGRect(x: bx - 21, y: ry - 24 + CGFloat(k) * 8, width: 42, height: 7), cornerRadius: 1.5).fill()
                }
                UIColor(red: 0.42, green: 0.27, blue: 0.13, alpha: 1).setFill()
                UIBezierPath(roundedRect: CGRect(x: bx - 24, y: ry - 26, width: 4, height: 52), cornerRadius: 2).fill()
                UIBezierPath(roundedRect: CGRect(x: bx + 20, y: ry - 26, width: 4, height: 52), cornerRadius: 2).fill()
            }
        }
        return SKTexture(image: img)
    }

    // MARK: Torri

    static func umbrella(radius r: CGFloat, color: UIColor) -> SKNode {
        let team = color == teamColors[0] ? 0 : 1
        let n = SKNode()
        let sh = circle(r, fill: UIColor(white: 0, alpha: 0.25))
        sh.position = CGPoint(x: 6, y: -7)
        n.addChild(sh)
        let sp = SKSpriteNode(texture: Sprites.umbrella(team: team, radius: r))
        sp.size = CGSize(width: r * 2 + 8, height: r * 2 + 8)
        sp.name = "sprite"
        n.addChild(sp)
        return n
    }

    static func brokenUmbrella(radius r: CGFloat) -> SKNode {
        let n = SKNode()
        for i in 0..<5 {
            let p = CGMutablePath()
            p.move(to: .zero)
            let a = CGFloat(i) * 1.3
            p.addArc(center: .zero, radius: r * 0.8, startAngle: a, endAngle: a + 0.5, clockwise: false)
            p.closeSubpath()
            let s = SKShapeNode(path: p)
            s.fillColor = UIColor(white: 0.55, alpha: 0.7)
            s.strokeColor = .clear
            s.position = CGPoint(x: cos(a) * 4, y: sin(a) * 4)
            n.addChild(s)
        }
        n.addChild(rect(3, r * 1.6, fill: UIColor(white: 0.3, alpha: 0.8), corner: 1))
        n.zRotation = 0.6
        return n
    }

    static func kiosk(color: UIColor) -> SKNode {
        let team = color == teamColors[0] ? 0 : 1
        let n = SKNode()
        n.addChild(rect(48, 48, fill: UIColor(white: 0, alpha: 0.25), corner: 9, at: CGPoint(x: 6, y: -7)))
        let sp = SKSpriteNode(texture: Sprites.kiosk(team: team))
        sp.size = CGSize(width: 60, height: 60)
        sp.name = "sprite"
        n.addChild(sp)
        n.addChild(rect(2, 18, fill: UIColor(white: 0.3, alpha: 1), at: CGPoint(x: 16, y: 32)))
        let flag = rect(12, 8, fill: color, at: CGPoint(x: 23, y: 37))
        flag.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.scaleX(to: 0.75, duration: 0.35), SKAction.scaleX(to: 1.0, duration: 0.35)])))
        n.addChild(flag)
        return n
    }

    // MARK: Interfaccia

    static func popsicle(scale: CGFloat = 1) -> SKNode {
        let sp = SKSpriteNode(texture: Sprites.popsicle())
        sp.size = CGSize(width: 22, height: 32)
        sp.setScale(scale)
        return sp
    }

    static func projectile(for id: String, team: Int) -> SKNode {
        switch id {
        case "scimmia":
            let c = circle(4, fill: UIColor(red: 0.40, green: 0.25, blue: 0.12, alpha: 1), stroke: UIColor(red: 0.25, green: 0.15, blue: 0.05, alpha: 1), width: 1)
            c.run(SKAction.repeatForever(SKAction.rotate(byAngle: 6, duration: 0.5)))
            c.addChild(circle(1.2, fill: UIColor(white: 0.9, alpha: 1)))
            return c
        case "castello":
            return circle(3.5, fill: UIColor(red: 0.85, green: 0.70, blue: 0.40, alpha: 1), stroke: UIColor(white: 0, alpha: 0.25), width: 1)
        default:
            let drop = circle(3.5, fill: teamColors[team], stroke: .white, width: 1.2)
            return drop
        }
    }

    // MARK: Personaggi

    /// Nodo di un personaggio: base colorata della squadra, ombra e illustrazione.
    static func unit(_ d: CardDef, team: Int, withBase: Bool = true) -> SKNode {
        let n = SKNode()
        let r = d.radius
        if withBase && !d.isSpell {
            if !d.flying {
                let sh = SKShapeNode(ellipseOf: CGSize(width: r * 2.3, height: r * 1.2))
                sh.fillColor = UIColor(white: 0, alpha: 0.22)
                sh.strokeColor = .clear
                sh.position = CGPoint(x: 2, y: -r * 0.75)
                n.addChild(sh)
            }
            let ring = SKShapeNode(ellipseOf: CGSize(width: r * 2.2, height: r * 1.1))
            ring.fillColor = teamColors[team].withAlphaComponent(0.25)
            ring.strokeColor = teamColors[team]
            ring.lineWidth = 2
            ring.position = CGPoint(x: 0, y: -r * 0.7)
            ring.name = "ring"
            n.addChild(ring)
        }
        let size = Sprites.canvas(for: d)
        if d.id == "gabbiani" {
            let gshadow = SKShapeNode(ellipseOf: CGSize(width: r * 2.4, height: r * 1.0))
            gshadow.fillColor = UIColor(white: 0, alpha: 0.15)
            gshadow.strokeColor = .clear
            gshadow.position = CGPoint(x: 10, y: -18)
            n.addChild(gshadow)
            for sx in [-1.0, 1.0] {
                let wing = SKSpriteNode(texture: Sprites.gullWing(r))
                wing.anchorPoint = CGPoint(x: 0.02, y: 0.5)
                wing.size = CGSize(width: r * 2.2, height: r * 1.0)
                wing.position = CGPoint(x: CGFloat(sx) * r * 0.3, y: r * 0.1)
                wing.xScale = CGFloat(sx)
                wing.run(SKAction.repeatForever(SKAction.sequence([
                    SKAction.scaleY(to: 0.35, duration: 0.16), SKAction.scaleY(to: 1.0, duration: 0.16)])))
                n.addChild(wing)
            }
        }
        let sprite = SKSpriteNode(texture: Sprites.unit(d))
        sprite.size = size
        sprite.name = "sprite"
        n.addChild(sprite)
        return n
    }

    static func sprite(of node: SKNode?) -> SKSpriteNode? {
        return node?.childNode(withName: "sprite") as? SKSpriteNode
    }
}

extension UIColor {
    func darker(_ k: CGFloat = 0.75) -> UIColor {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        getRed(&r, green: &g, blue: &b, alpha: &a)
        return UIColor(red: r * k, green: g * k, blue: b * k, alpha: a)
    }
}
