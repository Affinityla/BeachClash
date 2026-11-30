import SpriteKit
import UIKit

/// Pannelli delle avventure nel menu (schermata Battaglia)
extension MenuScene {

    // MARK: - Pulsanti nella schermata Battaglia

    func buildAdventureButtons() {
        func pillBtn(_ text: String, _ name: String, _ p: CGPoint, _ w: CGFloat, _ color: UIColor, badge: Bool = false) {
            let b = SKShapeNode(rectOf: CGSize(width: w, height: 26), cornerRadius: 13)
            b.fillColor = color.withAlphaComponent(0.92)
            b.strokeColor = UIColor(red: 0.13, green: 0.10, blue: 0.12, alpha: 1)
            b.lineWidth = 2
            b.position = p
            b.name = name
            b.zPosition = 8
            content.addChild(b)
            let l = outlinedLabel(text, size: 11, fill: .white, thickness: 1.1)
            l.position = CGPoint(x: 0, y: -1)
            l.name = name
            b.addChild(l)
            if badge {
                let dot = Art.circle(5, fill: UIColor(red: 1, green: 0.25, blue: 0.25, alpha: 1), stroke: .white, width: 1.2)
                dot.position = CGPoint(x: w / 2 - 3, y: 10)
                dot.name = name
                b.addChild(dot)
                dot.run(SKAction.repeatForever(SKAction.sequence([SKAction.scale(to: 1.3, duration: 0.4), SKAction.scale(to: 1, duration: 0.4)])))
            }
        }
        let g = Giallo.current
        let merc = Mercante.today
        pillBtn("🗺 Lidi \(Campaign.progress)/\(Campaign.lidi.count)", "btnLidi", CGPoint(x: 44, y: 500), 82, UIColor(red: 0.15, green: 0.6, blue: 0.75, alpha: 1))
        pillBtn("😈 Nemesi", "btnNemesi", CGPoint(x: 44, y: 468), 82, UIColor(red: 0.7, green: 0.2, blue: 0.3, alpha: 1))
        pillBtn("🔍 Giallo", "btnGiallo", CGPoint(x: W - 44, y: 500), 82, UIColor(red: 0.35, green: 0.3, blue: 0.6, alpha: 1),
                badge: !g.solved && !g.failed && g.unlocked > 1)
        pillBtn("📒 Album \(Album.stickers.count)", "btnAlbum", CGPoint(x: W - 44, y: 468), 82, UIColor(red: 0.85, green: 0.55, blue: 0.15, alpha: 1))
        let w = Meteo.today
        pillBtn("\(Meteo.emoji(w)) \(Meteo.name(w))", "btnMeteo", CGPoint(x: 52, y: 566), 96, UIColor(red: 0.25, green: 0.5, blue: 0.85, alpha: 1))
        pillBtn("🧔 Mercante", "btnMercante", CGPoint(x: W - 52, y: 566), 96, UIColor(red: 0.45, green: 0.32, blue: 0.2, alpha: 1),
                badge: !merc.sold && !merc.offended)
        // pronostico sopra il tasto Battaglia
        let bet = Pronostico.accepted
        let pl = SKLabelNode(fontNamed: "AvenirNext-Bold")
        pl.text = String(Pronostico.phrase.prefix(64))
        pl.fontSize = 10.5
        pl.fontColor = UIColor(red: 0.85, green: 0.8, blue: 1, alpha: 1)
        pl.position = CGPoint(x: W / 2, y: 316)
        pl.name = "btnBet"
        pl.zPosition = 8
        content.addChild(pl)
        let pb = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        pb.text = bet ? "✓ Hai puntato \(Pronostico.stake) 🐚 che si sbaglia" : "Tocca per puntare \(Pronostico.stake) 🐚 che si sbaglia (vinci il doppio)"
        pb.fontSize = 9.5
        pb.fontColor = bet ? UIColor(red: 0.5, green: 1, blue: 0.6, alpha: 1) : UIColor(red: 1, green: 0.85, blue: 0.4, alpha: 1)
        pb.position = CGPoint(x: W / 2, y: 302)
        pb.name = "btnBet"
        pb.zPosition = 8
        content.addChild(pb)
    }

    /// Prepara i testi di Aehtra (una volta, in background)
    func refreshAdventures() {
        Meteo.refresh()
        Giallo.refresh()
        _ = Mercante.today
        Mercante.greet()
        _ = Pronostico.kind
        Campaign.refreshStory(Campaign.progress)
        if UserDefaults.standard.string(forKey: "nem_lines") == nil && UserDefaults.standard.dictionary(forKey: "nem_lines") == nil {
            Nemesis.refresh(result: nil)
        }
    }

    func startMatch(_ mode: MatchMode) {
        GameScene.mode = mode
        GameScene.aehtraDeck = nil
        GameScene.aehtraPlan = nil
        let game = GameScene(size: size)
        game.scaleMode = scaleMode
        game.backgroundColor = backgroundColor
        view?.presentScene(game, transition: SKTransition.doorsOpenHorizontal(withDuration: 0.7))
    }

    // MARK: - Pannello generico

    func advPanel(_ title: String, height: CGFloat, color: UIColor) -> SKNode {
        infoOverlay?.removeFromParent()
        let o = SKNode()
        o.zPosition = 60
        let dim = SKSpriteNode(color: UIColor(white: 0, alpha: 0.62), size: CGSize(width: W, height: H))
        dim.position = CGPoint(x: W / 2, y: H / 2)
        o.addChild(dim)
        let panel = SKShapeNode(rectOf: CGSize(width: 336, height: height), cornerRadius: 20)
        panel.fillColor = UIColor(red: 0.05, green: 0.12, blue: 0.2, alpha: 0.98)
        panel.strokeColor = color
        panel.lineWidth = 3
        panel.position = CGPoint(x: W / 2, y: H / 2)
        o.addChild(panel)
        let t = outlinedLabel(title, size: 19, fill: color, thickness: 1.7)
        t.position = CGPoint(x: W / 2, y: H / 2 + height / 2 - 30)
        o.addChild(t)
        addChild(o)
        infoOverlay = o
        o.alpha = 0
        o.run(SKAction.fadeIn(withDuration: 0.15))
        return o
    }

    func advText(_ text: String, at p: CGPoint, size: CGFloat = 12, width: CGFloat = 296, color: UIColor = .white, in o: SKNode) -> SKLabelNode {
        let l = SKLabelNode(fontNamed: "AvenirNext-Medium")
        l.text = text
        l.fontSize = size
        l.fontColor = color
        l.numberOfLines = 0
        l.preferredMaxLayoutWidth = width
        l.verticalAlignmentMode = .top
        l.position = p
        o.addChild(l)
        return l
    }

    // MARK: - Campagna

    func showLidi() {
        let o = advPanel("🗺 LA COSTA DA CONQUISTARE", height: 600, color: UIColor(red: 0.4, green: 0.85, blue: 1, alpha: 1))
        let prog = Campaign.progress
        for (i, l) in Campaign.lidi.enumerated() {
            let y = H / 2 + 238 - CGFloat(i) * 44
            let done = i < prog, open = i == prog
            let row = SKShapeNode(rectOf: CGSize(width: 306, height: 38), cornerRadius: 10)
            row.fillColor = done ? UIColor(red: 0.15, green: 0.45, blue: 0.25, alpha: 0.9) : (open ? UIColor(red: 0.15, green: 0.4, blue: 0.6, alpha: 0.95) : UIColor(white: 1, alpha: 0.06))
            row.strokeColor = open ? UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 1) : UIColor(white: 1, alpha: 0.2)
            row.lineWidth = open ? 2 : 1
            row.position = CGPoint(x: W / 2, y: y)
            row.name = (done || open) ? "advLido\(i)" : nil
            o.addChild(row)
            if open { row.run(SKAction.repeatForever(SKAction.sequence([SKAction.scale(to: 1.02, duration: 0.5), SKAction.scale(to: 1, duration: 0.5)]))) }
            let n = SKLabelNode(fontNamed: "AvenirNext-Bold")
            n.text = (done ? "✓ " : (open ? "▶ " : "🔒 ")) + "\(i + 1). \(l.name)"
            n.fontSize = 12.5
            n.fontColor = (done || open) ? .white : UIColor(white: 1, alpha: 0.4)
            n.horizontalAlignmentMode = .left
            n.verticalAlignmentMode = .center
            n.position = CGPoint(x: W / 2 - 145, y: y + 6)
            n.name = row.name
            o.addChild(n)
            let s = SKLabelNode(fontNamed: "AvenirNext-Medium")
            s.text = (done || open) ? "\(l.rival) · \(Meteo.emoji(l.weather)) \(Meteo.name(l.weather))" + (l.elixir > 1 ? " · ghiaccioli veloci" : "") + (l.elixir < 1 ? " · ghiaccioli lenti" : "") : "Conquista il lido precedente"
            s.fontSize = 9.5
            s.fontColor = UIColor(white: 1, alpha: (done || open) ? 0.75 : 0.35)
            s.horizontalAlignmentMode = .left
            s.verticalAlignmentMode = .center
            s.position = CGPoint(x: W / 2 - 145, y: y - 9)
            s.name = row.name
            o.addChild(s)
        }
        if prog >= Campaign.lidi.count {
            _ = advText("👑 Sei il re della costa! Puoi rigiocare ogni lido.", at: CGPoint(x: W / 2, y: H / 2 - 222), size: 12, color: UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 1), in: o)
        }
    }

    func showLidoIntro(_ i: Int) {
        let l = Campaign.lidi[i]
        let o = advPanel("🏝️ " + l.name.uppercased(), height: 400, color: UIColor(red: 0.4, green: 0.85, blue: 1, alpha: 1))
        _ = advText("Rivale: \(l.rival)", at: CGPoint(x: W / 2, y: H / 2 + 150), size: 14, color: UIColor(red: 1, green: 0.85, blue: 0.4, alpha: 1), in: o)
        _ = advText(Campaign.story(i), at: CGPoint(x: W / 2, y: H / 2 + 122), size: 12.5, in: o)
        var rules = ["\(Meteo.emoji(l.weather)) \(Meteo.name(l.weather)): \(Meteo.rule(l.weather))"]
        if l.elixir != 1 { rules.append(l.elixir > 1 ? "🧊 Ghiaccioli più veloci" : "🧊 Ghiaccioli più lenti") }
        if let e = l.event { rules.append(["cocco": "🥥 Passerà il venditore di cocco", "ondata": "🌊 Arriverà un'ondata", "gabbiano": "🐦 Occhio al gabbiano ladro"][e] ?? "") }
        if l.botBonus > 0 { rules.append("⬆ Avversario di \(l.botBonus) livell\(l.botBonus == 1 ? "o" : "i") più forte") }
        _ = advText(rules.joined(separator: "\n"), at: CGPoint(x: W / 2, y: H / 2 + 20), size: 11.5, color: UIColor(red: 0.75, green: 0.9, blue: 1, alpha: 1), in: o)
        if i == Campaign.progress {
            let r = Campaign.reward(i)
            _ = advText("Premio: \(r.coins) 🐚 e \(r.copies) copie di \(Cards.byId(r.cardId)?.name ?? r.cardId)", at: CGPoint(x: W / 2, y: H / 2 - 82), size: 11.5, color: UIColor(red: 0.6, green: 1, blue: 0.6, alpha: 1), in: o)
        }
        let go = chunkyButton("SFIDA!", name: "advLidoGo\(i)", color: UIColor(red: 1, green: 0.42, blue: 0.3, alpha: 1), size: CGSize(width: 170, height: 46), fontSize: 18)
        go.position = CGPoint(x: W / 2, y: H / 2 - 150)
        o.addChild(go)
    }

    // MARK: - Nemesi

    func showNemesis() {
        let o = advPanel("😈 LA TUA NEMESI", height: 440, color: UIColor(red: 1, green: 0.45, blue: 0.5, alpha: 1))
        let n = outlinedLabel(Nemesis.name.uppercased(), size: 22, fill: .white, thickness: 2)
        n.position = CGPoint(x: W / 2, y: H / 2 + 150)
        o.addChild(n)
        _ = advText("«\(Nemesis.title)»", at: CGPoint(x: W / 2, y: H / 2 + 132), size: 12, color: UIColor(red: 1, green: 0.75, blue: 0.75, alpha: 1), in: o)
        _ = advText("Scontri: lui \(Nemesis.wins) – tu \(Nemesis.losses)", at: CGPoint(x: W / 2, y: H / 2 + 104), size: 13, color: UIColor(red: 1, green: 0.85, blue: 0.4, alpha: 1), in: o)
        _ = advText("Ti ha studiato: \(Nemesis.habitText).\nGioca con un mazzo costruito contro le tue carte preferite e attacca dove difendi meno.",
                    at: CGPoint(x: W / 2, y: H / 2 + 76), size: 12, in: o)
        let deck = Nemesis.deck().compactMap { Cards.byId($0) }
        for (i, c) in deck.prefix(8).enumerated() {
            let sp = SKSpriteNode(texture: Sprites.unit(c))
            sp.size = CGSize(width: 40, height: 40)
            sp.position = CGPoint(x: W / 2 - 133 + CGFloat(i) * 38, y: H / 2 - 30)
            o.addChild(sp)
        }
        _ = advText("«\(Nemesis.line("inizio"))»", at: CGPoint(x: W / 2, y: H / 2 - 64), size: 12.5, color: UIColor(red: 1, green: 0.6, blue: 0.6, alpha: 1), in: o)
        let go = chunkyButton("AFFRONTALO", name: "advNemesiGo", color: UIColor(red: 0.85, green: 0.2, blue: 0.3, alpha: 1), size: CGSize(width: 190, height: 46), fontSize: 17)
        go.position = CGPoint(x: W / 2, y: H / 2 - 170)
        o.addChild(go)
    }

    // MARK: - Giallo

    func showGiallo() {
        let c = Giallo.current
        let o = advPanel("🔍 " + String(c.title.prefix(30)).uppercased(), height: 600, color: UIColor(red: 0.75, green: 0.65, blue: 1, alpha: 1))
        let story = advText(c.story, at: CGPoint(x: W / 2, y: H / 2 + 262), size: 11.5, in: o)
        var y = H / 2 + 262 - story.frame.height - 14
        let clues = c.clues.enumerated().map { i, t in i < c.unlocked ? "🔎 " + t : "🔒 Indizio \(i + 1): vinci una partita per scoprirlo" }
        let cl = advText(clues.joined(separator: "\n"), at: CGPoint(x: W / 2, y: y), size: 11, color: UIColor(red: 0.9, green: 0.88, blue: 1, alpha: 1), in: o)
        y -= cl.frame.height + 16
        let st = c.solved ? "✓ Caso risolto!" : (c.failed ? "✗ Caso fallito: il colpevole era \(Cards.byId(c.culprit)?.name ?? "")" : "Chi è stato? Tocca un sospettato per accusarlo (una sola possibilità).")
        _ = advText(st, at: CGPoint(x: W / 2, y: y), size: 11.5, color: UIColor(red: 1, green: 0.85, blue: 0.4, alpha: 1), in: o)
        for (i, id) in c.suspects.enumerated() {
            guard let card = Cards.byId(id) else { continue }
            let x = W / 2 - 117 + CGFloat(i) * 78
            let box = SKShapeNode(rectOf: CGSize(width: 70, height: 92), cornerRadius: 10)
            box.fillColor = UIColor(white: 1, alpha: 0.08)
            box.strokeColor = (c.solved || c.failed) && id == c.culprit ? UIColor(red: 1, green: 0.3, blue: 0.3, alpha: 1) : UIColor(white: 1, alpha: 0.3)
            box.lineWidth = 2
            box.position = CGPoint(x: x, y: H / 2 - 222)
            box.name = (c.solved || c.failed) ? nil : "advAccuse:\(id)"
            o.addChild(box)
            let sp = SKSpriteNode(texture: Sprites.unit(card))
            sp.size = CGSize(width: 56, height: 56)
            sp.position = CGPoint(x: x, y: H / 2 - 210)
            sp.name = box.name
            o.addChild(sp)
            let nl = SKLabelNode(fontNamed: "AvenirNext-Bold")
            nl.text = card.name
            nl.fontSize = card.name.count > 10 ? 8 : 9.5
            nl.position = CGPoint(x: x, y: H / 2 - 260)
            nl.name = box.name
            o.addChild(nl)
        }
    }

    func confirmAccuse(_ id: String) {
        guard let c = Cards.byId(id) else { return }
        let o = advPanel("ACCUSI \(c.name.uppercased())?", height: 220, color: UIColor(red: 1, green: 0.6, blue: 0.3, alpha: 1))
        _ = advText("Se sbagli il caso si chiude. Sicuro?", at: CGPoint(x: W / 2, y: H / 2 + 40), size: 13, in: o)
        let yes = chunkyButton("SÌ, È LUI!", name: "advAccuseYes:\(id)", color: UIColor(red: 0.85, green: 0.25, blue: 0.25, alpha: 1), size: CGSize(width: 140, height: 42), fontSize: 14)
        yes.position = CGPoint(x: W / 2 - 75, y: H / 2 - 40)
        o.addChild(yes)
        let no = chunkyButton("ASPETTA", name: "btnGiallo", color: UIColor(red: 0.35, green: 0.4, blue: 0.5, alpha: 1), size: CGSize(width: 120, height: 42), fontSize: 14)
        no.position = CGPoint(x: W / 2 + 80, y: H / 2 - 40)
        o.addChild(no)
    }

    // MARK: - Album

    func showAlbum() {
        let st = Album.stickers.reversed()
        let o = advPanel("📒 ALBUM DELLE FIGURINE", height: 600, color: UIColor(red: 1, green: 0.75, blue: 0.3, alpha: 1))
        if st.isEmpty {
            _ = advText("Ancora vuoto. Le partite memorabili diventano figurine: rimonte, tre corone, vittorie ai supplementari, lidi conquistati, la nemesi battuta…",
                        at: CGPoint(x: W / 2, y: H / 2 + 60), size: 13, in: o)
            return
        }
        for (i, s) in st.prefix(12).enumerated() {
            let x = W / 2 - 104 + CGFloat(i % 3) * 104
            let y = H / 2 + 200 - CGFloat(i / 3) * 128
            let card = SKShapeNode(rectOf: CGSize(width: 96, height: 120), cornerRadius: 10)
            card.fillColor = UIColor(red: 1, green: 0.97, blue: 0.88, alpha: 1)
            card.strokeColor = UIColor(red: 0.85, green: 0.6, blue: 0.2, alpha: 1)
            card.lineWidth = 3
            card.position = CGPoint(x: x, y: y)
            card.zRotation = CGFloat((i % 3) - 1) * 0.03
            o.addChild(card)
            let e = SKLabelNode(text: s.emoji)
            e.fontSize = 30
            e.position = CGPoint(x: 0, y: 16)
            card.addChild(e)
            let t = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            t.text = s.title
            t.fontSize = 9.5
            t.fontColor = UIColor(red: 0.3, green: 0.15, blue: 0.05, alpha: 1)
            t.numberOfLines = 2
            t.preferredMaxLayoutWidth = 86
            t.verticalAlignmentMode = .top
            t.position = CGPoint(x: 0, y: 8)
            card.addChild(t)
            let d = SKLabelNode(fontNamed: "AvenirNext-Medium")
            d.text = s.date
            d.fontSize = 8
            d.fontColor = UIColor(red: 0.5, green: 0.35, blue: 0.2, alpha: 1)
            d.position = CGPoint(x: 0, y: -52)
            card.addChild(d)
        }
        if st.count > 12 { _ = advText("…e altre \(st.count - 12) figurine", at: CGPoint(x: W / 2, y: H / 2 - 270), size: 11, in: o) }
    }

    // MARK: - Mercante

    func showMercante() {
        let m = Mercante.today
        let o = advPanel("🧔 " + Mercante.name.uppercased(), height: 470, color: UIColor(red: 0.95, green: 0.75, blue: 0.45, alpha: 1))
        _ = advText("«\(m.lastLine)»", at: CGPoint(x: W / 2, y: H / 2 + 196), size: 13, color: UIColor(red: 1, green: 0.9, blue: 0.7, alpha: 1), in: o)
        if let c = Cards.byId(m.cardId) {
            let tile = cardTile(c)
            tile.setScale(0.9)
            tile.position = CGPoint(x: W / 2 - 80, y: H / 2 + 70)
            o.addChild(tile)
            _ = advText("\(m.copies) copie di\n\(c.name)", at: CGPoint(x: W / 2 + 60, y: H / 2 + 110), size: 14, width: 150, in: o)
            let price = outlinedLabel("\(m.price) 🐚", size: 24, fill: UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 1), thickness: 2)
            price.position = CGPoint(x: W / 2 + 60, y: H / 2 + 50)
            o.addChild(price)
        }
        if m.sold || m.offended {
            _ = advText(m.sold ? "Affare concluso. Torna domani per una nuova offerta." : "Il mercante non ti parla più per oggi.", at: CGPoint(x: W / 2, y: H / 2 - 30), size: 12, in: o)
            return
        }
        if m.haggles < 3 {
            _ = advText("Tratta il prezzo (\(3 - m.haggles) tentativi):", at: CGPoint(x: W / 2, y: H / 2 - 18), size: 11, color: UIColor(white: 1, alpha: 0.7), in: o)
            for (k, t) in Mercante.moves.enumerated() {
                let b = chunkyButton(t, name: "advHaggle\(k)", color: [UIColor(red: 0.3, green: 0.6, blue: 0.4, alpha: 1), UIColor(red: 0.3, green: 0.45, blue: 0.75, alpha: 1), UIColor(red: 0.75, green: 0.35, blue: 0.3, alpha: 1)][k],
                                     size: CGSize(width: 280, height: 34), fontSize: 12)
                b.position = CGPoint(x: W / 2, y: H / 2 - 56 - CGFloat(k) * 42)
                o.addChild(b)
            }
        }
        let buy = chunkyButton("COMPRA (\(m.price) 🐚)", name: "advBuy", color: UIColor(red: 1, green: 0.74, blue: 0.12, alpha: 1), size: CGSize(width: 200, height: 42), fontSize: 15)
        buy.position = CGPoint(x: W / 2, y: H / 2 - 196)
        o.addChild(buy)
    }

    // MARK: - Tocchi

    /// Tocchi sui pulsanti della schermata (fuori dai pannelli)
    func handleAdventureNav(_ tapped: String) -> Bool {
        switch tapped {
        case "btnLidi": showLidi()
        case "btnNemesi": showNemesis()
        case "btnGiallo": showGiallo()
        case "btnAlbum": showAlbum()
        case "btnMercante": showMercante()
        case "btnMeteo":
            let o = advPanel("⛅ METEO DEL GIORNO", height: 230, color: UIColor(red: 0.5, green: 0.8, blue: 1, alpha: 1))
            _ = advText(Meteo.bulletin, at: CGPoint(x: W / 2, y: H / 2 + 60), size: 14, in: o)
            _ = advText("Vale per tutte le partite normali di oggi.", at: CGPoint(x: W / 2, y: H / 2 - 50), size: 11, color: UIColor(white: 1, alpha: 0.6), in: o)
        case "btnBet":
            if Pronostico.accepted {
                toast("Hai già puntato: gioca una partita per vedere chi ha ragione.")
            } else if Missions.coins >= Pronostico.stake {
                Missions.coins -= Pronostico.stake
                Pronostico.accepted = true
                coinLabel.text = "\(Missions.coins)"
                Sfx.play("coin", on: self)
                toast("🔮 Puntata fatta: smentisci il pronostico e vinci \(Pronostico.stake * 2) 🐚!")
                show(.battle, animated: false)
            } else {
                toast("Servono \(Pronostico.stake) 🐚 per puntare.")
            }
        default: return false
        }
        return true
    }

    /// Tocchi dentro i pannelli delle avventure. Ritorna true se gestito.
    func handleAdventureOverlay(_ all: [String]) -> Bool {
        func close() { infoOverlay?.removeFromParent(); infoOverlay = nil }
        if let n = all.first(where: { $0.hasPrefix("advLidoGo") }), let i = Int(n.dropFirst(9)) {
            close(); startMatch(.lido(i)); return true
        }
        if let n = all.first(where: { $0.hasPrefix("advLido") }), let i = Int(n.dropFirst(7)) {
            showLidoIntro(i); return true
        }
        if all.contains("advNemesiGo") { close(); startMatch(.nemesis); return true }
        if let n = all.first(where: { $0.hasPrefix("advAccuseYes:") }) {
            let r = Giallo.accuse(String(n.dropFirst(13)))
            UINotificationFeedbackGenerator().notificationOccurred(r.right ? .success : .error)
            Sfx.play(r.right ? "win" : "lose", on: self)
            coinLabel.text = "\(Missions.coins)"
            showGiallo()
            toast(r.text)
            return true
        }
        if let n = all.first(where: { $0.hasPrefix("advAccuse:") }) { confirmAccuse(String(n.dropFirst(10))); return true }
        if all.contains("btnGiallo") { showGiallo(); return true }
        if let n = all.first(where: { $0.hasPrefix("advHaggle") }), let k = Int(n.dropFirst(9)) {
            let before = Mercante.today.price
            let o = Mercante.haggle(k)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            showMercante()
            if o.offended { toast("😤 Si è offeso!") } else if o.price < before { toast("Prezzo sceso a \(o.price) 🐚") } else if o.price > before { toast("Prezzo salito a \(o.price) 🐚") }
            // la risposta di Aehtra arriva dopo qualche secondo: aggiorno il pannello se è ancora aperto
            run(SKAction.sequence([SKAction.wait(forDuration: 4), SKAction.run { [weak self] in
                guard let self = self, self.infoOverlay != nil, Mercante.today.haggles == o.haggles, !Mercante.today.sold else { return }
                if Mercante.today.lastLine != o.lastLine { self.showMercante() }
            }]))
            return true
        }
        if all.contains("advBuy") {
            let r = Mercante.buy()
            coinLabel.text = "\(Missions.coins)"
            if Mercante.today.sold { Sfx.play("chest", on: self); UINotificationFeedbackGenerator().notificationOccurred(.success) }
            showMercante()
            toast(r)
            return true
        }
        return false
    }
}
