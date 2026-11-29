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
        let n = SKNode()
        let sh = circle(r, fill: UIColor(white: 0, alpha: 0.22))
        sh.position = CGPoint(x: 6, y: -7)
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
        n.addChild(highlight(r))
        n.addChild(circle(r, fill: .clear, stroke: UIColor(white: 0, alpha: 0.3), width: 1.5))
        n.addChild(circle(3.5, fill: UIColor(white: 0.25, alpha: 1)))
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
        let n = SKNode()
        n.addChild(rect(46, 46, fill: UIColor(white: 0, alpha: 0.22), corner: 8, at: CGPoint(x: 6, y: -7)))
        let roof = SKShapeNode(rectOf: CGSize(width: 46, height: 46), cornerRadius: 8)
        roof.fillColor = UIColor(red: 0.88, green: 0.72, blue: 0.42, alpha: 1)
        roof.strokeColor = color
        roof.lineWidth = 4
        n.addChild(roof)
        for k in -2...2 {
            n.addChild(rect(38, 1.5, fill: UIColor(red: 0.70, green: 0.53, blue: 0.27, alpha: 1), at: CGPoint(x: 0, y: CGFloat(k) * 7)))
        }
        n.addChild(rect(46, 12, fill: UIColor(white: 1, alpha: 0.18), corner: 6, at: CGPoint(x: 0, y: 14)))
        n.addChild(rect(2, 18, fill: UIColor(white: 0.3, alpha: 1), at: CGPoint(x: 14, y: 30)))
        let flag = rect(12, 8, fill: color, at: CGPoint(x: 21, y: 35))
        flag.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.scaleX(to: 0.8, duration: 0.4), SKAction.scaleX(to: 1.0, duration: 0.4)])))
        n.addChild(flag)
        return n
    }

    // MARK: Interfaccia

    static func popsicle(scale: CGFloat = 1) -> SKNode {
        let n = SKNode()
        n.addChild(rect(4, 10, fill: UIColor(red: 0.85, green: 0.68, blue: 0.45, alpha: 1), corner: 2, at: CGPoint(x: 0, y: -13)))
        let body = SKShapeNode(rectOf: CGSize(width: 16, height: 22), cornerRadius: 8)
        body.fillColor = UIColor(red: 1, green: 0.35, blue: 0.65, alpha: 1)
        body.strokeColor = .white
        body.lineWidth = 1.5
        n.addChild(body)
        n.addChild(rect(4, 12, fill: UIColor(white: 1, alpha: 0.45), corner: 2, at: CGPoint(x: -3.5, y: 2)))
        n.setScale(scale)
        return n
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

    static func unit(_ d: CardDef, team: Int) -> SKNode {
        let n = SKNode()
        let r = d.radius
        let ring = teamColors[team]
        if !d.flying && !d.isSpell && d.id != "medusa" { n.addChild(shadow(r)) }

        func body(_ rr: CGFloat, _ c: UIColor) {
            n.addChild(circle(rr, fill: c, stroke: ring, width: 2.5))
            n.addChild(highlight(rr))
        }
        func eyes(_ y: CGFloat, _ gap: CGFloat) {
            for sx in [-1.0, 1.0] {
                let e = circle(1.9, fill: .white)
                e.position = CGPoint(x: CGFloat(sx) * gap, y: y)
                e.addChild(circle(1.0, fill: .black))
                n.addChild(e)
            }
        }

        switch d.id {
        case "granchi":
            for sx in [-1.0, 1.0] {
                let claw = circle(r * 0.5, fill: d.color.darker(), stroke: UIColor(white: 0, alpha: 0.3), width: 1)
                claw.position = CGPoint(x: CGFloat(sx) * r * 0.95, y: r * 0.7)
                n.addChild(claw)
            }
            body(r, d.color)
            eyes(2.5, 2.6)
        case "bagnino":
            body(r, d.color)
            n.addChild(rect(10, 3, fill: .white))
            n.addChild(rect(3, 10, fill: .white))
            let whistle = circle(2.5, fill: UIColor(red: 1, green: 0.85, blue: 0.1, alpha: 1))
            whistle.position = CGPoint(x: r * 0.7, y: r * 0.6)
            n.addChild(whistle)
        case "scimmia":
            for sx in [-1.0, 1.0] {
                let ear = circle(r * 0.4, fill: d.color.darker())
                ear.position = CGPoint(x: CGFloat(sx) * r * 0.9, y: r * 0.5)
                n.addChild(ear)
            }
            body(r, d.color)
            let face = circle(r * 0.55, fill: UIColor(red: 0.90, green: 0.75, blue: 0.58, alpha: 1))
            face.position = CGPoint(x: 0, y: -1)
            n.addChild(face)
            eyes(1, 2.4)
            let coco = circle(3.2, fill: UIColor(red: 0.40, green: 0.25, blue: 0.12, alpha: 1))
            coco.position = CGPoint(x: r * 0.9, y: -r * 0.5)
            n.addChild(coco)
        case "gabbiani":
            for sx in [-1.0, 1.0] {
                let wing = SKShapeNode(ellipseOf: CGSize(width: r * 1.8, height: r * 0.8))
                wing.fillColor = UIColor(white: 0.78, alpha: 1)
                wing.strokeColor = UIColor(white: 0, alpha: 0.2)
                wing.position = CGPoint(x: CGFloat(sx) * r * 1.0, y: 1)
                wing.zRotation = CGFloat(sx) * 0.35
                wing.run(SKAction.repeatForever(SKAction.sequence([
                    SKAction.rotate(toAngle: CGFloat(sx) * 0.7, duration: 0.18),
                    SKAction.rotate(toAngle: CGFloat(sx) * 0.1, duration: 0.18)])))
                n.addChild(wing)
            }
            body(r * 0.8, d.color)
            let beak = circle(1.8, fill: UIColor(red: 1, green: 0.7, blue: 0.1, alpha: 1))
            beak.position = CGPoint(x: 0, y: r * 0.6)
            n.addChild(beak)
            let sh = shadow(r)
            sh.position = CGPoint(x: 8, y: -16)
            sh.alpha = 0.5
            n.addChild(sh)
        case "surfista":
            let board = SKShapeNode(ellipseOf: CGSize(width: r * 1.1, height: r * 3.0))
            board.fillColor = UIColor(red: 0.10, green: 0.75, blue: 0.70, alpha: 1)
            board.strokeColor = UIColor(white: 1, alpha: 0.8)
            board.lineWidth = 1.5
            n.addChild(board)
            n.addChild(rect(1.5, r * 2.6, fill: UIColor(white: 1, alpha: 0.6)))
            body(r * 0.85, d.color)
            eyes(1.5, 2.4)
        case "nonna":
            body(r, d.color)
            let hair = circle(r * 0.5, fill: UIColor(white: 0.92, alpha: 1))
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
            n.addChild(rect(r * 2, r * 1.6, fill: d.color, corner: 3))
            let base = SKShapeNode(rectOf: CGSize(width: r * 2, height: r * 1.6), cornerRadius: 3)
            base.fillColor = .clear
            base.strokeColor = ring
            base.lineWidth = 2.5
            n.addChild(base)
            for sx in [-1.0, 0.0, 1.0] {
                n.addChild(rect(r * 0.5, r * 0.6, fill: d.color.darker(), at: CGPoint(x: CGFloat(sx) * r * 0.65, y: r * 0.95)))
            }
            n.addChild(rect(r * 0.5, r * 0.6, fill: UIColor(red: 0.55, green: 0.42, blue: 0.22, alpha: 1), corner: 3, at: CGPoint(x: 0, y: -r * 0.5)))
            let flag = rect(6, 4, fill: ring, at: CGPoint(x: 3, y: r * 1.45))
            n.addChild(flag)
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
        case "pallone":
            n.addChild(circle(r, fill: .white, stroke: UIColor(white: 0, alpha: 0.3), width: 1))
            for i in 0..<3 {
                let p = CGMutablePath()
                p.move(to: .zero)
                let a = CGFloat(i) * 2.094
                p.addArc(center: .zero, radius: r, startAngle: a, endAngle: a + 1.047, clockwise: false)
                p.closeSubpath()
                let s = SKShapeNode(path: p)
                s.fillColor = [UIColor(red: 1, green: 0.3, blue: 0.3, alpha: 1), UIColor(red: 0.2, green: 0.6, blue: 1, alpha: 1),
                               UIColor(red: 1, green: 0.85, blue: 0.2, alpha: 1)][i]
                s.strokeColor = .clear
                n.addChild(s)
            }
            n.addChild(highlight(r))
        case "animatore":
            body(r, d.color)
            eyes(2, 2.6)
            let mouth = circle(2, fill: UIColor(red: 0.5, green: 0.1, blue: 0.1, alpha: 1))
            mouth.position = CGPoint(x: 0, y: -3)
            n.addChild(mouth)
            let note = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            note.text = "♪"
            note.fontSize = 12
            note.fontColor = UIColor(red: 1, green: 0.9, blue: 0.2, alpha: 1)
            note.position = CGPoint(x: r, y: r * 0.6)
            note.run(SKAction.repeatForever(SKAction.sequence([
                SKAction.moveBy(x: 0, y: 4, duration: 0.3), SKAction.moveBy(x: 0, y: -4, duration: 0.3)])))
            n.addChild(note)
        case "pedalo":
            for sx in [-1.0, 1.0] {
                let hull = SKShapeNode(ellipseOf: CGSize(width: r * 0.7, height: r * 2.4))
                hull.fillColor = UIColor(white: 0.97, alpha: 1)
                hull.strokeColor = ring
                hull.lineWidth = 2
                hull.position = CGPoint(x: CGFloat(sx) * r * 0.6, y: 0)
                n.addChild(hull)
            }
            n.addChild(rect(r * 1.3, r * 0.9, fill: UIColor(red: 0.2, green: 0.7, blue: 0.9, alpha: 1), corner: 4))
            n.addChild(circle(r * 0.35, fill: UIColor(red: 1, green: 0.85, blue: 0.2, alpha: 1)))
        case "medusa":
            for k in 0..<5 {
                let t = rect(1.5, r * 1.2, fill: d.color.withAlphaComponent(0.7), corner: 1,
                             at: CGPoint(x: CGFloat(k - 2) * r * 0.35, y: -r * 0.7))
                n.addChild(t)
            }
            let dome = SKShapeNode(circleOfRadius: r)
            dome.fillColor = d.color.withAlphaComponent(0.55)
            dome.strokeColor = ring
            dome.lineWidth = 2
            n.addChild(dome)
            n.addChild(highlight(r))
        case "carretto":
            n.addChild(rect(r * 2, r * 1.3, fill: d.color, corner: 4))
            let edge = SKShapeNode(rectOf: CGSize(width: r * 2, height: r * 1.3), cornerRadius: 4)
            edge.fillColor = .clear
            edge.strokeColor = ring
            edge.lineWidth = 2.5
            n.addChild(edge)
            for sx in [-1.0, 1.0] {
                let wheel = circle(r * 0.3, fill: UIColor(white: 0.25, alpha: 1))
                wheel.position = CGPoint(x: CGFloat(sx) * r * 0.6, y: -r * 0.75)
                n.addChild(wheel)
            }
            for (i, c) in [UIColor(red: 1, green: 0.5, blue: 0.7, alpha: 1), UIColor(red: 0.6, green: 0.4, blue: 0.25, alpha: 1),
                           UIColor(red: 0.6, green: 0.9, blue: 0.6, alpha: 1)].enumerated() {
                let scoop = circle(r * 0.28, fill: c)
                scoop.position = CGPoint(x: CGFloat(i - 1) * r * 0.55, y: r * 0.2)
                n.addChild(scoop)
            }
            let umb = umbrella(radius: r * 0.7, color: ring)
            umb.position = CGPoint(x: 0, y: r * 0.9)
            umb.setScale(0.8)
            n.addChild(umb)
        case "squalo":
            let bodyShape = SKShapeNode(ellipseOf: CGSize(width: r * 1.4, height: r * 2.4))
            bodyShape.fillColor = d.color
            bodyShape.strokeColor = ring
            bodyShape.lineWidth = 2.5
            n.addChild(bodyShape)
            let fin = CGMutablePath()
            fin.move(to: CGPoint(x: -r * 0.35, y: -r * 0.2))
            fin.addLine(to: CGPoint(x: 0, y: r * 0.6))
            fin.addLine(to: CGPoint(x: r * 0.35, y: -r * 0.2))
            fin.closeSubpath()
            let f = SKShapeNode(path: fin)
            f.fillColor = d.color.darker()
            f.strokeColor = .clear
            n.addChild(f)
            n.addChild(rect(r * 0.9, 2, fill: .white, at: CGPoint(x: 0, y: r * 0.85)))
            eyes(r * 0.55, r * 0.4)
        case "temporale":
            for (dx, rr) in [(-6.0, 7.0), (0.0, 9.0), (7.0, 7.0)] {
                let c = circle(CGFloat(rr), fill: UIColor(white: 0.55, alpha: 1))
                c.position = CGPoint(x: CGFloat(dx), y: 4)
                n.addChild(c)
            }
            let bolt = CGMutablePath()
            bolt.move(to: CGPoint(x: 1, y: 0))
            bolt.addLine(to: CGPoint(x: -4, y: -9))
            bolt.addLine(to: CGPoint(x: 1, y: -8))
            bolt.addLine(to: CGPoint(x: -2, y: -16))
            bolt.addLine(to: CGPoint(x: 6, y: -5))
            bolt.addLine(to: CGPoint(x: 1, y: -6))
            bolt.closeSubpath()
            let b = SKShapeNode(path: bolt)
            b.fillColor = UIColor(red: 1, green: 0.9, blue: 0.2, alpha: 1)
            b.strokeColor = .clear
            n.addChild(b)
        case "re":
            body(r, d.color)
            n.addChild(rect(r * 1.2, 3.5, fill: UIColor(white: 0.1, alpha: 1), corner: 1.5, at: CGPoint(x: 0, y: 2)))
            let crown = CGMutablePath()
            crown.move(to: CGPoint(x: -r * 0.6, y: r * 0.5))
            crown.addLine(to: CGPoint(x: -r * 0.6, y: r * 1.1))
            crown.addLine(to: CGPoint(x: -r * 0.3, y: r * 0.8))
            crown.addLine(to: CGPoint(x: 0, y: r * 1.2))
            crown.addLine(to: CGPoint(x: r * 0.3, y: r * 0.8))
            crown.addLine(to: CGPoint(x: r * 0.6, y: r * 1.1))
            crown.addLine(to: CGPoint(x: r * 0.6, y: r * 0.5))
            crown.closeSubpath()
            let c = SKShapeNode(path: crown)
            c.fillColor = UIColor(red: 1, green: 0.82, blue: 0.2, alpha: 1)
            c.strokeColor = UIColor(red: 0.7, green: 0.5, blue: 0.1, alpha: 1)
            c.lineWidth = 1
            n.addChild(c)
        default:
            body(r, d.color)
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
