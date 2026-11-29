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

    static func shadow(_ r: CGFloat) -> SKShapeNode {
        let s = SKShapeNode(ellipseOf: CGSize(width: r * 2.2, height: r * 1.3))
        s.fillColor = UIColor(white: 0, alpha: 0.18)
        s.strokeColor = .clear
        s.position = CGPoint(x: 3, y: -r * 0.7)
        return s
    }

    // Ombrellone visto dall'alto: spicchi colorati e bianchi
    static func umbrella(radius r: CGFloat, color: UIColor) -> SKNode {
        let n = SKNode()
        let sh = circle(r, fill: UIColor(white: 0, alpha: 0.2))
        sh.position = CGPoint(x: 5, y: -6)
        n.addChild(sh)
        for i in 0..<8 {
            let p = CGMutablePath()
            p.move(to: .zero)
            p.addArc(center: .zero, radius: r,
                     startAngle: CGFloat(i) * .pi / 4, endAngle: CGFloat(i + 1) * .pi / 4, clockwise: false)
            p.closeSubpath()
            let s = SKShapeNode(path: p)
            s.fillColor = i % 2 == 0 ? color : UIColor(white: 0.98, alpha: 1)
            s.strokeColor = UIColor(white: 0, alpha: 0.12)
            s.lineWidth = 1
            n.addChild(s)
        }
        let rim = circle(r, fill: .clear, stroke: UIColor(white: 0, alpha: 0.25), width: 1.5)
        n.addChild(rim)
        n.addChild(circle(3, fill: UIColor(white: 0.25, alpha: 1)))
        return n
    }

    // Chiosco (torre del re): tetto di paglia con bordo colorato e bandierina
    static func kiosk(color: UIColor) -> SKNode {
        let n = SKNode()
        let sh = SKShapeNode(rectOf: CGSize(width: 46, height: 46), cornerRadius: 8)
        sh.fillColor = UIColor(white: 0, alpha: 0.2)
        sh.strokeColor = .clear
        sh.position = CGPoint(x: 5, y: -6)
        n.addChild(sh)
        let roof = SKShapeNode(rectOf: CGSize(width: 46, height: 46), cornerRadius: 8)
        roof.fillColor = UIColor(red: 0.86, green: 0.70, blue: 0.40, alpha: 1)
        roof.strokeColor = color
        roof.lineWidth = 4
        n.addChild(roof)
        for k in [-12, 0, 12] {
            let line = SKShapeNode(rectOf: CGSize(width: 38, height: 2))
            line.fillColor = UIColor(red: 0.70, green: 0.53, blue: 0.27, alpha: 1)
            line.strokeColor = .clear
            line.position = CGPoint(x: 0, y: CGFloat(k))
            n.addChild(line)
        }
        let pole = SKShapeNode(rectOf: CGSize(width: 2, height: 18))
        pole.fillColor = UIColor(white: 0.3, alpha: 1)
        pole.strokeColor = .clear
        pole.position = CGPoint(x: 14, y: 30)
        n.addChild(pole)
        let flag = SKShapeNode(rectOf: CGSize(width: 12, height: 8))
        flag.fillColor = color
        flag.strokeColor = .clear
        flag.position = CGPoint(x: 21, y: 35)
        n.addChild(flag)
        return n
    }

    static func unit(_ d: CardDef, team: Int) -> SKNode {
        let n = SKNode()
        let r = d.radius
        let ring = teamColors[team]
        if !d.flying && !d.isSpell { n.addChild(shadow(r)) }

        switch d.id {
        case "granchi":
            for sx in [-1.0, 1.0] {
                let claw = circle(r * 0.5, fill: d.color.darker(), stroke: UIColor(white: 0, alpha: 0.3), width: 1)
                claw.position = CGPoint(x: CGFloat(sx) * r * 0.95, y: r * 0.7)
                n.addChild(claw)
            }
            n.addChild(circle(r, fill: d.color, stroke: ring, width: 2.5))
            for sx in [-1.0, 1.0] {
                let eye = circle(1.6, fill: .black)
                eye.position = CGPoint(x: CGFloat(sx) * 2.5, y: 2.5)
                n.addChild(eye)
            }
        case "bagnino":
            n.addChild(circle(r, fill: d.color, stroke: ring, width: 2.5))
            let cross = SKShapeNode(rectOf: CGSize(width: 10, height: 3))
            cross.fillColor = .white; cross.strokeColor = .clear
            n.addChild(cross)
            let cross2 = SKShapeNode(rectOf: CGSize(width: 3, height: 10))
            cross2.fillColor = .white; cross2.strokeColor = .clear
            n.addChild(cross2)
            let whistle = circle(2.5, fill: UIColor(red: 1, green: 0.85, blue: 0.1, alpha: 1))
            whistle.position = CGPoint(x: r * 0.7, y: r * 0.6)
            n.addChild(whistle)
        case "scimmia":
            for sx in [-1.0, 1.0] {
                let ear = circle(r * 0.4, fill: d.color.darker())
                ear.position = CGPoint(x: CGFloat(sx) * r * 0.9, y: r * 0.5)
                n.addChild(ear)
            }
            n.addChild(circle(r, fill: d.color, stroke: ring, width: 2.5))
            let face = circle(r * 0.55, fill: UIColor(red: 0.90, green: 0.75, blue: 0.58, alpha: 1))
            face.position = CGPoint(x: 0, y: -1)
            n.addChild(face)
            let coco = circle(3.2, fill: UIColor(red: 0.40, green: 0.25, blue: 0.12, alpha: 1))
            coco.position = CGPoint(x: r * 0.9, y: -r * 0.5)
            n.addChild(coco)
        case "gabbiani":
            for sx in [-1.0, 1.0] {
                let wing = SKShapeNode(ellipseOf: CGSize(width: r * 1.8, height: r * 0.8))
                wing.fillColor = UIColor(white: 0.75, alpha: 1)
                wing.strokeColor = UIColor(white: 0, alpha: 0.2)
                wing.position = CGPoint(x: CGFloat(sx) * r * 1.0, y: 1)
                wing.zRotation = CGFloat(sx) * 0.35
                n.addChild(wing)
            }
            n.addChild(circle(r * 0.8, fill: d.color, stroke: ring, width: 2.5))
            let beak = circle(1.8, fill: UIColor(red: 1, green: 0.7, blue: 0.1, alpha: 1))
            beak.position = CGPoint(x: 0, y: r * 0.6)
            n.addChild(beak)
        case "surfista":
            let board = SKShapeNode(ellipseOf: CGSize(width: r * 1.1, height: r * 3.0))
            board.fillColor = UIColor(red: 0.10, green: 0.75, blue: 0.70, alpha: 1)
            board.strokeColor = UIColor(white: 1, alpha: 0.8)
            board.lineWidth = 1.5
            n.addChild(board)
            n.addChild(circle(r * 0.85, fill: d.color, stroke: ring, width: 2.5))
        case "nonna":
            n.addChild(circle(r, fill: d.color, stroke: ring, width: 2.5))
            let hair = circle(r * 0.5, fill: UIColor(white: 0.9, alpha: 1))
            hair.position = CGPoint(x: 0, y: r * 0.25)
            n.addChild(hair)
            let p = CGMutablePath()
            p.addArc(center: .zero, radius: r * 0.9, startAngle: 0, endAngle: .pi, clockwise: false)
            p.closeSubpath()
            let umb = SKShapeNode(path: p)
            umb.fillColor = UIColor(red: 1, green: 0.55, blue: 0.75, alpha: 1)
            umb.strokeColor = UIColor(white: 0, alpha: 0.25)
            umb.position = CGPoint(x: r * 0.6, y: r * 0.5)
            n.addChild(umb)
        case "castello":
            let base = SKShapeNode(rectOf: CGSize(width: r * 2, height: r * 1.6), cornerRadius: 3)
            base.fillColor = d.color
            base.strokeColor = ring
            base.lineWidth = 2.5
            n.addChild(base)
            for sx in [-1.0, 0.0, 1.0] {
                let tower = SKShapeNode(rectOf: CGSize(width: r * 0.5, height: r * 0.6))
                tower.fillColor = d.color.darker()
                tower.strokeColor = .clear
                tower.position = CGPoint(x: CGFloat(sx) * r * 0.65, y: r * 0.95)
                n.addChild(tower)
            }
            let door = SKShapeNode(rectOf: CGSize(width: r * 0.5, height: r * 0.6), cornerRadius: 3)
            door.fillColor = UIColor(red: 0.55, green: 0.42, blue: 0.22, alpha: 1)
            door.strokeColor = .clear
            door.position = CGPoint(x: 0, y: -r * 0.5)
            n.addChild(door)
        case "onda":
            let p = CGMutablePath()
            p.move(to: CGPoint(x: -r * 1.4, y: -r * 0.3))
            p.addCurve(to: CGPoint(x: r * 1.4, y: -r * 0.3),
                       control1: CGPoint(x: -r * 0.6, y: r * 1.6), control2: CGPoint(x: r * 0.6, y: -r * 1.2))
            let wave = SKShapeNode(path: p)
            wave.strokeColor = d.color
            wave.lineWidth = 5
            wave.lineCap = .round
            n.addChild(wave)
            let foam = circle(3, fill: .white)
            foam.position = CGPoint(x: -r * 0.3, y: r * 0.6)
            n.addChild(foam)
        default:
            n.addChild(circle(r, fill: d.color, stroke: ring, width: 2.5))
        }
        return n
    }
}

extension UIColor {
    func darker(_ k: CGFloat = 0.75) -> UIColor {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        getRed(&r, green: &g, blue: &b, alpha: &a)
        return UIColor(red: r * k, green: g * k, blue: b * k, alpha: a)
    }
}
