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
        // ogni arena può avere il suo sfondo (arena_bg_1, arena_bg_2… dal server)
        let idx = Profile.arenaIndex
        if let t = Sprites.cache["arena\(idx)"] { return t }
        if let field = Sprites.external("campo_del_lido_" + String(idx)) {
            Sprites.cache["arena\(idx)"] = field
            return field
        }
        if idx > 0, let ext = Sprites.external("arena_bg_\(idx)") {
            Sprites.cache["arena\(idx)"] = ext
            return ext
        }
        if let ext = Sprites.external("arena_bg") {
            Sprites.cache["arena\(idx)"] = ext
            return ext
        }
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


            // grana della sabbia e dune morbide
            for _ in 0..<26 {
                let c = CGPoint(x: CGFloat.random(in: 0...size.width), y: CGFloat.random(in: 0...size.height))
                let col = Bool.random() ? UIColor(white: 1, alpha: 0.07) : UIColor(red: 0.6, green: 0.45, blue: 0.25, alpha: 0.06)
                col.setFill()
                UIBezierPath(ovalIn: CGRect(x: c.x - 60, y: c.y - 25, width: 120, height: 50)).fill()
            }
            for i in 0..<9000 {
                let x = CGFloat.random(in: 0...size.width), y = CGFloat.random(in: 0...size.height)
                let light = i % 3 == 0
                (light ? UIColor(white: 1, alpha: CGFloat.random(in: 0.15...0.35))
                       : UIColor(red: 0.55, green: 0.40, blue: 0.22, alpha: CGFloat.random(in: 0.10...0.25))).setFill()
                let d = CGFloat.random(in: 0.5...1.1)
                g.fill(CGRect(x: x, y: y, width: d, height: d))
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

            // ombrelloni e lettini decorativi ai bordi
            func deco(_ c: CGPoint, _ col: UIColor) {
                UIColor(white: 0, alpha: 0.18).setFill()
                UIBezierPath(ovalIn: CGRect(x: c.x - 12, y: c.y - 8, width: 30, height: 26)).fill()
                // lettino
                UIColor(white: 0.97, alpha: 1).setFill()
                UIBezierPath(roundedRect: CGRect(x: c.x - 6, y: c.y + 4, width: 12, height: 24), cornerRadius: 2).fill()
                col.withAlphaComponent(0.8).setFill()
                for k in 0..<4 { UIBezierPath(rect: CGRect(x: c.x - 6, y: c.y + 6 + CGFloat(k) * 6, width: 12, height: 2.5)).fill() }
                // ombrellone visto dall'alto
                for k in 0..<8 {
                    let p = UIBezierPath()
                    p.move(to: c)
                    p.addArc(withCenter: c, radius: 13, startAngle: CGFloat(k) * .pi / 4, endAngle: CGFloat(k + 1) * .pi / 4, clockwise: true)
                    p.close()
                    (k % 2 == 0 ? col : UIColor.white).setFill()
                    p.fill()
                }
                UIColor(white: 0, alpha: 0.35).setStroke()
                let rim = UIBezierPath(ovalIn: CGRect(x: c.x - 13, y: c.y - 13, width: 26, height: 26))
                rim.lineWidth = 1
                rim.stroke()
            }
            deco(CGPoint(x: 18, y: 250), UIColor(red: 1, green: 0.5, blue: 0.2, alpha: 1))
            deco(CGPoint(x: 342, y: 400), UIColor(red: 0.2, green: 0.7, blue: 0.4, alpha: 1))
            deco(CGPoint(x: 20, y: 470), UIColor(red: 0.6, green: 0.3, blue: 0.8, alpha: 1))
            deco(CGPoint(x: 340, y: 110), UIColor(red: 1, green: 0.8, blue: 0.2, alpha: 1))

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

            // passerelle di legno lungo le corsie (dalle torri alla battigia)
            for bx in bridgeXs {
                for (y0, y1) in [(CGFloat(130), ry - 16), (ry + 16, CGFloat(525))] {
                    UIColor(white: 0, alpha: 0.15).setFill()
                    UIBezierPath(rect: CGRect(x: bx - 13, y: y0 + 3, width: 30, height: y1 - y0)).fill()
                    var y = y0
                    var k = 0
                    while y < y1 {
                        let h = min(7, y1 - y)
                        (k % 2 == 0 ? UIColor(red: 0.80, green: 0.62, blue: 0.40, alpha: 1) : UIColor(red: 0.76, green: 0.58, blue: 0.36, alpha: 1)).setFill()
                        UIBezierPath(rect: CGRect(x: bx - 15, y: y, width: 30, height: h - 1)).fill()
                        UIColor(red: 0.55, green: 0.38, blue: 0.20, alpha: 0.6).setFill()
                        UIBezierPath(rect: CGRect(x: bx - 15, y: y + h - 1, width: 30, height: 1)).fill()
                        y += 7
                        k += 1
                    }
                    UIColor(red: 0.50, green: 0.33, blue: 0.17, alpha: 1).setFill()
                    UIBezierPath(rect: CGRect(x: bx - 16, y: y0, width: 2, height: y1 - y0)).fill()
                    UIBezierPath(rect: CGRect(x: bx + 14, y: y0, width: 2, height: y1 - y0)).fill()
                }
            }

            // passerelle sull'acqua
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

            // vignettatura ai bordi
            if let vg = CGGradient(colorsSpace: cs, colors: [UIColor(white: 0, alpha: 0).cgColor, UIColor(white: 0, alpha: 0.28).cgColor] as CFArray, locations: [0.55, 1]) {
                g.drawRadialGradient(vg, startCenter: CGPoint(x: size.width / 2, y: size.height / 2), startRadius: 0,
                                     endCenter: CGPoint(x: size.width / 2, y: size.height / 2), endRadius: size.height * 0.62, options: [.drawsAfterEndLocation])
            }
        }
        let tex = SKTexture(image: img)
        Sprites.cache["arena\(idx)"] = tex
        return tex
    }

    // MARK: Torri

    static func umbrella(radius r: CGFloat, color: UIColor, team forcedTeam: Int? = nil) -> SKNode {
        let team = forcedTeam ?? (color == teamColors[0] ? 0 : 1)
        let n = SKNode()
        let sh = SKShapeNode(ellipseOf: CGSize(width: 58, height: 22))
        sh.fillColor = UIColor(white: 0, alpha: 0.25)
        sh.strokeColor = .clear
        sh.position = CGPoint(x: 4, y: -14)
        n.addChild(sh)
        let sp = SKSpriteNode(texture: Sprites.lifeguardTower(team: team, color: color))
        sp.size = CGSize(width: 64, height: 86)
        sp.position = CGPoint(x: 0, y: 26)
        sp.name = "sprite"
        n.addChild(sp)
        // bandierina che sventola sul tetto
        n.addChild(rect(1.5, 14, fill: UIColor(white: 0.25, alpha: 1), at: CGPoint(x: 0, y: 72)))
        let flag = SKShapeNode(rectOf: CGSize(width: 12, height: 7), cornerRadius: 1)
        flag.fillColor = color
        flag.strokeColor = UIColor(white: 0, alpha: 0.4)
        flag.lineWidth = 0.8
        flag.position = CGPoint(x: 6.5, y: 76)
        flag.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.group([SKAction.scaleX(to: 0.7, duration: 0.3), SKAction.scaleY(to: 1.1, duration: 0.3)]),
            SKAction.group([SKAction.scaleX(to: 1.0, duration: 0.3), SKAction.scaleY(to: 1.0, duration: 0.3)])])))
        n.addChild(flag)
        return n
    }

    static func battleDefense(king: Bool, team: Int, color: UIColor) -> SKNode {
        let building = king ? "comando" : "posto"
        let skin = team == 0 ? Missions.skin : 0
        let variant = skin > 0 ? "skin\(skin)" : "team\(team)"
        guard let texture = Sprites.external("difesa_\(building)_\(variant)") else {
            return king ? kiosk(color: color, team: team) : umbrella(radius: 19, color: color, team: team)
        }
        let node = SKNode()
        let shadow = SKShapeNode(ellipseOf: CGSize(width: king ? 77 : 54, height: king ? 19 : 14))
        shadow.fillColor = UIColor(red: 0.19, green: 0.13, blue: 0.10, alpha: 0.30)
        shadow.strokeColor = .clear
        shadow.position = CGPoint(x: 4, y: -3)
        node.addChild(shadow)
        let model = SKSpriteNode(texture: texture)
        let maximum = CGSize(width: king ? 84 : 66, height: king ? 77 : 78)
        let scale = min(maximum.width / model.size.width, maximum.height / model.size.height)
        model.size = CGSize(width: model.size.width * scale, height: model.size.height * scale)
        model.anchorPoint = CGPoint(x: 0.5, y: 0.08)
        model.name = "sprite"
        node.addChild(model)
        return node
    }

    /// Icona dell'ombrellone visto dall'alto (menu e interfaccia)
    static func umbrellaIcon(radius r: CGFloat, color: UIColor) -> SKNode {
        let team = color == teamColors[0] ? 0 : 1
        let sp = SKSpriteNode(texture: Sprites.umbrella(team: team, radius: r))
        sp.size = CGSize(width: r * 2 + 8, height: r * 2 + 8)
        return sp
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

    static func kiosk(color: UIColor, team forcedTeam: Int? = nil) -> SKNode {
        let team = forcedTeam ?? (color == teamColors[0] ? 0 : 1)
        let n = SKNode()
        let sh = SKShapeNode(ellipseOf: CGSize(width: 80, height: 26))
        sh.fillColor = UIColor(white: 0, alpha: 0.25)
        sh.strokeColor = .clear
        sh.position = CGPoint(x: 4, y: -18)
        n.addChild(sh)
        let sp = SKSpriteNode(texture: Sprites.beachBar(team: team, color: color))
        sp.size = CGSize(width: 86, height: 80)
        sp.position = CGPoint(x: 0, y: 14)
        sp.name = "sprite"
        n.addChild(sp)
        let flag = rect(12, 8, fill: color, at: CGPoint(x: 9, y: 58))
        n.addChild(rect(1.5, 14, fill: UIColor(white: 0.3, alpha: 1), at: CGPoint(x: 2, y: 56)))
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

    /// Che cosa lancia chi attacca da lontano: ogni carta il suo oggetto
    static func projectileKind(source: String, beh: String, isTower: Bool) -> String {
        if isTower { return "drop" }
        func k(_ s: String) -> String? {
            switch s {
            case "scimmia", "cocco": return "coconut"
            case "venditore_anguria": return "melon"
            case "gelataio": return "scoop"
            case "bagnina", "maestra_nuoto": return "buoy"
            case "pistola", "pompiere": return "water"
            case "fotografo", "guardiano_faro": return "flash"
            case "faro", "faro_prismatico": return "light"
            case "sirena", "acquagym", "chitarrista", "animatore", "barista", "dj": return "note"
            case "meccanico": return "wrench"
            case "cavalluccio": return "bubble"
            case "sub": return "harpoon"
            case "pescatore": return "hook"
            case "capitano", "barca_capitano": return "cannon"
            case "pallavolista": return "volley"
            case "beach_soccer": return "soccer"
            case "racchettoni", "maestro_racchettoni": return "ball"
            case "giocoliere": return "juggle"
            case "castello", "fortezza_sabbia", "torre_ombrellone": return "sand"
            case "nonna": return "slipper"
            case "aquilone": return "gust"
            default: return nil
            }
        }
        return k(source) ?? k(beh) ?? "drop"
    }

    /// Che tipo di colpo dà chi attacca da vicino (per l'effetto giusto)
    static func meleeKind(_ id: String) -> String {
        switch id {
        case "granchi", "paguro", "granchione", "aragosta": return "pinch"
        case "squalo", "orca", "foca", "delfino", "pellicano", "gabbiani", "tartaruga": return "bite"
        case "nonna", "re", "balena", "bodybuilder", "polpo": return "smash"
        case "pirata": return "slash"
        case "cuoco", "racchettoni": return "bonk"
        case "moto", "ciclista", "pedalo", "surfista": return "ram"
        case "zanzare": return "sting"
        default: return "punch"
        }
    }

    /// Disegno del proiettile: l'immagine dal server se c'è, altrimenti una forma semplice dello stesso colore
    static func projectileNode(kind: String, team: Int) -> SKNode {
        let sizes: [String: CGFloat] = ["coconut": 15, "scoop": 16, "melon": 18, "buoy": 16, "note": 15, "bubble": 13, "harpoon": 24, "hook": 16,
                                        "cannon": 13, "volley": 15, "soccer": 15, "ball": 10, "juggle": 15, "sand": 13, "drop": 12, "wrench": 16, "slipper": 18, "gust": 18]
        let s = sizes[kind] ?? 12
        if let tex = Sprites.external("proj_" + kind) {
            let sp = SKSpriteNode(texture: tex)
            sp.size = CGSize(width: s, height: s)
            return sp
        }
        let cols: [String: UIColor] = ["coconut": UIColor(red: 0.48, green: 0.29, blue: 0.13, alpha: 1), "scoop": UIColor(red: 1, green: 0.62, blue: 0.76, alpha: 1),
                                       "melon": UIColor(red: 1, green: 0.31, blue: 0.37, alpha: 1), "buoy": UIColor(red: 1, green: 0.48, blue: 0.1, alpha: 1),
                                       "cannon": UIColor(white: 0.15, alpha: 1), "sand": UIColor(red: 0.91, green: 0.76, blue: 0.48, alpha: 1),
                                       "drop": UIColor(red: 0.37, green: 0.78, blue: 0.96, alpha: 1), "bubble": UIColor(red: 0.75, green: 0.94, blue: 1, alpha: 0.7)]
        if let v = vectorProjectile(kind: kind, size: s, team: team) { return v }
        return circle(s * 0.3, fill: cols[kind] ?? teamColors[team], stroke: UIColor(red: 0.23, green: 0.14, blue: 0.09, alpha: 1), width: 1.2)
    }

    /// Proiettili disegnati a mano nel codice: riconoscibili anche senza le immagini del server.
    /// Quelli che puntano (arpione, amo) sono disegnati lungo l'asse x, verso destra.
    static func vectorProjectile(kind: String, size s: CGFloat, team: Int) -> SKNode? {
        let root = SKNode()
        let ink = UIColor(red: 0.2, green: 0.12, blue: 0.08, alpha: 1)
        let r = s * 0.5
        func shape(_ p: CGPath, fill: UIColor, stroke: UIColor = ink, width: CGFloat = 1.1) -> SKShapeNode {
            let n = SKShapeNode(path: p)
            n.fillColor = fill
            n.strokeColor = stroke
            n.lineWidth = width
            n.lineJoin = .round
            n.lineCap = .round
            root.addChild(n)
            return n
        }
        func disc(_ rr: CGFloat, _ c: CGPoint = .zero, fill: UIColor, stroke: UIColor = ink, width: CGFloat = 1.1) -> SKShapeNode {
            return shape(CGPath(ellipseIn: CGRect(x: c.x - rr, y: c.y - rr, width: rr * 2, height: rr * 2), transform: nil), fill: fill, stroke: stroke, width: width)
        }
        func shine(_ rr: CGFloat, _ c: CGPoint) { _ = disc(rr, c, fill: UIColor(white: 1, alpha: 0.75), stroke: .clear, width: 0) }
        func line(_ pts: [CGPoint], color: UIColor, width: CGFloat) {
            let p = CGMutablePath()
            p.addLines(between: pts)
            _ = shape(p, fill: .clear, stroke: color, width: width)
        }
        switch kind {
        case "coconut":
            _ = disc(r * 0.8, fill: UIColor(red: 0.5, green: 0.3, blue: 0.14, alpha: 1))
            for a in [0.6, 1.6, 2.6] as [CGFloat] { _ = disc(r * 0.12, CGPoint(x: cos(a) * r * 0.3, y: sin(a) * r * 0.3), fill: ink, stroke: .clear, width: 0) }
            line([CGPoint(x: -r * 0.5, y: -r * 0.3), CGPoint(x: -r * 0.2, y: -r * 0.55)], color: UIColor(red: 0.7, green: 0.5, blue: 0.3, alpha: 1), width: 1)
        case "scoop":
            let c = [UIColor(red: 1, green: 0.62, blue: 0.76, alpha: 1), UIColor(red: 0.56, green: 0.88, blue: 0.78, alpha: 1), UIColor(red: 1, green: 0.95, blue: 0.75, alpha: 1)]
            let col = c[Int.random(in: 0..<3)]
            let p = CGMutablePath()
            p.addArc(center: .zero, radius: r * 0.75, startAngle: -0.25, endAngle: .pi + 0.25, clockwise: false)
            for i in 0...4 { p.addLine(to: CGPoint(x: -r * 0.72 + CGFloat(i) * r * 0.36, y: -r * (i % 2 == 0 ? 0.25 : 0.5))) }
            p.closeSubpath()
            _ = shape(p, fill: col)
            for (x, y, cc) in [(-0.3, 0.3, UIColor.red), (0.2, 0.45, UIColor.blue), (0.35, 0.05, UIColor(red: 0.1, green: 0.7, blue: 0.2, alpha: 1))] as [(CGFloat, CGFloat, UIColor)] {
                line([CGPoint(x: x * r, y: y * r), CGPoint(x: x * r + 2, y: y * r + 1)], color: cc, width: 1.2)
            }
            shine(r * 0.15, CGPoint(x: -r * 0.35, y: r * 0.45))
        case "melon":
            let p = CGMutablePath()
            p.move(to: CGPoint(x: -r * 0.9, y: -r * 0.2))
            p.addArc(center: CGPoint(x: 0, y: -r * 0.2), radius: r * 0.9, startAngle: .pi, endAngle: 0, clockwise: true)
            p.closeSubpath()
            _ = shape(p, fill: UIColor(red: 0.2, green: 0.62, blue: 0.25, alpha: 1))
            let f = CGMutablePath()
            f.move(to: CGPoint(x: -r * 0.72, y: -r * 0.2))
            f.addArc(center: CGPoint(x: 0, y: -r * 0.2), radius: r * 0.72, startAngle: .pi, endAngle: 0, clockwise: true)
            f.closeSubpath()
            _ = shape(f, fill: UIColor(red: 1, green: 0.32, blue: 0.38, alpha: 1), stroke: .clear, width: 0)
            for x in [-0.35, 0, 0.35] as [CGFloat] { _ = disc(r * 0.07, CGPoint(x: x * r, y: -r * 0.5), fill: ink, stroke: .clear, width: 0) }
        case "buoy":
            _ = disc(r * 0.8, fill: .clear, stroke: ink, width: r * 0.62)
            _ = disc(r * 0.8, fill: .clear, stroke: UIColor(red: 1, green: 0.45, blue: 0.1, alpha: 1), width: r * 0.42)
            for a in [0.4, 2.0, 3.6, 5.2] as [CGFloat] {
                line([CGPoint(x: cos(a) * r * 0.6, y: sin(a) * r * 0.6), CGPoint(x: cos(a) * r, y: sin(a) * r)], color: .white, width: r * 0.3)
            }
        case "note":
            let col = team == 0 ? UIColor(red: 0.35, green: 0.75, blue: 1, alpha: 1) : UIColor(red: 1, green: 0.45, blue: 0.65, alpha: 1)
            let head = shape(CGPath(ellipseIn: CGRect(x: -r * 0.55, y: -r * 0.55, width: r * 0.75, height: r * 0.55), transform: nil), fill: col)
            head.zRotation = 0.35
            line([CGPoint(x: r * 0.15, y: -r * 0.3), CGPoint(x: r * 0.15, y: r * 0.75)], color: ink, width: 1.6)
            line([CGPoint(x: r * 0.15, y: r * 0.75), CGPoint(x: r * 0.6, y: r * 0.4)], color: ink, width: 2)
        case "bubble":
            _ = disc(r * 0.75, fill: UIColor(red: 0.75, green: 0.94, blue: 1, alpha: 0.35), stroke: UIColor(red: 0.85, green: 0.97, blue: 1, alpha: 0.95), width: 1.2)
            let p = CGMutablePath()
            p.addArc(center: .zero, radius: r * 0.5, startAngle: 1.9, endAngle: 2.9, clockwise: false)
            _ = shape(p, fill: .clear, stroke: .white, width: 1.5)
        case "harpoon":
            line([CGPoint(x: -r, y: 0), CGPoint(x: r * 0.55, y: 0)], color: UIColor(red: 0.45, green: 0.3, blue: 0.18, alpha: 1), width: 2.2)
            let t = CGMutablePath()
            t.move(to: CGPoint(x: r, y: 0)); t.addLine(to: CGPoint(x: r * 0.5, y: r * 0.22)); t.addLine(to: CGPoint(x: r * 0.6, y: 0)); t.addLine(to: CGPoint(x: r * 0.5, y: -r * 0.22)); t.closeSubpath()
            _ = shape(t, fill: UIColor(white: 0.82, alpha: 1), width: 0.9)
            line([CGPoint(x: -r, y: 0), CGPoint(x: -r * 0.8, y: r * 0.18)], color: UIColor(red: 1, green: 0.4, blue: 0.3, alpha: 1), width: 1.4)
            line([CGPoint(x: -r, y: 0), CGPoint(x: -r * 0.8, y: -r * 0.18)], color: UIColor(red: 1, green: 0.4, blue: 0.3, alpha: 1), width: 1.4)
        case "hook":
            let p = CGMutablePath()
            p.move(to: CGPoint(x: -r * 0.6, y: r * 0.3))
            p.addLine(to: CGPoint(x: r * 0.4, y: r * 0.3))
            p.addArc(center: CGPoint(x: r * 0.4, y: 0), radius: r * 0.3, startAngle: .pi / 2, endAngle: -.pi / 2 - 0.9, clockwise: true)
            _ = shape(p, fill: .clear, stroke: UIColor(white: 0.75, alpha: 1), width: 1.8)
            _ = disc(r * 0.14, CGPoint(x: -r * 0.6, y: r * 0.3), fill: UIColor(red: 1, green: 0.3, blue: 0.3, alpha: 1), width: 0.6)
        case "cannon":
            _ = disc(r * 0.7, fill: UIColor(white: 0.13, alpha: 1), stroke: .black)
            shine(r * 0.18, CGPoint(x: -r * 0.25, y: r * 0.25))
            line([CGPoint(x: r * 0.45, y: r * 0.45), CGPoint(x: r * 0.7, y: r * 0.75)], color: UIColor(red: 0.6, green: 0.45, blue: 0.3, alpha: 1), width: 1.2)
            _ = disc(r * 0.14, CGPoint(x: r * 0.72, y: r * 0.78), fill: UIColor(red: 1, green: 0.8, blue: 0.2, alpha: 1), stroke: .clear, width: 0)
        case "volley":
            _ = disc(r * 0.8, fill: .white)
            for (a, c) in [(0.0, UIColor(red: 1, green: 0.8, blue: 0.1, alpha: 1)), (2.1, UIColor(red: 0.2, green: 0.45, blue: 0.95, alpha: 1)), (4.2, UIColor(red: 1, green: 0.8, blue: 0.1, alpha: 1))] as [(CGFloat, UIColor)] {
                let p = CGMutablePath()
                p.addArc(center: CGPoint(x: cos(a) * r * 0.75, y: sin(a) * r * 0.75), radius: r * 0.6, startAngle: a + 1.9, endAngle: a + 4.4, clockwise: false)
                _ = shape(p, fill: .clear, stroke: c, width: 1.6)
            }
        case "soccer":
            _ = disc(r * 0.8, fill: .white)
            let p = CGMutablePath()
            for i in 0..<5 {
                let a = CGFloat(i) / 5 * 2 * .pi + .pi / 2
                let q = CGPoint(x: cos(a) * r * 0.3, y: sin(a) * r * 0.3)
                if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
                line([CGPoint(x: cos(a) * r * 0.3, y: sin(a) * r * 0.3), CGPoint(x: cos(a) * r * 0.75, y: sin(a) * r * 0.75)], color: ink, width: 0.8)
            }
            p.closeSubpath()
            _ = shape(p, fill: ink, width: 0.5)
        case "ball":
            _ = disc(r * 0.8, fill: UIColor(red: 0.85, green: 1, blue: 0.25, alpha: 1), width: 0.8)
            let p = CGMutablePath()
            p.addArc(center: CGPoint(x: -r * 0.9, y: 0), radius: r * 0.7, startAngle: -0.9, endAngle: 0.9, clockwise: false)
            _ = shape(p, fill: .clear, stroke: .white, width: 1)
        case "juggle":
            // birillo da giocoliere
            let b = CGMutablePath()
            b.addEllipse(in: CGRect(x: -r * 0.35, y: -r * 0.8, width: r * 0.7, height: r * 1.0))
            _ = shape(b, fill: .white)
            line([CGPoint(x: 0, y: r * 0.15), CGPoint(x: 0, y: r * 0.85)], color: ink, width: r * 0.32)
            line([CGPoint(x: 0, y: r * 0.15), CGPoint(x: 0, y: r * 0.85)], color: .white, width: r * 0.18)
            line([CGPoint(x: -r * 0.33, y: -r * 0.35), CGPoint(x: r * 0.33, y: -r * 0.35)], color: UIColor(red: 1, green: 0.3, blue: 0.3, alpha: 1), width: 2)
        case "sand":
            let p = CGMutablePath()
            for i in 0..<9 {
                let a = CGFloat(i) / 9 * 2 * .pi
                let rr = r * (i % 2 == 0 ? 0.72 : 0.52)
                let q = CGPoint(x: cos(a) * rr, y: sin(a) * rr)
                if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
            }
            p.closeSubpath()
            _ = shape(p, fill: UIColor(red: 0.93, green: 0.79, blue: 0.5, alpha: 1), stroke: UIColor(red: 0.6, green: 0.45, blue: 0.25, alpha: 1))
            for _ in 0..<4 { _ = disc(0.8, CGPoint(x: CGFloat.random(in: -r * 0.3...r * 0.3), y: CGFloat.random(in: -r * 0.3...r * 0.3)), fill: UIColor(red: 0.65, green: 0.5, blue: 0.3, alpha: 1), stroke: .clear, width: 0) }
        case "drop":
            // palloncino d'acqua delle torri
            let col = team == 0 ? UIColor(red: 0.35, green: 0.72, blue: 1, alpha: 1) : UIColor(red: 1, green: 0.42, blue: 0.5, alpha: 1)
            _ = disc(r * 0.7, fill: col, width: 1)
            let k = CGMutablePath()
            k.move(to: CGPoint(x: -r * 0.15, y: -r * 0.95)); k.addLine(to: CGPoint(x: 0, y: -r * 0.65)); k.addLine(to: CGPoint(x: r * 0.15, y: -r * 0.95)); k.closeSubpath()
            _ = shape(k, fill: col, width: 0.8)
            shine(r * 0.18, CGPoint(x: -r * 0.25, y: r * 0.25))
        case "wrench":
            line([CGPoint(x: -r * 0.7, y: -r * 0.7), CGPoint(x: r * 0.35, y: r * 0.35)], color: ink, width: r * 0.42)
            line([CGPoint(x: -r * 0.7, y: -r * 0.7), CGPoint(x: r * 0.35, y: r * 0.35)], color: UIColor(white: 0.78, alpha: 1), width: r * 0.26)
            let h = CGMutablePath()
            h.addArc(center: CGPoint(x: r * 0.5, y: r * 0.5), radius: r * 0.38, startAngle: -0.6, endAngle: 3.9 - 1.6, clockwise: false)
            _ = shape(h, fill: .clear, stroke: UIColor(white: 0.78, alpha: 1), width: r * 0.26)
        case "slipper":
            let col = team == 0 ? UIColor(red: 0.25, green: 0.6, blue: 1, alpha: 1) : UIColor(red: 1, green: 0.4, blue: 0.7, alpha: 1)
            _ = shape(CGPath(roundedRect: CGRect(x: -r * 0.45, y: -r * 0.9, width: r * 0.9, height: r * 1.8), cornerWidth: r * 0.42, cornerHeight: r * 0.5, transform: nil), fill: col)
            line([CGPoint(x: -r * 0.42, y: -r * 0.1), CGPoint(x: 0, y: r * 0.45), CGPoint(x: r * 0.42, y: -r * 0.1)], color: .white, width: 2)
        case "gust":
            // folata di vento: tre riccioli bianchi
            for (k, rr) in [(0, 0.75), (1, 0.5), (2, 0.28)] as [(Int, CGFloat)] {
                let p = CGMutablePath()
                p.addArc(center: .zero, radius: r * rr, startAngle: CGFloat(k) * 2.1, endAngle: CGFloat(k) * 2.1 + 4.2, clockwise: false)
                _ = shape(p, fill: .clear, stroke: UIColor(white: 1, alpha: 0.95 - CGFloat(k) * 0.15), width: 1.8)
            }
        default:
            return nil
        }
        return root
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
            // ombra morbida a terra (alone chiaro + nucleo più scuro); per chi vola è più in basso e più tenue
            let sh = SKNode()
            sh.name = "shadow"
            let shadow = Sprites.make("lido-contact-shadow", CGSize(width: 64, height: 64)) { g, size in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                let colors = [UIColor(white: 0.06, alpha: 0.42), UIColor(white: 0.09, alpha: 0.19), .clear]
                if let gradient = Sprites.gradient(colors, [0, 0.54, 1]) {
                    g.drawRadialGradient(gradient, startCenter: center, startRadius: 0,
                                         endCenter: center, endRadius: 32, options: [])
                }
            }
            let contact = SKSpriteNode(texture: shadow)
            contact.size = CGSize(width: r * 3, height: r * 1.3)
            contact.alpha = d.flying ? 0.55 : 1
            if d.count > 1 {
                contact.size.width *= 1.18
                let core = SKShapeNode(ellipseOf: CGSize(width: r * 1.9, height: r * 0.64))
                core.fillColor = UIColor(white: 0.06, alpha: 0.34)
                core.strokeColor = .clear
                sh.addChild(core)
            }
            sh.addChild(contact)
            sh.position = CGPoint(x: 2, y: d.flying ? -r * 2.4 : -r * 0.75)
            sh.zPosition = -2
            n.addChild(sh)
            // Il segno della squadra lascia visibile la sabbia sotto i piedi.
            let mark = CGMutablePath()
            mark.move(to: CGPoint(x: -r * 0.94, y: -r * 0.10))
            mark.addQuadCurve(to: CGPoint(x: r * 0.94, y: -r * 0.10),
                              control: CGPoint(x: 0, y: -r * 0.80))
            let ring = SKShapeNode(path: mark)
            ring.lineCap = .round
            ring.strokeColor = teamColors[team].withAlphaComponent(0.9)
            ring.lineWidth = d.flying ? 1.5 : 1.9
            ring.position = CGPoint(x: 0, y: -r * 0.72)
            ring.name = "ring"
            n.addChild(ring)
        }
        let size = Sprites.canvas(for: d)
        if d.id == "gabbiani", Sprites.external("lido_gabbiani") == nil {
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
        let k: CGFloat = d.isBuilding || d.isSpell ? 1.2 : 1.4
        sprite.size = CGSize(width: size.width * k, height: size.height * k)
        sprite.position = CGPoint(x: 0, y: d.isSpell ? 0 : r * 0.25)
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
