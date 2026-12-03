import SpriteKit
import UIKit

/// Meteo, colpi di scena e modalità speciali (Nemesi, Lidi) dentro la partita.
extension GameScene {

    // MARK: - Preparazione

    /// Chiamata da startGame dopo aver preparato i mazzi
    func setupSpice() {
        eventDone = false
        weatherNodes.forEach { $0.removeFromParent() }
        weatherNodes = []
        removeAction(forKey: "windFx")
        var w = Meteo.today
        elixirRate = 1
        scheduledEvent = nil
        switch GameScene.mode {
        case .normal:
            break
        case .nemesis:
            let ids = Nemesis.deck().compactMap { Cards.byId($0) }
            if ids.count == 8 { hands[1] = Array(ids.shuffled().prefix(4)); queues[1] = Array(ids.dropFirst(4)).shuffled() }
            botProfile.attackLeft = Nemesis.attackLeft
            botProfile.aggression = max(botProfile.aggression, 0.7)
            botLevel = min(Levels.maxLevel, botLevel + 1)
        case .lido(let i):
            let l = Campaign.lidi[i]
            w = l.weather
            elixirRate = l.elixir
            scheduledEvent = l.event
            botLevel = max(1, min(Levels.maxLevel, botLevel + l.botBonus))
            let cards = l.deck.compactMap { Cards.byId($0) }
            if cards.count == 8 { let s = cards.shuffled(); hands[1] = Array(s.prefix(4)); queues[1] = Array(s.dropFirst(4)) }
        }
        weather = w
        if w == .afa { elixirRate *= 0.85 }
        windX = w == .vento ? (Bool.random() ? 34 : -34) : 0
        riverHalf = w == .marea ? 24 : 15
        buildWeatherVisuals()
        // presentazione dopo il "VIA!"
        var intro: [String] = []
        if w != .sole { intro.append(Meteo.emoji(w) + " " + Meteo.name(w) + ": " + Meteo.rule(w)) }
        switch GameScene.mode {
        case .nemesis: intro.insert("😈 \(Nemesis.name): \"\(Nemesis.line("inizio"))\"", at: 0)
        case .lido(let i): intro.insert("🏝️ \(Campaign.lidi[i].name) · \(Campaign.lidi[i].rival)", at: 0)
        default: break
        }
        for (k, t) in intro.enumerated() {
            run(SKAction.sequence([SKAction.wait(forDuration: 2.4 + Double(k) * 2.9), SKAction.run { [weak self] in self?.flash(t) }]))
        }
    }

    func buildWeatherVisuals() {
        let top = SKNode()
        top.zPosition = 54
        stage.addChild(top)
        weatherNodes.append(top)
        switch weather {
        case .marea:
            // acqua che invade la sabbia ai lati del fiume (non sui ponti)
            for side in [-1.0, 1.0] as [CGFloat] {
                let edges: [CGFloat] = [0] + bridgeXs.flatMap { [$0 - 30, $0 + 30] } + [W]
                var k = 0
                while k + 1 < edges.count {
                    let x0 = edges[k], x1 = edges[k + 1]
                    if x1 - x0 > 4 {
                        let water = CGMutablePath()
                        let near = riverY + side * 13
                        let far = riverY + side * 22
                        water.move(to: CGPoint(x: x0, y: near))
                        water.addLine(to: CGPoint(x: x0, y: far))
                        for x in stride(from: x0, to: x1, by: 3) {
                            water.addLine(to: CGPoint(x: x, y: far + side * (1.3 * sin(x * 0.12) + 0.7 * cos(x * 0.23))))
                        }
                        water.addLine(to: CGPoint(x: x1, y: far))
                        water.addLine(to: CGPoint(x: x1, y: near))
                        water.closeSubpath()
                        let band = SKShapeNode(path: water)
                        band.fillColor = UIColor(red: 0.19, green: 0.72, blue: 0.75, alpha: 0.29)
                        band.strokeColor = .clear
                        band.zPosition = 2.2
                        arena.addChild(band)
                        weatherNodes.append(band)
                        band.run(SKAction.repeatForever(SKAction.sequence([SKAction.fadeAlpha(to: 0.75, duration: 1.3), SKAction.fadeAlpha(to: 1, duration: 1.3)])))
                    }
                    k += 2
                }
            }
        case .nebbia:
            // banchi di nebbia sulla metà avversaria
            for k in 0..<5 {
                let f = SKShapeNode(ellipseOf: CGSize(width: CGFloat.random(in: 160...240), height: CGFloat.random(in: 50...80)))
                f.fillColor = UIColor(white: 0.95, alpha: 0.28)
                f.strokeColor = .clear
                f.position = CGPoint(x: CGFloat.random(in: 0...W), y: riverY + 40 + CGFloat(k) * 45)
                top.addChild(f)
                let dx = CGFloat.random(in: 30...60)
                f.run(SKAction.repeatForever(SKAction.sequence([SKAction.moveBy(x: dx, y: 0, duration: 6), SKAction.moveBy(x: -dx, y: 0, duration: 6)])))
            }
        case .vento:
            // folate che attraversano l'arena nella direzione del vento
            run(SKAction.repeatForever(SKAction.sequence([SKAction.wait(forDuration: 0.25), SKAction.run { [weak self] in
                guard let self = self else { return }
                let l = SKShapeNode(rectOf: CGSize(width: CGFloat.random(in: 18...40), height: 1.4), cornerRadius: 0.7)
                l.fillColor = UIColor(white: 1, alpha: 0.55)
                l.strokeColor = .clear
                let fromLeft = self.windX > 0
                l.position = CGPoint(x: fromLeft ? -30 : W + 30, y: CGFloat.random(in: arenaBottom + 20...H - 20))
                l.zPosition = 54
                self.stage.addChild(l)
                l.run(SKAction.sequence([SKAction.moveBy(x: fromLeft ? W + 60 : -(W + 60), y: CGFloat.random(in: -10...10), duration: 1.1), SKAction.removeFromParent()]))
            }])), withKey: "windFx")
        case .afa:
            lightTint?.color = UIColor(red: 1, green: 0.55, blue: 0.25, alpha: 1)
            for _ in 0..<10 {
                let h = SKShapeNode(rectOf: CGSize(width: 2, height: CGFloat.random(in: 20...40)), cornerRadius: 1)
                h.fillColor = UIColor(white: 1, alpha: 0.12)
                h.strokeColor = .clear
                h.position = CGPoint(x: CGFloat.random(in: 0...W), y: CGFloat.random(in: arenaBottom...H))
                top.addChild(h)
                h.run(SKAction.repeatForever(SKAction.sequence([SKAction.moveBy(x: 0, y: 30, duration: 2), SKAction.moveBy(x: 0, y: -30, duration: 0)])))
            }
        case .sole:
            break
        }
    }

    // MARK: - Durante la partita

    func updateSpice(dt: CGFloat) {
        // nebbia: le truppe avversarie nella loro metà si intravedono appena
        if weather == .nebbia {
            for e in entities where e.team == 1 && !e.dead && !e.isStructure && e.id != "medusa" && e.id != "riccio" {
                e.art?.alpha = e.pos.y > riverY + 10 ? 0.22 : 1
            }
        }
        // colpo di scena a metà partita (una volta)
        if !eventDone && !overtime && timeLeft < 100 && countdown <= 0 {
            eventDone = true
            triggerEvent(scheduledEvent ?? ["cocco", "ondata", "gabbiano"].randomElement()!)
        }
        if let v = coconutVendor, !v.isHidden { checkVendor() }
    }

    func triggerEvent(_ kind: String) {
        switch kind {
        case "cocco": eventCoconut()
        case "ondata": eventWave()
        default: eventGull()
        }
    }

    /// Passa il venditore di cocco lungo il fiume: la prima squadra che lo tocca con una truppa prende 2 ghiaccioli
    func eventCoconut() {
        banner("COLPO DI SCENA!", color: UIColor(red: 1, green: 0.8, blue: 0.3, alpha: 1), hold: 0.6)
        flash("🥥 Passa il venditore di cocco: tocca il carretto per +2 ghiaccioli!")
        let v = SKNode()
        let cart = SKShapeNode(rectOf: CGSize(width: 26, height: 14), cornerRadius: 3)
        cart.fillColor = UIColor(red: 0.75, green: 0.5, blue: 0.28, alpha: 1)
        cart.strokeColor = UIColor(red: 0.3, green: 0.18, blue: 0.1, alpha: 1)
        cart.lineWidth = 1.5
        v.addChild(cart)
        for dx in [-8.0, 0, 8] as [CGFloat] {
            let c = Art.vectorProjectile(kind: "coconut", size: 10, team: 0) ?? SKNode()
            c.position = CGPoint(x: dx, y: 10)
            v.addChild(c)
        }
        let umb = SKShapeNode(ellipseOf: CGSize(width: 34, height: 12))
        umb.fillColor = UIColor(red: 0.2, green: 0.7, blue: 0.4, alpha: 1)
        umb.strokeColor = UIColor(red: 0.1, green: 0.3, blue: 0.15, alpha: 1)
        umb.position = CGPoint(x: 0, y: 26)
        v.addChild(umb)
        let wheel = Art.circle(4, fill: UIColor(white: 0.25, alpha: 1))
        wheel.position = CGPoint(x: 0, y: -8)
        v.addChild(wheel)
        v.position = CGPoint(x: -30, y: riverY + 2)
        v.zPosition = 45
        world.addChild(v)
        coconutVendor = v
        v.run(SKAction.repeatForever(SKAction.sequence([SKAction.moveBy(x: 0, y: 1.5, duration: 0.15), SKAction.moveBy(x: 0, y: -1.5, duration: 0.15)])), withKey: "bob")
        v.run(SKAction.sequence([SKAction.moveTo(x: W + 30, duration: 9), SKAction.run { [weak self] in
            self?.coconutVendor?.removeFromParent(); self?.coconutVendor = nil
        }]), withKey: "walk")
    }

    func checkVendor() {
        guard let v = coconutVendor else { return }
        let p = v.position
        if let e = entities.first(where: { !$0.dead && !$0.isStructure && dist($0.pos, p) < 24 + $0.radius }) {
            elixir[e.team] = min(10, elixir[e.team] + 2)
            Sfx.play("coin", on: self)
            floatText("+2 🧊", at: CGPoint(x: p.x, y: p.y + 30), color: e.team == 0 ? UIColor(red: 0.5, green: 0.9, blue: 1, alpha: 1) : UIColor(red: 1, green: 0.5, blue: 0.55, alpha: 1))
            flash(e.team == 0 ? "🥥 Cocco preso! +2 ghiaccioli per te." : "🥥 L'avversario ha preso il cocco: +2 ghiaccioli per lui.")
            starBurst(at: p, color: UIColor(red: 1, green: 0.9, blue: 0.4, alpha: 1), n: 6, size: 1.4)
            v.removeAction(forKey: "walk")
            v.run(SKAction.sequence([SKAction.group([SKAction.fadeOut(withDuration: 0.3), SKAction.scale(to: 0.3, duration: 0.3)]), SKAction.removeFromParent()]))
            coconutVendor = nil
        }
    }

    /// Un'ondata dal mare spinge tutte le truppe indietro verso casa
    func eventWave() {
        banner("COLPO DI SCENA!", color: UIColor(red: 0.5, green: 0.85, blue: 1, alpha: 1), hold: 0.6)
        flash("🌊 Arriva un'ondata: tutti indietro!")
        Sfx.play("splash", on: self)
        waveCrestFX(at: CGPoint(x: W / 2, y: riverY + 60), width: W, height: 120, up: true)
        waveCrestFX(at: CGPoint(x: W / 2, y: riverY - 60), width: W, height: 120, up: false)
        shake(3)
        for e in entities where !e.dead && !e.isStructure && !e.flying {
            let dir: CGFloat = e.team == 0 ? -1 : 1
            e.pushV = CGPoint(x: 0, y: dir * 45 / 0.35)
            e.pushT = 0.35
            e.stun = max(e.stun, 0.4)
        }
    }

    /// Un gabbiano ruba una carta dalla mano di entrambi (finisce in fondo al mazzo)
    func eventGull() {
        banner("COLPO DI SCENA!", color: UIColor(white: 1, alpha: 1), hold: 0.6)
        var stolen: String?
        for team in 0..<2 where !hands[team].isEmpty && !queues[team].isEmpty {
            let i = Int.random(in: 0..<hands[team].count)
            let c = hands[team][i]
            hands[team][i] = queues[team].removeFirst()
            queues[team].append(c)
            if team == 0 { stolen = c.name; if selected == i { clearSelection() } }
        }
        refreshHand()
        flash("🐦 Un gabbiano ladro ha rubato " + (stolen.map { "la tua carta \($0)" } ?? "una carta") + "! Tornerà in fondo al mazzo.")
        // il gabbiano attraversa la mano
        let g = SKNode()
        let body = SKShapeNode(ellipseOf: CGSize(width: 16, height: 8))
        body.fillColor = .white
        body.strokeColor = UIColor(white: 0.3, alpha: 1)
        g.addChild(body)
        for sx in [-1.0, 1.0] as [CGFloat] {
            let wp = CGMutablePath(); wp.move(to: .zero); wp.addQuadCurve(to: CGPoint(x: sx * 18, y: 4), control: CGPoint(x: sx * 8, y: 12))
            let wing = SKShapeNode(path: wp)
            wing.strokeColor = UIColor(white: 0.3, alpha: 1)
            wing.lineWidth = 2.5
            g.addChild(wing)
            wing.run(SKAction.repeatForever(SKAction.sequence([SKAction.scaleY(to: -0.5, duration: 0.12), SKAction.scaleY(to: 1, duration: 0.12)])))
        }
        let card = SKShapeNode(rectOf: CGSize(width: 14, height: 18), cornerRadius: 2)
        card.fillColor = UIColor(red: 1, green: 0.9, blue: 0.6, alpha: 1)
        card.strokeColor = UIColor(red: 0.4, green: 0.25, blue: 0.1, alpha: 1)
        card.position = CGPoint(x: 0, y: -12)
        g.addChild(card)
        g.position = CGPoint(x: -30, y: 70)
        g.zPosition = 120
        addChild(g)
        let path = CGMutablePath()
        path.move(to: CGPoint(x: -30, y: 70))
        path.addQuadCurve(to: CGPoint(x: W + 30, y: H - 80), control: CGPoint(x: W / 2, y: 40))
        g.run(SKAction.sequence([SKAction.follow(path, asOffset: false, orientToPath: false, duration: 2.2), SKAction.removeFromParent()]))
        Sfx.play("pop", on: self)
    }

    // MARK: - Fine partita

    /// Esiti delle avventure (nemesi, lidi, giallo, pronostico, figurine): righe da aggiungere al riepilogo
    func spiceEndGame(winnerTeam: Int?) -> String {
        var out: [String] = []
        let won: Bool? = winnerTeam == nil ? nil : winnerTeam == 0
        switch GameScene.mode {
        case .normal:
            Nemesis.observe(left: laneL, right: laneR, plays: matchPlays[0])
        case .nemesis:
            Nemesis.record(nemesisWon: won.map { !$0 })
            out.append("😈 \(Nemesis.name): \"\(Nemesis.line(won == true ? "sconfitta" : "vittoria"))\"")
            if won == true { Missions.coins += 60; out.append("Nemesi battuta: +60 🐚") }
        case .lido(let i):
            if won == true && i == Campaign.progress {
                Campaign.progress = i + 1
                let r = Campaign.reward(i)
                Missions.coins += r.coins
                Levels.addCopies(r.cardId, r.copies)
                out.append("🏝️ \(Campaign.lidi[i].name) conquistato! +\(r.coins) 🐚 e \(r.copies) copie di \(Cards.byId(r.cardId)?.name ?? r.cardId)")
                Campaign.refreshStory(i + 1)
            } else if won == true {
                out.append("🏝️ Hai difeso \(Campaign.lidi[i].name).")
            } else {
                out.append("🏝️ \(Campaign.lidi[i].rival) resiste. Riprova!")
            }
        }
        if won == true, let clue = Giallo.onWin() { out.append(clue) }
        if let bet = Pronostico.settle(lostLeft: lostLeft, lostRight: lostRight, myCrowns: crowns[0], leak: leak, won: won) { out.append(bet) }
        let used = Double(overtime ? 180 + (60 - timeLeft) : 180 - timeLeft)
        if let s = Album.consider(won: won, myCrowns: crowns[0], lostTower: lostLeft || lostRight, overtime: overtime, secondsUsed: used,
                                  vsAehtra: GameScene.aehtraDeck != nil, mode: GameScene.mode, weather: weather) {
            out.append("📒 Nuova figurina: \(s.emoji) \(s.title)")
        }
        return out.isEmpty ? "" : "\n\n" + out.joined(separator: "\n")
    }
}
