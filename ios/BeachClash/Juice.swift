import SpriteKit
import UIKit

/// Effetti grafici della partita: arena viva, luce, impronte, crepe delle torri,
/// interfaccia animata, numeri dei danni e rallentatore finale.
extension GameScene {

    // MARK: - Arena viva

    func buildAmbience() {
        // luce che cambia durante la partita (mattino → mezzogiorno → tramonto)
        let tint = SKSpriteNode(color: UIColor(red: 1, green: 0.85, blue: 0.55, alpha: 1), size: CGSize(width: W, height: H - arenaBottom))
        tint.position = CGPoint(x: W / 2, y: arenaBottom + (H - arenaBottom) / 2)
        tint.zPosition = 55
        tint.alpha = 0.06
        tint.name = "dayTint"
        stage.addChild(tint)
        lightTint = tint

        // ombrelloni decorativi ai bordi che ondeggiano al vento (bianco-giallo, diversi dalle torri)
        let spots: [(CGFloat, CGFloat, Bool)] = [(6, 262, false), (W - 6, 300, true), (6, 590, false), (W - 6, 560, true), (6, 400, false), (W - 6, 480, true)]
        for (i, s) in spots.enumerated() {
            let u = decoUmbrella(radius: 11, colors: i % 2 == 0 ? [UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 1), .white] : [UIColor(red: 0.3, green: 0.8, blue: 0.75, alpha: 1), .white])
            u.position = CGPoint(x: s.0, y: s.1)
            u.zPosition = 4
            u.xScale = s.2 ? -1 : 1
            arena.addChild(u)
            let sway = SKAction.sequence([SKAction.rotate(toAngle: 0.08, duration: 1.6 + Double(i) * 0.15), SKAction.rotate(toAngle: -0.06, duration: 1.6 + Double(i) * 0.15)])
            sway.timingMode = .easeInEaseOut
            u.run(SKAction.repeatForever(sway))
        }

        // risacca: la schiuma avanza sulla sabbia e si ritira
        run(SKAction.repeatForever(SKAction.sequence([SKAction.wait(forDuration: 1.1, withRange: 0.8), SKAction.run { [weak self] in
            self?.shoreWave()
        }])), withKey: "shore")

        // schizzi intorno ai piloni dei ponti
        run(SKAction.repeatForever(SKAction.sequence([SKAction.wait(forDuration: 0.7, withRange: 0.5), SKAction.run { [weak self] in
            guard let self = self else { return }
            let bx = bridgeXs.randomElement() ?? 80
            let side: CGFloat = Bool.random() ? -1 : 1
            let ring = SKShapeNode(ellipseOf: CGSize(width: 10, height: 4))
            ring.strokeColor = UIColor(white: 1, alpha: 0.8)
            ring.lineWidth = 1.2
            ring.fillColor = .clear
            ring.position = CGPoint(x: bx + side * 31, y: riverY + CGFloat.random(in: -8...8))
            ring.zPosition = 2.6
            self.arena.addChild(ring)
            ring.run(SKAction.sequence([SKAction.group([SKAction.scale(to: 2.4, duration: 0.8), SKAction.fadeOut(withDuration: 0.8)]), SKAction.removeFromParent()]))
        }])), withKey: "bridgeSplash")

        // gabbiani veri che attraversano il cielo (con la loro ombra)
        run(SKAction.repeatForever(SKAction.sequence([SKAction.wait(forDuration: 9, withRange: 8), SKAction.run { [weak self] in
            self?.flyingGull()
        }])), withKey: "gulls")

        // granchietti che corrono di lato sulla sabbia, lungo i bordi
        run(SKAction.repeatForever(SKAction.sequence([SKAction.wait(forDuration: 11, withRange: 8), SKAction.run { [weak self] in
            self?.decoCrab()
        }])), withKey: "crabs")
    }

    func decoUmbrella(radius r: CGFloat, colors: [UIColor]) -> SKNode {
        let n = SKNode()
        let pole = SKShapeNode(rectOf: CGSize(width: 1.6, height: r * 1.6))
        pole.fillColor = UIColor(white: 0.92, alpha: 1)
        pole.strokeColor = .clear
        pole.position = CGPoint(x: 0, y: r * 0.6)
        n.addChild(pole)
        let sh = SKShapeNode(ellipseOf: CGSize(width: r * 2.2, height: r * 0.8))
        sh.fillColor = UIColor(white: 0, alpha: 0.16)
        sh.strokeColor = .clear
        sh.position = CGPoint(x: r * 0.5, y: -r * 0.2)
        sh.zPosition = -1
        n.addChild(sh)
        let canopy = SKNode()
        canopy.position = CGPoint(x: 0, y: r * 1.4)
        for k in 0..<6 {
            let p = CGMutablePath()
            let a0 = CGFloat.pi * CGFloat(k) / 6, a1 = CGFloat.pi * CGFloat(k + 1) / 6
            p.move(to: .zero)
            p.addArc(center: .zero, radius: r, startAngle: a0, endAngle: a1, clockwise: false)
            p.closeSubpath()
            let s = SKShapeNode(path: p)
            s.fillColor = colors[k % colors.count]
            s.strokeColor = UIColor(red: 0.25, green: 0.18, blue: 0.12, alpha: 0.7)
            s.lineWidth = 0.8
            s.yScale = 0.62
            canopy.addChild(s)
        }
        n.addChild(canopy)
        return n
    }

    func shoreWave() {
        let up = Bool.random()
        let y0 = riverY + (up ? 13 : -13)
        let x0 = CGFloat.random(in: 10...(W - 50))
        let w = CGFloat.random(in: 40...90)
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 0, y: 0))
        p.addQuadCurve(to: CGPoint(x: w, y: 0), control: CGPoint(x: w / 2, y: up ? 7 : -7))
        let foam = SKShapeNode(path: p)
        foam.strokeColor = UIColor(white: 1, alpha: 0.9)
        foam.lineWidth = 2
        foam.lineCap = .round
        foam.position = CGPoint(x: x0, y: y0)
        foam.zPosition = 2.4
        foam.alpha = 0
        // non sopra le passerelle
        if bridgeXs.contains(where: { abs($0 - (x0 + w / 2)) < 30 + w / 2 }) { return }
        arena.addChild(foam)
        let dir: CGFloat = up ? 1 : -1
        let go = SKAction.moveBy(x: 0, y: dir * 7, duration: 0.9)
        go.timingMode = .easeOut
        let back = SKAction.moveBy(x: 0, y: -dir * 7, duration: 1.0)
        back.timingMode = .easeIn
        // segno bagnato lasciato sulla sabbia
        let wet = SKShapeNode(path: p)
        wet.strokeColor = UIColor(red: 0.55, green: 0.45, blue: 0.3, alpha: 0.25)
        wet.lineWidth = 3
        wet.position = CGPoint(x: x0, y: y0 + dir * 7)
        wet.zPosition = 2.3
        wet.alpha = 0
        foam.run(SKAction.sequence([SKAction.group([SKAction.fadeIn(withDuration: 0.3), go]),
                                    SKAction.run { [weak self] in
                                        self?.arena.addChild(wet)
                                        wet.run(SKAction.sequence([SKAction.fadeIn(withDuration: 0.1), SKAction.wait(forDuration: 0.6), SKAction.fadeOut(withDuration: 1.2), SKAction.removeFromParent()]))
                                    },
                                    SKAction.group([back, SKAction.fadeOut(withDuration: 1.0)]), SKAction.removeFromParent()]))
    }

    func flyingGull() {
        let goingRight = Bool.random()
        let y = CGFloat.random(in: arenaBottom + 120...H - 40)
        let bird = SKNode()
        bird.zPosition = 96
        let body = SKShapeNode(ellipseOf: CGSize(width: 9, height: 4))
        body.fillColor = .white
        body.strokeColor = UIColor(white: 0.3, alpha: 1)
        body.lineWidth = 0.8
        bird.addChild(body)
        for sx in [-1.0, 1.0] as [CGFloat] {
            let wp = CGMutablePath()
            wp.move(to: .zero)
            wp.addQuadCurve(to: CGPoint(x: sx * 11, y: 2), control: CGPoint(x: sx * 5, y: 6))
            let wing = SKShapeNode(path: wp)
            wing.strokeColor = UIColor(white: 0.25, alpha: 1)
            wing.lineWidth = 1.8
            wing.lineCap = .round
            bird.addChild(wing)
            let flap = SKAction.sequence([SKAction.scaleY(to: -0.6, duration: 0.18), SKAction.scaleY(to: 1, duration: 0.18)])
            wing.run(SKAction.repeatForever(SKAction.sequence([flap, flap, SKAction.wait(forDuration: 0.5)])))
        }
        let shadow = SKShapeNode(ellipseOf: CGSize(width: 14, height: 4))
        shadow.fillColor = UIColor(white: 0, alpha: 0.15)
        shadow.strokeColor = .clear
        shadow.zPosition = 38
        let sx0: CGFloat = goingRight ? -30 : W + 30
        let sx1: CGFloat = goingRight ? W + 30 : -30
        let dy = CGFloat.random(in: -60...60)
        bird.position = CGPoint(x: sx0, y: y)
        shadow.position = CGPoint(x: sx0 + 18, y: y - 44)
        arena.addChild(shadow)
        fx.addChild(bird)
        let dur = Double.random(in: 4.5...6.5)
        bird.run(SKAction.sequence([SKAction.move(to: CGPoint(x: sx1, y: y + dy), duration: dur), SKAction.removeFromParent()]))
        shadow.run(SKAction.sequence([SKAction.move(to: CGPoint(x: sx1 + 18, y: y + dy - 44), duration: dur), SKAction.removeFromParent()]))
    }

    func decoCrab() {
        let crab = SKNode()
        let body = SKShapeNode(ellipseOf: CGSize(width: 8, height: 5))
        body.fillColor = UIColor(red: 0.95, green: 0.35, blue: 0.25, alpha: 1)
        body.strokeColor = UIColor(red: 0.45, green: 0.12, blue: 0.08, alpha: 1)
        body.lineWidth = 0.8
        crab.addChild(body)
        for sx in [-1.0, 1.0] as [CGFloat] {
            let claw = Art.circle(1.6, fill: UIColor(red: 0.95, green: 0.35, blue: 0.25, alpha: 1), stroke: UIColor(red: 0.45, green: 0.12, blue: 0.08, alpha: 1), width: 0.6)
            claw.position = CGPoint(x: sx * 5, y: 2.5)
            crab.addChild(claw)
            for k in 0..<2 {
                let leg = SKShapeNode(rectOf: CGSize(width: 3, height: 0.8))
                leg.fillColor = UIColor(red: 0.6, green: 0.2, blue: 0.12, alpha: 1)
                leg.strokeColor = .clear
                leg.position = CGPoint(x: sx * 4.5, y: -0.8 - CGFloat(k) * 1.4)
                leg.zRotation = sx * 0.4
                crab.addChild(leg)
            }
        }
        for sx in [-1.5, 1.5] as [CGFloat] {
            let eye = Art.circle(0.8, fill: .black)
            eye.position = CGPoint(x: sx, y: 3)
            crab.addChild(eye)
        }
        // corre lungo la riva, lontano dalle corsie centrali
        let top = Bool.random()
        let y = riverY + (top ? CGFloat.random(in: 22...40) : -CGFloat.random(in: 22...40))
        let fromLeft = Bool.random()
        let x0: CGFloat = fromLeft ? -10 : W + 10
        let x1: CGFloat = fromLeft ? W + 10 : -10
        crab.position = CGPoint(x: x0, y: y)
        crab.zPosition = 4.5
        arena.addChild(crab)
        let dur = Double.random(in: 5...8)
        crab.run(SKAction.repeatForever(SKAction.sequence([SKAction.moveBy(x: 0, y: 1, duration: 0.07), SKAction.moveBy(x: 0, y: -1, duration: 0.07)])))
        // a metà strada si ferma un attimo e poi riparte
        let mid = CGPoint(x: (x0 + x1) / 2 + CGFloat.random(in: -60...60), y: y)
        crab.run(SKAction.sequence([SKAction.move(to: mid, duration: dur * 0.5), SKAction.wait(forDuration: 0.8),
                                    SKAction.move(to: CGPoint(x: x1, y: y), duration: dur * 0.5), SKAction.removeFromParent()]))
    }

    /// Colore della luce in base al tempo: mattino caldo, mezzogiorno chiaro, tramonto quando il ghiacciolo raddoppia
    func updateLighting(dt: CGFloat) {
        guard let tint = lightTint else { return }
        let sunset = overtime || timeLeft < 60
        let target: (UIColor, CGFloat)
        if sunset {
            target = (overtime ? UIColor(red: 0.95, green: 0.35, blue: 0.45, alpha: 1) : UIColor(red: 1, green: 0.5, blue: 0.25, alpha: 1), 0.17)
        } else if timeLeft > 150 {
            target = (UIColor(red: 1, green: 0.9, blue: 0.6, alpha: 1), 0.07)
        } else {
            target = (UIColor(red: 1, green: 0.95, blue: 0.8, alpha: 1), 0.02)
        }
        let k = min(1, dt * 0.6)
        tint.alpha += (target.1 - tint.alpha) * k
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        tint.color.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        target.0.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        tint.color = UIColor(red: r1 + (r2 - r1) * k, green: g1 + (g2 - g1) * k, blue: b1 + (b2 - b1) * k, alpha: 1)
    }

    // MARK: - Unità: ombre a terra, impronte, scie

    /// Ombra ferma a terra anche quando il personaggio saltella camminando
    func groundShadow(_ e: Entity) {
        guard let art = e.art, let sh = art.childNode(withName: "shadow") else { return }
        let lift = art.position.y
        sh.position.y = e.shadowBaseY - lift
        let k = max(0.7, 1 - lift * 0.05)
        sh.xScale = k
        sh.yScale = k
    }

    func updateTrail(_ e: Entity) {
        guard !e.isStructure, !e.flying, e.moving, e.lastStep != .zero else { e.lastStep = e.pos; return }
        let d = hypot(e.pos.x - e.lastStep.x, e.pos.y - e.lastStep.y)
        let inWater = lifeguardTrial == nil && abs(e.pos.y - riverY) < 15 && !bridgeXs.contains(where: { abs($0 - e.pos.x) < 28 })
        let vehicle = Art.meleeKind(e.id) == "ram"
        let gap: CGFloat = vehicle ? 12 : (inWater ? 10 : max(7, e.radius * 0.9))
        guard d >= gap else { return }
        let dir = CGPoint(x: (e.pos.x - e.lastStep.x) / d, y: (e.pos.y - e.lastStep.y) / d)
        e.lastStep = e.pos
        e.stepSide = -e.stepSide
        if inWater {
            let ring = SKShapeNode(ellipseOf: CGSize(width: e.radius * 1.6, height: e.radius * 0.6))
            ring.strokeColor = UIColor(white: 1, alpha: 0.75)
            ring.lineWidth = 1.2
            ring.fillColor = .clear
            ring.position = CGPoint(x: e.pos.x, y: e.pos.y - e.radius * 0.6)
            ring.zPosition = 2.7
            arena.addChild(ring)
            ring.run(SKAction.sequence([SKAction.group([SKAction.scale(to: 1.8, duration: 0.6), SKAction.fadeOut(withDuration: 0.6)]), SKAction.removeFromParent()]))
        } else if vehicle {
            let dust = Art.circle(CGFloat.random(in: 2.5...4), fill: UIColor(red: 0.85, green: 0.75, blue: 0.55, alpha: 0.6))
            dust.position = CGPoint(x: e.pos.x - dir.x * e.radius, y: e.pos.y - dir.y * e.radius - e.radius * 0.5)
            dust.zPosition = 5
            arena.addChild(dust)
            dust.run(SKAction.sequence([SKAction.group([SKAction.scale(to: 2.2, duration: 0.5), SKAction.fadeOut(withDuration: 0.5),
                                                        SKAction.moveBy(x: -dir.x * 6, y: 4, duration: 0.5)]), SKAction.removeFromParent()]))
            // traccia delle ruote
            let track = SKShapeNode(rectOf: CGSize(width: 6, height: 1.4), cornerRadius: 0.7)
            track.fillColor = UIColor(red: 0.5, green: 0.4, blue: 0.25, alpha: 0.3)
            track.strokeColor = .clear
            track.zRotation = atan2(dir.y, dir.x)
            track.position = CGPoint(x: e.pos.x, y: e.pos.y - e.radius * 0.7)
            track.zPosition = 3.5
            arena.addChild(track)
            track.run(SKAction.sequence([SKAction.wait(forDuration: 1.2), SKAction.fadeOut(withDuration: 1.2), SKAction.removeFromParent()]))
        } else {
            // impronta sulla sabbia, alternando piede destro e sinistro
            let perp = CGPoint(x: -dir.y, y: dir.x)
            let fp = SKShapeNode(ellipseOf: CGSize(width: max(2.4, e.radius * 0.3), height: max(1.4, e.radius * 0.18)))
            fp.fillColor = UIColor(red: 0.45, green: 0.33, blue: 0.2, alpha: 0.28)
            fp.strokeColor = .clear
            fp.zRotation = atan2(dir.y, dir.x)
            fp.position = CGPoint(x: e.pos.x + perp.x * e.stepSide * e.radius * 0.25, y: e.pos.y - e.radius * 0.7 + perp.y * e.stepSide * e.radius * 0.25)
            fp.zPosition = 3.5
            arena.addChild(fp)
            fp.run(SKAction.sequence([SKAction.wait(forDuration: 1.4), SKAction.fadeOut(withDuration: 1.4), SKAction.removeFromParent()]))
        }
    }

    // MARK: - Torri: crepe, schegge, crollo

    func updateTowerDamage(_ t: Entity) {
        guard t.isTower, !t.dead, let art = t.art else { return }
        let ratio = t.hp / t.maxHp
        let level = ratio < 0.33 ? 2 : (ratio < 0.66 ? 1 : 0)
        guard level > t.crackLevel else { return }
        t.crackLevel = level
        let h = t.radius * 2.6
        // crepe a zig-zag disegnate sopra la torre
        for _ in 0..<(level == 1 ? 2 : 3) {
            let p = CGMutablePath()
            var q = CGPoint(x: CGFloat.random(in: -t.radius * 0.6...t.radius * 0.6), y: CGFloat.random(in: h * 0.35...h * 0.85))
            p.move(to: q)
            for _ in 0..<4 {
                q = CGPoint(x: q.x + CGFloat.random(in: -5...5), y: q.y - CGFloat.random(in: 3...7))
                p.addLine(to: q)
            }
            let crack = SKShapeNode(path: p)
            crack.strokeColor = UIColor(red: 0.15, green: 0.1, blue: 0.07, alpha: 0.85)
            crack.lineWidth = level == 1 ? 1.2 : 1.8
            crack.lineJoin = .miter
            crack.zPosition = 20
            crack.alpha = 0
            art.addChild(crack)
            crack.run(SKAction.fadeIn(withDuration: 0.15))
        }
        chips(from: t, count: 8)
        if level == 2 {
            // fumo che esce dalla torre molto danneggiata
            let smoke = SKAction.repeatForever(SKAction.sequence([SKAction.wait(forDuration: 0.45, withRange: 0.3), SKAction.run { [weak self, weak t] in
                guard let self = self, let t = t, !t.dead else { return }
                let s = Art.circle(CGFloat.random(in: 4...7), fill: UIColor(white: 0.45, alpha: 0.45))
                s.position = CGPoint(x: t.pos.x + CGFloat.random(in: -8...8), y: t.pos.y + t.radius * 2)
                s.zPosition = 74
                self.fx.addChild(s)
                s.run(SKAction.sequence([SKAction.group([SKAction.moveBy(x: CGFloat.random(in: -6...10), y: 30, duration: 1.4),
                                                         SKAction.scale(to: 2, duration: 1.4), SKAction.fadeOut(withDuration: 1.4)]), SKAction.removeFromParent()]))
            }]))
            t.node.run(smoke, withKey: "smoke")
        }
    }

    /// Schegge che saltano via dalla torre
    func chips(from t: Entity, count: Int) {
        for _ in 0..<count {
            let c = SKShapeNode(rectOf: CGSize(width: CGFloat.random(in: 2...4), height: CGFloat.random(in: 2...3.5)))
            c.fillColor = t.isKing ? UIColor(red: 0.85, green: 0.7, blue: 0.5, alpha: 1) : UIColor(red: 0.95, green: 0.9, blue: 0.82, alpha: 1)
            c.strokeColor = UIColor(red: 0.3, green: 0.2, blue: 0.12, alpha: 0.8)
            c.lineWidth = 0.5
            c.position = CGPoint(x: t.pos.x + CGFloat.random(in: -t.radius * 0.6...t.radius * 0.6), y: t.pos.y + t.radius * 1.6)
            c.zPosition = 75
            fx.addChild(c)
            let up = SKAction.moveBy(x: CGFloat.random(in: -14...14), y: CGFloat.random(in: 8...18), duration: 0.18)
            up.timingMode = .easeOut
            let dn = SKAction.moveBy(x: CGFloat.random(in: -6...6), y: -t.radius * 1.8, duration: 0.3)
            dn.timingMode = .easeIn
            c.run(SKAction.sequence([SKAction.group([SKAction.sequence([up, dn]), SKAction.rotate(byAngle: CGFloat.random(in: -6...6), duration: 0.48)]),
                                     SKAction.wait(forDuration: 0.6), SKAction.fadeOut(withDuration: 0.4), SKAction.removeFromParent()]))
        }
    }

    /// Crollo in sabbia: mucchio che si forma, sabbia che cola e grande nuvola di polvere
    func collapseFX(_ t: Entity) {
        t.node.removeAction(forKey: "smoke")
        let r = t.radius
        let mound = SKShapeNode(ellipseOf: CGSize(width: r * 2.8, height: r * 1.3))
        mound.fillColor = UIColor(red: 0.9, green: 0.76, blue: 0.5, alpha: 1)
        mound.strokeColor = UIColor(red: 0.62, green: 0.48, blue: 0.3, alpha: 1)
        mound.lineWidth = 1.5
        mound.position = CGPoint(x: t.pos.x, y: t.pos.y - r * 0.2)
        mound.zPosition = 5
        mound.yScale = 0.05
        world.addChild(mound)
        mound.run(SKAction.sequence([SKAction.wait(forDuration: 0.15), SKAction.scaleY(to: 1, duration: 0.45)]))
        for k in 0..<5 {
            let dot = Art.circle(CGFloat.random(in: 1...1.8), fill: UIColor(red: 0.65, green: 0.5, blue: 0.3, alpha: 1))
            dot.position = CGPoint(x: CGFloat.random(in: -r...r), y: CGFloat.random(in: -r * 0.3...r * 0.3))
            dot.alpha = 0
            mound.addChild(dot)
            dot.run(SKAction.sequence([SKAction.wait(forDuration: 0.5 + Double(k) * 0.03), SKAction.fadeIn(withDuration: 0.2)]))
        }
        for k in 0..<26 {
            let g = Art.circle(CGFloat.random(in: 1.5...3), fill: UIColor(red: 0.93, green: 0.8, blue: 0.55, alpha: 1))
            g.position = CGPoint(x: t.pos.x + CGFloat.random(in: -r...r), y: t.pos.y + r * CGFloat.random(in: 1.2...2.6))
            g.zPosition = 76
            fx.addChild(g)
            let fall = SKAction.moveBy(x: CGFloat.random(in: -r * 1.2...r * 1.2), y: -(g.position.y - t.pos.y) + CGFloat.random(in: -4...4), duration: Double.random(in: 0.35...0.6))
            fall.timingMode = .easeIn
            g.run(SKAction.sequence([SKAction.wait(forDuration: Double(k) * 0.012), fall, SKAction.fadeOut(withDuration: 0.4), SKAction.removeFromParent()]))
        }
        dustRing(at: t.pos, radius: r * 2.4)
        for k in 0..<10 {
            let a = CGFloat(k) / 10 * .pi * 2
            let d = Art.circle(CGFloat.random(in: 7...12), fill: UIColor(red: 0.92, green: 0.82, blue: 0.62, alpha: 0.6))
            d.position = t.pos
            d.zPosition = 77
            d.setScale(0.4)
            fx.addChild(d)
            let out = SKAction.moveBy(x: cos(a) * r * 2.2, y: sin(a) * r * 1.2 + 6, duration: 0.7)
            out.timingMode = .easeOut
            d.run(SKAction.sequence([SKAction.group([out, SKAction.scale(to: 1.6, duration: 0.7), SKAction.fadeOut(withDuration: 0.9)]), SKAction.removeFromParent()]))
        }
    }

    // MARK: - Rallentatore

    func startSlowMo(_ seconds: CGFloat) {
        slowMoT = seconds
        stage.speed = 0.3
        let flashN = SKSpriteNode(color: .white, size: CGSize(width: W, height: H))
        flashN.position = CGPoint(x: W / 2, y: H / 2)
        flashN.zPosition = 95
        flashN.alpha = 0.55
        addChild(flashN)
        flashN.run(SKAction.sequence([SKAction.fadeOut(withDuration: 0.35), SKAction.removeFromParent()]))
    }

    /// Ritorna il dt da usare (rallentato durante il rallentatore)
    func slowMoDt(_ dt: CGFloat) -> CGFloat {
        guard slowMoT > 0 else { return dt }
        slowMoT -= dt
        if slowMoT <= 0 { stage.speed = 1 }
        return dt * 0.3
    }

    // MARK: - Numeri dei danni

    func damageText(_ amount: CGFloat, at p: CGPoint, onMine: Bool) {
        let big = amount >= 150
        let size: CGFloat = big ? 17 : (amount >= 60 ? 13 : 11)
        let fill: UIColor = big ? UIColor(red: 1, green: 0.8, blue: 0.2, alpha: 1)
            : (onMine ? UIColor(red: 1, green: 0.75, blue: 0.75, alpha: 1) : .white)
        let n = SKNode()
        n.position = p
        n.zPosition = 86
        let text = "\(Int(amount))"
        // bordo scuro: copie spostate tutto intorno
        for (dx, dy) in [(-1.2, 0.0), (1.2, 0.0), (0.0, -1.2), (0.0, 1.2), (-1, -1), (1, -1), (-1, 1), (1, 1)] as [(CGFloat, CGFloat)] {
            let o = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            o.text = text
            o.fontSize = size
            o.fontColor = UIColor(red: 0.12, green: 0.06, blue: 0.05, alpha: 1)
            o.verticalAlignmentMode = .center
            o.position = CGPoint(x: dx, y: dy)
            n.addChild(o)
        }
        let l = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        l.text = text
        l.fontSize = size
        l.fontColor = fill
        l.verticalAlignmentMode = .center
        l.zPosition = 1
        n.addChild(l)
        fx.addChild(n)
        n.setScale(big ? 0.4 : 0.7)
        let pop = SKAction.scale(to: big ? 1.25 : 1, duration: 0.08)
        let rise = SKAction.moveBy(x: CGFloat.random(in: -6...6), y: big ? 26 : 18, duration: 0.65)
        rise.timingMode = .easeOut
        n.run(SKAction.sequence([pop, SKAction.group([rise, SKAction.sequence([SKAction.scale(to: 1, duration: 0.1), SKAction.wait(forDuration: 0.3), SKAction.fadeOut(withDuration: 0.25)])]),
                                 SKAction.removeFromParent()]))
    }

    // MARK: - Interfaccia: elisir e carte

    func buildElixirExtras() {
        // bollicina che galleggia sul bordo del ghiacciolo che si riempie
        let tip = SKNode()
        tip.zPosition = 4
        for k in 0..<3 {
            let b = Art.circle(CGFloat(2 - Double(k) * 0.5), fill: UIColor(white: 1, alpha: 0.7))
            b.position = CGPoint(x: -3, y: CGFloat(k) * 4 - 4)
            tip.addChild(b)
            b.run(SKAction.repeatForever(SKAction.sequence([SKAction.moveBy(x: 0, y: 3, duration: 0.4 + Double(k) * 0.1),
                                                            SKAction.moveBy(x: 0, y: -3, duration: 0.4 + Double(k) * 0.1)])))
        }
        let wave = SKShapeNode(rectOf: CGSize(width: 3, height: 14), cornerRadius: 1.5)
        wave.fillColor = UIColor(white: 1, alpha: 0.55)
        wave.strokeColor = .clear
        tip.addChild(wave)
        wave.run(SKAction.repeatForever(SKAction.sequence([SKAction.scaleX(to: 1.6, duration: 0.3), SKAction.scaleX(to: 0.8, duration: 0.3)])))
        tip.position = CGPoint(x: 73, y: 104)
        ui.addChild(tip)
        elixirTip = tip
        // alone quando il ghiacciolo è pieno
        let glow = SKShapeNode(rectOf: CGSize(width: 282, height: 24), cornerRadius: 12)
        glow.strokeColor = UIColor(red: 1, green: 0.6, blue: 0.85, alpha: 1)
        glow.lineWidth = 2
        glow.glowWidth = 5
        glow.fillColor = .clear
        glow.position = CGPoint(x: 70 + 138, y: 104)
        glow.zPosition = 0
        glow.alpha = 0
        ui.addChild(glow)
        elixirGlow = glow
    }

    func updateElixirExtras() {
        let w = 270 * elixir[0] / 10
        elixirTip?.position.x = 73 + w
        elixirTip?.isHidden = w < 4 || elixir[0] >= 10
        let full = elixir[0] >= 10
        if let g = elixirGlow {
            if full && g.action(forKey: "pulse") == nil {
                g.run(SKAction.repeatForever(SKAction.sequence([SKAction.fadeAlpha(to: 1, duration: 0.35), SKAction.fadeAlpha(to: 0.35, duration: 0.35)])), withKey: "pulse")
            } else if !full && g.action(forKey: "pulse") != nil {
                g.removeAction(forKey: "pulse")
                g.alpha = 0
            }
        }
        // carte: velo scuro che si ritira man mano che l'elisir arriva, salto quando diventano giocabili
        if cardReady.count != 4 { cardReady = [Bool](repeating: false, count: 4) }
        for (i, slot) in cardSlots.enumerated() where i < hands[0].count {
            let cost = CGFloat(hands[0][i].cost)
            let ready = elixir[0] >= cost
            var veil = slot.childNode(withName: "veil") as? SKSpriteNode
            if veil == nil {
                let v = SKSpriteNode(color: UIColor(red: 0.05, green: 0.08, blue: 0.15, alpha: 0.55), size: CGSize(width: 68, height: 86))
                v.anchorPoint = CGPoint(x: 0.5, y: 0)
                v.position = CGPoint(x: 0, y: -43)
                v.zPosition = 30
                v.name = "veil"
                slot.addChild(v)
                veil = v
            }
            let missing = max(0, min(1, (cost - elixir[0]) / max(cost, 1)))
            veil?.size = CGSize(width: 68, height: 86 * missing)
            veil?.isHidden = missing <= 0
            if ready && !cardReady[i] && phase == .playing && countdown <= 0 {
                slot.run(SKAction.sequence([SKAction.moveBy(x: 0, y: 5, duration: 0.08), SKAction.moveBy(x: 0, y: -5, duration: 0.12)]), withKey: "ready")
                let glint = SKSpriteNode(color: UIColor(white: 1, alpha: 0.6), size: CGSize(width: 10, height: 100))
                glint.zRotation = 0.35
                glint.position = CGPoint(x: -40, y: 0)
                glint.zPosition = 31
                let crop = SKCropNode()
                let mask = SKSpriteNode(color: .white, size: CGSize(width: 68, height: 86))
                crop.maskNode = mask
                crop.zPosition = 31
                crop.addChild(glint)
                slot.addChild(crop)
                glint.run(SKAction.sequence([SKAction.moveTo(x: 40, duration: 0.3)]))
                crop.run(SKAction.sequence([SKAction.wait(forDuration: 0.35), SKAction.removeFromParent()]))
            }
            cardReady[i] = ready
        }
    }

    // MARK: - Fine partita

    func endFlourish(won: Bool?, myCrowns: Int) {
        guard let o = overlay else { return }
        o.childNode(withName: "ovUmb")?.removeFromParent()
        let cy = H / 2 + 212
        if won == true {
            // raggi di sole che girano dietro il titolo
            let rays = SKNode()
            rays.position = CGPoint(x: W / 2, y: H / 2 + 165)
            rays.zPosition = 0.5
            for k in 0..<12 {
                let p = CGMutablePath()
                p.move(to: .zero)
                let a = CGFloat(k) / 12 * .pi * 2
                p.addLine(to: CGPoint(x: cos(a - 0.12) * 140, y: sin(a - 0.12) * 140))
                p.addLine(to: CGPoint(x: cos(a + 0.12) * 140, y: sin(a + 0.12) * 140))
                p.closeSubpath()
                let s = SKShapeNode(path: p)
                s.fillColor = UIColor(red: 1, green: 0.9, blue: 0.5, alpha: 0.13)
                s.strokeColor = .clear
                rays.addChild(s)
            }
            rays.alpha = 0
            o.insertChild(rays, at: min(2, o.children.count))
            rays.run(SKAction.group([SKAction.fadeIn(withDuration: 0.5), SKAction.repeatForever(SKAction.rotate(byAngle: .pi * 2, duration: 18))]))
        }
        // tre corone: quelle vinte arrivano una alla volta
        for k in 0..<3 {
            let c = SKSpriteNode(texture: Sprites.crown(team: 0))
            c.size = CGSize(width: 40, height: 31)
            c.position = CGPoint(x: W / 2 + CGFloat(k - 1) * 54, y: cy)
            c.zPosition = 3
            let earned = k < myCrowns
            c.alpha = earned ? 0 : 0.22
            c.colorBlendFactor = earned ? 0 : 1
            c.color = UIColor(white: 0.2, alpha: 1)
            o.addChild(c)
            if earned {
                c.setScale(2.4)
                c.run(SKAction.sequence([SKAction.wait(forDuration: 0.35 + Double(k) * 0.3),
                                         SKAction.group([SKAction.fadeIn(withDuration: 0.12), SKAction.scale(to: 1, duration: 0.18)]),
                                         SKAction.run { [weak self] in
                                             guard let self = self else { return }
                                             Sfx.play("coin", on: self, minGap: 0.05)
                                             self.starBurstUI(at: c.position, in: o)
                                         },
                                         SKAction.scale(to: 1.12, duration: 0.08), SKAction.scale(to: 1, duration: 0.1)]))
            }
        }
        // testo e pulsanti entrano dopo
        overlayBody?.alpha = 0
        overlayBody?.run(SKAction.sequence([SKAction.wait(forDuration: 0.5), SKAction.fadeIn(withDuration: 0.4)]))
        var i = 0
        for child in o.children where child.name?.hasPrefix("btn") == true {
            child.alpha = 0
            child.position.y -= 30
            let go = SKAction.moveBy(x: 0, y: 30, duration: 0.3)
            go.timingMode = .easeOut
            child.run(SKAction.sequence([SKAction.wait(forDuration: 0.9 + Double(i) * 0.15), SKAction.group([SKAction.fadeIn(withDuration: 0.25), go])]))
            i += 1
        }
    }

    func starBurstUI(at p: CGPoint, in parent: SKNode) {
        for k in 0..<8 {
            let a = CGFloat(k) / 8 * .pi * 2
            let s = Art.circle(2.4, fill: UIColor(red: 1, green: 0.9, blue: 0.4, alpha: 1))
            s.position = p
            s.zPosition = 4
            parent.addChild(s)
            s.run(SKAction.sequence([SKAction.group([SKAction.moveBy(x: cos(a) * 26, y: sin(a) * 26, duration: 0.35), SKAction.fadeOut(withDuration: 0.35)]),
                                     SKAction.removeFromParent()]))
        }
    }
}
