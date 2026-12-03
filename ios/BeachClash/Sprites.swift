import SpriteKit
import UIKit

// Illustrazioni disegnate con Core Graphics una sola volta e riusate come texture.
enum Sprites {
    static var cache: [String: SKTexture] = [:]
    static let ink = UIColor(red: 0.13, green: 0.10, blue: 0.12, alpha: 1)
    static let skin = UIColor(red: 0.98, green: 0.78, blue: 0.62, alpha: 1)
    static let tan = UIColor(red: 0.86, green: 0.62, blue: 0.42, alpha: 1)

    static func make(_ key: String, _ size: CGSize, shadowed: Bool = false, outlined: Bool = false, _ draw: (CGContext, CGSize) -> Void) -> SKTexture {
        if let t = cache[key] { return t }
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 3
        let renderer = UIGraphicsImageRenderer(size: size, format: fmt)
        let raw = renderer.image { ctx in draw(ctx.cgContext, size) }
        let img = (!shadowed && !outlined) ? raw : renderer.image { ctx in
            let g = ctx.cgContext
            if shadowed {
                // ombra morbida unica per tutta la figura: dà profondità
                g.setShadow(offset: CGSize(width: 1.2, height: 2.4), blur: 2.6, color: UIColor(white: 0, alpha: 0.45).cgColor)
            }
            g.beginTransparencyLayer(auxiliaryInfo: nil)
            if outlined {
                // contorno spesso "a sticker": la sagoma dilatata e colorata di scuro dietro la figura
                g.beginTransparencyLayer(auxiliaryInfo: nil)
                for k in 0..<16 {
                    let a = CGFloat(k) / 16 * .pi * 2
                    raw.draw(at: CGPoint(x: cos(a) * 1.7, y: sin(a) * 1.7))
                }
                g.setBlendMode(.sourceIn)
                g.setFillColor(UIColor(red: 0.10, green: 0.07, blue: 0.10, alpha: 1).cgColor)
                g.fill(CGRect(origin: .zero, size: size))
                g.endTransparencyLayer()
                g.setBlendMode(.normal)
            }
            raw.draw(at: .zero)
            // luce di contorno in alto a sinistra
            if outlined {
                g.beginTransparencyLayer(auxiliaryInfo: nil)
                raw.draw(at: .zero)
                g.setBlendMode(.sourceIn)
                if let gr = gradient([UIColor(white: 1, alpha: 0.22), UIColor(white: 1, alpha: 0), UIColor(white: 0, alpha: 0), UIColor(white: 0, alpha: 0.18)], [0, 0.35, 0.65, 1]) {
                    g.drawLinearGradient(gr, start: .zero, end: CGPoint(x: size.width, y: size.height), options: [])
                }
                g.endTransparencyLayer()
                g.setBlendMode(.normal)
            }
            g.endTransparencyLayer()
        }
        let t = SKTexture(image: img)
        t.filteringMode = .linear
        cache[key] = t
        return t
    }

    // MARK: - Primitive con ombreggiatura

    static func gradient(_ colors: [UIColor], _ locs: [CGFloat]) -> CGGradient? {
        return CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors.map { $0.cgColor } as CFArray, locations: locs)
    }

    /// Riempie un tracciato con luce in alto a sinistra e contorno scuro
    static func fill(_ g: CGContext, _ path: CGPath, _ base: UIColor, outline: CGFloat = 1.6, light: CGFloat = 0.45) {
        let box = path.boundingBox
        g.saveGState()
        g.addPath(path)
        g.clip()
        if let gr = gradient([base.mixed(with: .white, light), base, base.darker(0.62)], [0, 0.5, 1]) {
            let start = CGPoint(x: box.minX + box.width * 0.3, y: box.minY + box.height * 0.25)
            let end = CGPoint(x: box.midX, y: box.midY)
            g.drawRadialGradient(gr, startCenter: start, startRadius: 0, endCenter: end,
                                 endRadius: max(box.width, box.height) * 0.75, options: [.drawsAfterEndLocation])
        }
        g.restoreGState()
        if outline > 0 {
            g.addPath(path)
            g.setStrokeColor(ink.cgColor)
            g.setLineWidth(outline)
            g.setLineJoin(.round)
            g.strokePath()
        }
    }

    static func ellipse(_ c: CGPoint, _ rx: CGFloat, _ ry: CGFloat) -> CGPath {
        return CGPath(ellipseIn: CGRect(x: c.x - rx, y: c.y - ry, width: rx * 2, height: ry * 2), transform: nil)
    }

    static func ball(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ base: UIColor, outline: CGFloat = 1.6) {
        fill(g, ellipse(c, r, r), base, outline: outline)
    }

    static func roundRect(_ r: CGRect, _ corner: CGFloat) -> CGPath {
        return CGPath(roundedRect: r, cornerWidth: corner, cornerHeight: corner, transform: nil)
    }

    static func shine(_ g: CGContext, _ c: CGPoint, _ rx: CGFloat, _ ry: CGFloat, alpha: CGFloat = 0.55) {
        g.setFillColor(UIColor(white: 1, alpha: alpha).cgColor)
        g.addPath(ellipse(c, rx, ry))
        g.fillPath()
    }

    static func eyes(_ g: CGContext, _ c: CGPoint, gap: CGFloat, r: CGFloat, look: CGFloat = 0) {
        for s in [-1.0, 1.0] {
            let e = CGPoint(x: c.x + CGFloat(s) * gap, y: c.y)
            g.setFillColor(UIColor.white.cgColor)
            g.addPath(ellipse(e, r, r * 1.15))
            g.fillPath()
            g.setStrokeColor(ink.cgColor)
            g.setLineWidth(0.8)
            g.addPath(ellipse(e, r, r * 1.15))
            g.strokePath()
            g.setFillColor(ink.cgColor)
            g.addPath(ellipse(CGPoint(x: e.x + look, y: e.y + r * 0.15), r * 0.55, r * 0.65))
            g.fillPath()
            g.setFillColor(UIColor.white.cgColor)
            g.addPath(ellipse(CGPoint(x: e.x + look - r * 0.2, y: e.y - r * 0.2), r * 0.2, r * 0.2))
            g.fillPath()
        }
    }

    static func line(_ g: CGContext, _ pts: [CGPoint], _ color: UIColor, _ w: CGFloat) {
        guard let f = pts.first else { return }
        g.move(to: f)
        for p in pts.dropFirst() { g.addLine(to: p) }
        g.setStrokeColor(color.cgColor)
        g.setLineWidth(w)
        g.setLineCap(.round)
        g.setLineJoin(.round)
        g.strokePath()
    }

    static func smile(_ g: CGContext, _ c: CGPoint, _ w: CGFloat) {
        g.move(to: CGPoint(x: c.x - w, y: c.y))
        g.addQuadCurve(to: CGPoint(x: c.x + w, y: c.y), control: CGPoint(x: c.x, y: c.y + w * 0.9))
        g.setStrokeColor(ink.cgColor)
        g.setLineWidth(1)
        g.setLineCap(.round)
        g.strokePath()
    }

    // MARK: - Personaggi

    static func canvas(for d: CardDef) -> CGSize {
        let s = d.radius * 3.4
        return CGSize(width: s, height: s)
    }

    /// Immagine esterna opzionale (PNG nel progetto): se c'è, sostituisce il disegno in codice
    static func external(_ name: String) -> SKTexture? {
        if let t = cache["ext-" + name] { return t }
        var bundled: UIImage? = nil
        if let p = Bundle.main.path(forResource: name, ofType: "webp") { bundled = UIImage(contentsOfFile: p) }
        guard let img = Content.image(name) ?? bundled ?? UIImage(named: name) else { return nil }
        let t = SKTexture(image: img)
        cache["ext-" + name] = t
        return t
    }

    /// Fotogrammi di camminata (se esistono le illustrazioni)
    static func walkFrames(_ id: String) -> [SKTexture] {
        var out: [SKTexture] = []
        for k in 0..<4 {
            guard let t = external("unit_\(id)_w\(k)") else { break }
            out.append(t)
        }
        return out.count == 4 ? out : []
    }

    /// Dopo un aggiornamento dal server: rilegge le immagini esterne
    static func clearExternal() {
        for k in cache.keys where k.hasPrefix("ext-") || k.hasPrefix("arena") { cache.removeValue(forKey: k) }
    }

    /// Fogli di animazione a più viste (di fronte, di schiena, di profilo, attacco)
    static func dirFrames(_ id: String) -> [String: [SKTexture]] {
        var out: [String: [SKTexture]] = [:]
        for v in ["front", "back", "side", "atk"] {
            var fr: [SKTexture] = []
            for k in 0..<16 {
                guard let t = external("unit_\(id)_\(v)\(k)") else { break }
                fr.append(t)
            }
            if fr.count >= 2 { out[v] = fr }
        }
        return (out["front"] != nil && out["back"] != nil && out["side"] != nil) ? out : [:]
    }

    static func attackFrame(_ id: String) -> SKTexture? {
        return external("unit_\(id)_a")
    }

    static func unit(_ d: CardDef) -> SKTexture {
        if let texture = external("lido_" + d.id) { return texture }
        if let ext = external("unit_" + d.id) { return ext }
        if !d.base.isEmpty, let b = Cards.byId(d.base) { return unit(b) }   // disegno provvisorio: quello della carta di base
        let size = canvas(for: d)
        return make("unit-" + d.id, size, shadowed: true, outlined: true) { g, s in
            let c = CGPoint(x: s.width / 2, y: s.height / 2)
            let r = d.radius
            switch d.id {
            case "granchi": crab(g, c, r, d.color)
            case "bagnino": lifeguard(g, c, r)
            case "scimmia": monkey(g, c, r, d.color)
            case "gabbiani": gullBody(g, c, r)
            case "surfista": surfer(g, c, r)
            case "nonna": granny(g, c, r, d.color)
            case "castello": castle(g, c, r, d.color)
            case "onda": waveIcon(g, c, r)
            case "pallone": beachBall(g, c, r)
            case "animatore": entertainer(g, c, r, d.color)
            case "pedalo": pedalo(g, c, r)
            case "medusa": jelly(g, c, r, d.color)
            case "carretto": iceCart(g, c, r)
            case "squalo": shark(g, c, r, d.color)
            case "temporale": stormIcon(g, c, r)
            case "re": king(g, c, r, d.color)
            case "fenicottero": flamingo(g, c, r, d.color)
            case "pescatore": fisher(g, c, r, d.color)
            case "moto": jetski(g, c, r, d.color)
            case "crema": sunscreen(g, c, r)
            case "tromba": twister(g, c, r)
            case "polpo": octopus(g, c, r, d.color)
            case "paguro": hermit(g, c, r, d.color)
            case "pistola": person(g, c, r, shirt: UIColor(red: 1, green: 0.85, blue: 0.2, alpha: 1), hair: UIColor(red: 0.3, green: 0.2, blue: 0.1, alpha: 1)); waterGun(g, c, r)
            case "zanzare": mosquito(g, c, r, d.color)
            case "secchiata": bucket(g, c, r)
            case "racchettoni": person(g, c, r, shirt: d.color, hair: UIColor(red: 0.95, green: 0.8, blue: 0.4, alpha: 1)); paddle(g, c, r)
            case "vongole": clam(g, c, r, d.color)
            case "pallavolista": person(g, c, r, shirt: d.color, hair: UIColor(red: 0.2, green: 0.15, blue: 0.1, alpha: 1), headband: .white); volley(g, c, r)
            case "cabina": hut(g, c, r, d.color)
            case "aquilone": kite(g, c, r, d.color)
            case "bodybuilder": bodybuilder(g, c, r, d.color)
            case "cuoco": person(g, c, r, shirt: .white, hair: nil, chefHat: true); spatula(g, c, r)
            case "sub": diver(g, c, r, d.color)
            case "barbecue": grill(g, c, r)
            case "granita": slush(g, c, r, d.color)
            case "fuochi": rocket(g, c, r, d.color)
            case "delfino": dolphin(g, c, r, d.color)
            case "retata": netIcon(g, c, r)
            case "sirena": mermaid(g, c, r, d.color)
            case "balena": whale(g, c, r, d.color)
            case "dj": djBooth(g, c, r, d.color)
            case "anguria": watermelon(g, c, r)
            case "bagnanti": swimmer(g, c, r, d.color)
            case "tartaruga": turtle(g, c, r, d.color)
            case "riccio": urchin(g, c, r, d.color)
            case "pellicano": pelican(g, c, r)
            case "fotografo": person(g, c, r, shirt: UIColor(red: 0.95, green: 0.95, blue: 0.95, alpha: 1), hair: UIColor(red: 0.35, green: 0.25, blue: 0.15, alpha: 1)); camera(g, c, r)
            case "granchione": crab(g, c, r * 0.95, d.color); crown2(g, c, r)
            case "cocktail": cocktailIcon(g, c, r, d.color)
            case "faro": lighthouse(g, c, r)
            case "maremoto": tsunami(g, c, r, d.color)
            default: ball(g, c, r, d.color)
            }
        }
    }

    static func crab(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        for s in [-1.0, 1.0] {
            for k in 0..<3 {
                let y = c.y - r * 0.1 + CGFloat(k) * r * 0.35
                line(g, [CGPoint(x: c.x + CGFloat(s) * r * 0.7, y: y), CGPoint(x: c.x + CGFloat(s) * r * 1.35, y: y + r * 0.25)], col.darker(0.6), r * 0.22)
            }
            ball(g, CGPoint(x: c.x + CGFloat(s) * r * 1.0, y: c.y - r * 0.85), r * 0.48, col, outline: 1.2)
            line(g, [CGPoint(x: c.x + CGFloat(s) * r * 1.0, y: c.y - r * 1.25), CGPoint(x: c.x + CGFloat(s) * r * 1.0, y: c.y - r * 0.85)], ink, 0.9)
        }
        fill(g, ellipse(c, r * 1.0, r * 0.82), col, outline: 1.4)
        shine(g, CGPoint(x: c.x - r * 0.3, y: c.y - r * 0.35), r * 0.35, r * 0.18)
        eyes(g, CGPoint(x: c.x, y: c.y - r * 0.55), gap: r * 0.38, r: r * 0.26)
    }

    static func lifeguard(_ g: CGContext, _ c: CGPoint, _ r: CGFloat) {
        let red = UIColor(red: 0.90, green: 0.12, blue: 0.15, alpha: 1)
        // salvagente
        let buoy = CGPoint(x: c.x + r * 0.95, y: c.y + r * 0.35)
        fill(g, ellipse(buoy, r * 0.48, r * 0.48), UIColor(red: 1, green: 0.45, blue: 0.1, alpha: 1), outline: 1.2)
        g.setFillColor(UIColor(red: 0.98, green: 0.92, blue: 0.80, alpha: 1).cgColor)
        g.addPath(ellipse(buoy, r * 0.22, r * 0.22))
        g.fillPath()
        for k in 0..<4 {
            let a = CGFloat(k) * .pi / 2 + 0.4
            line(g, [CGPoint(x: buoy.x + cos(a) * r * 0.24, y: buoy.y + sin(a) * r * 0.24),
                     CGPoint(x: buoy.x + cos(a) * r * 0.46, y: buoy.y + sin(a) * r * 0.46)], .white, r * 0.16)
        }
        ball(g, CGPoint(x: c.x - r * 0.85, y: c.y + r * 0.15), r * 0.3, skin, outline: 1.1)
        fill(g, ellipse(CGPoint(x: c.x, y: c.y + r * 0.3), r * 0.78, r * 0.7), red, outline: 1.5)
        line(g, [CGPoint(x: c.x, y: c.y + r * 0.05), CGPoint(x: c.x, y: c.y + r * 0.6)], .white, r * 0.16)
        line(g, [CGPoint(x: c.x - r * 0.25, y: c.y + r * 0.32), CGPoint(x: c.x + r * 0.25, y: c.y + r * 0.32)], .white, r * 0.16)
        ball(g, CGPoint(x: c.x, y: c.y - r * 0.5), r * 0.55, skin, outline: 1.4)
        // capelli
        g.saveGState()
        g.addPath(ellipse(CGPoint(x: c.x, y: c.y - r * 0.5), r * 0.55, r * 0.55))
        g.clip()
        g.setFillColor(UIColor(red: 0.35, green: 0.22, blue: 0.12, alpha: 1).cgColor)
        g.addPath(ellipse(CGPoint(x: c.x, y: c.y - r * 0.95), r * 0.7, r * 0.42))
        g.fillPath()
        g.restoreGState()
        // occhiali da sole
        g.setFillColor(ink.cgColor)
        g.addPath(roundRect(CGRect(x: c.x - r * 0.45, y: c.y - r * 0.55, width: r * 0.9, height: r * 0.22), r * 0.1))
        g.fillPath()
        shine(g, CGPoint(x: c.x - r * 0.25, y: c.y - r * 0.48), r * 0.1, r * 0.04, alpha: 0.6)
        ball(g, CGPoint(x: c.x + r * 0.3, y: c.y - r * 0.05), r * 0.13, UIColor(red: 1, green: 0.85, blue: 0.1, alpha: 1), outline: 0.8)
    }

    static func monkey(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        line(g, [CGPoint(x: c.x + r * 0.5, y: c.y + r * 0.7), CGPoint(x: c.x + r * 1.1, y: c.y + r * 1.0), CGPoint(x: c.x + r * 1.2, y: c.y + r * 0.6)], col.darker(0.8), r * 0.2)
        fill(g, ellipse(CGPoint(x: c.x, y: c.y + r * 0.35), r * 0.7, r * 0.65), col, outline: 1.3)
        for s in [-1.0, 1.0] {
            ball(g, CGPoint(x: c.x + CGFloat(s) * r * 0.82, y: c.y - r * 0.45), r * 0.3, col, outline: 1.1)
            g.setFillColor(tan.cgColor)
            g.addPath(ellipse(CGPoint(x: c.x + CGFloat(s) * r * 0.82, y: c.y - r * 0.45), r * 0.15, r * 0.15))
            g.fillPath()
        }
        ball(g, CGPoint(x: c.x, y: c.y - r * 0.4), r * 0.65, col, outline: 1.3)
        fill(g, ellipse(CGPoint(x: c.x, y: c.y - r * 0.28), r * 0.45, r * 0.4), UIColor(red: 0.93, green: 0.78, blue: 0.60, alpha: 1), outline: 0)
        eyes(g, CGPoint(x: c.x, y: c.y - r * 0.5), gap: r * 0.2, r: r * 0.16)
        smile(g, CGPoint(x: c.x, y: c.y - r * 0.12), r * 0.15)
        ball(g, CGPoint(x: c.x - r * 0.85, y: c.y + r * 0.45), r * 0.38, UIColor(red: 0.45, green: 0.28, blue: 0.14, alpha: 1), outline: 1.1)
    }

    static func gullBody(_ g: CGContext, _ c: CGPoint, _ r: CGFloat) {
        let white = UIColor(white: 0.98, alpha: 1)
        let tail = CGMutablePath()
        tail.move(to: CGPoint(x: c.x - r * 0.35, y: c.y + r * 0.6))
        tail.addLine(to: CGPoint(x: c.x, y: c.y + r * 1.3))
        tail.addLine(to: CGPoint(x: c.x + r * 0.35, y: c.y + r * 0.6))
        tail.closeSubpath()
        fill(g, tail, UIColor(white: 0.7, alpha: 1), outline: 1)
        fill(g, ellipse(CGPoint(x: c.x, y: c.y + r * 0.15), r * 0.5, r * 0.8), white, outline: 1.2)
        ball(g, CGPoint(x: c.x, y: c.y - r * 0.65), r * 0.42, white, outline: 1.2)
        let beak = CGMutablePath()
        beak.move(to: CGPoint(x: c.x - r * 0.14, y: c.y - r * 0.95))
        beak.addLine(to: CGPoint(x: c.x, y: c.y - r * 1.45))
        beak.addLine(to: CGPoint(x: c.x + r * 0.14, y: c.y - r * 0.95))
        beak.closeSubpath()
        fill(g, beak, UIColor(red: 1, green: 0.72, blue: 0.1, alpha: 1), outline: 0.9)
        eyes(g, CGPoint(x: c.x, y: c.y - r * 0.72), gap: r * 0.2, r: r * 0.12)
    }

    static func gullWing(_ r: CGFloat) -> SKTexture {
        return make("gull-wing", CGSize(width: r * 2.2, height: r * 1.0), shadowed: true) { g, s in
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 1, y: s.height * 0.5))
            p.addQuadCurve(to: CGPoint(x: s.width - 1, y: s.height * 0.45), control: CGPoint(x: s.width * 0.5, y: 0))
            p.addQuadCurve(to: CGPoint(x: 1, y: s.height * 0.5), control: CGPoint(x: s.width * 0.5, y: s.height))
            fill(g, p, UIColor(white: 0.85, alpha: 1), outline: 1)
            g.saveGState()
            g.addPath(p)
            g.clip()
            g.setFillColor(UIColor(white: 0.2, alpha: 1).cgColor)
            g.fill(CGRect(x: s.width * 0.78, y: 0, width: s.width, height: s.height))
            g.restoreGState()
        }
    }

    static func surfer(_ g: CGContext, _ c: CGPoint, _ r: CGFloat) {
        let board = roundRect(CGRect(x: c.x - r * 0.5, y: c.y - r * 1.55, width: r * 1.0, height: r * 3.1), r * 0.5)
        fill(g, board, UIColor(red: 0.10, green: 0.78, blue: 0.72, alpha: 1), outline: 1.3)
        line(g, [CGPoint(x: c.x, y: c.y - r * 1.4), CGPoint(x: c.x, y: c.y + r * 1.4)], UIColor(white: 1, alpha: 0.8), r * 0.14)
        line(g, [CGPoint(x: c.x - r * 0.4, y: c.y + r * 0.9), CGPoint(x: c.x + r * 0.4, y: c.y + r * 0.9)], UIColor(red: 1, green: 0.4, blue: 0.3, alpha: 1), r * 0.18)
        for s in [-1.0, 1.0] {
            line(g, [CGPoint(x: c.x + CGFloat(s) * r * 0.4, y: c.y + r * 0.1), CGPoint(x: c.x + CGFloat(s) * r * 1.05, y: c.y - r * 0.1)], ink, r * 0.34)
            line(g, [CGPoint(x: c.x + CGFloat(s) * r * 0.4, y: c.y + r * 0.1), CGPoint(x: c.x + CGFloat(s) * r * 1.0, y: c.y - r * 0.1)], tan, r * 0.22)
        }
        fill(g, ellipse(CGPoint(x: c.x, y: c.y + r * 0.2), r * 0.5, r * 0.45), UIColor(red: 0.15, green: 0.2, blue: 0.3, alpha: 1), outline: 1.2)
        ball(g, CGPoint(x: c.x, y: c.y - r * 0.38), r * 0.45, tan, outline: 1.2)
        g.saveGState()
        g.addPath(ellipse(CGPoint(x: c.x, y: c.y - r * 0.38), r * 0.45, r * 0.45))
        g.clip()
        g.setFillColor(UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 1).cgColor)
        g.addPath(ellipse(CGPoint(x: c.x, y: c.y - r * 0.75), r * 0.6, r * 0.38))
        g.fillPath()
        g.restoreGState()
        eyes(g, CGPoint(x: c.x, y: c.y - r * 0.3), gap: r * 0.17, r: r * 0.11)
    }

    static func granny(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        fill(g, ellipse(CGPoint(x: c.x, y: c.y + r * 0.35), r * 0.85, r * 0.7), col, outline: 1.6)
        for k in 0..<5 {
            g.setFillColor(UIColor(white: 1, alpha: 0.55).cgColor)
            g.addPath(ellipse(CGPoint(x: c.x - r * 0.5 + CGFloat(k) * r * 0.25, y: c.y + r * (0.3 + CGFloat(k % 2) * 0.25)), r * 0.07, r * 0.07))
            g.fillPath()
        }
        ball(g, CGPoint(x: c.x, y: c.y - r * 0.38), r * 0.5, skin, outline: 1.4)
        ball(g, CGPoint(x: c.x, y: c.y - r * 0.85), r * 0.3, UIColor(white: 0.93, alpha: 1), outline: 1.2)
        g.setStrokeColor(ink.cgColor)
        g.setLineWidth(0.9)
        for s in [-1.0, 1.0] {
            g.addPath(ellipse(CGPoint(x: c.x + CGFloat(s) * r * 0.18, y: c.y - r * 0.38), r * 0.13, r * 0.13))
        }
        g.strokePath()
        smile(g, CGPoint(x: c.x, y: c.y - r * 0.15), r * 0.12)
        // parasole
        let pc = CGPoint(x: c.x + r * 0.75, y: c.y - r * 0.55)
        line(g, [CGPoint(x: c.x + r * 0.5, y: c.y + r * 0.2), pc], UIColor(red: 0.5, green: 0.35, blue: 0.2, alpha: 1), r * 0.08)
        let para = CGMutablePath()
        for k in 0..<16 {
            let a = CGFloat(k) / 16 * .pi * 2
            let rr = k % 2 == 0 ? r * 0.62 : r * 0.52
            let p = CGPoint(x: pc.x + cos(a) * rr, y: pc.y + sin(a) * rr)
            if k == 0 { para.move(to: p) } else { para.addLine(to: p) }
        }
        para.closeSubpath()
        fill(g, para, UIColor(red: 1, green: 0.55, blue: 0.75, alpha: 1), outline: 1.2)
        ball(g, pc, r * 0.08, .white, outline: 0.6)
    }

    static func castle(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        fill(g, ellipse(CGPoint(x: c.x, y: c.y + r * 0.75), r * 1.15, r * 0.4), col.darker(0.85), outline: 1.2)
        fill(g, roundRect(CGRect(x: c.x - r * 0.95, y: c.y - r * 0.3, width: r * 1.9, height: r * 1.05), r * 0.15), col, outline: 1.4)
        for s in [-1.0, 0.0, 1.0] {
            let x = c.x + CGFloat(s) * r * 0.65
            let h: CGFloat = s == 0 ? 1.1 : 0.85
            fill(g, roundRect(CGRect(x: x - r * 0.28, y: c.y - r * (0.3 + h), width: r * 0.56, height: r * h + r * 0.1), r * 0.06), col.mixed(with: .white, 0.1), outline: 1.2)
            for k in 0..<3 {
                g.setFillColor(col.darker(0.8).cgColor)
                g.fill(CGRect(x: x - r * 0.28 + CGFloat(k) * r * 0.21, y: c.y - r * (0.38 + h), width: r * 0.14, height: r * 0.12))
            }
        }
        fill(g, roundRect(CGRect(x: c.x - r * 0.2, y: c.y + r * 0.2, width: r * 0.4, height: r * 0.55), r * 0.2), UIColor(red: 0.45, green: 0.32, blue: 0.18, alpha: 1), outline: 1)
        for (dx, dy) in [(-0.6, 0.3), (0.55, 0.45), (0.1, -0.1)] {
            g.setFillColor(UIColor(red: 1, green: 0.85, blue: 0.85, alpha: 1).cgColor)
            g.addPath(ellipse(CGPoint(x: c.x + CGFloat(dx) * r, y: c.y + CGFloat(dy) * r), r * 0.08, r * 0.06))
            g.fillPath()
        }
        line(g, [CGPoint(x: c.x, y: c.y - r * 1.4), CGPoint(x: c.x, y: c.y - r * 1.85)], ink, 0.9)
        let flag = CGMutablePath()
        flag.move(to: CGPoint(x: c.x, y: c.y - r * 1.85))
        flag.addLine(to: CGPoint(x: c.x + r * 0.45, y: c.y - r * 1.72))
        flag.addLine(to: CGPoint(x: c.x, y: c.y - r * 1.58))
        flag.closeSubpath()
        fill(g, flag, UIColor(red: 1, green: 0.35, blue: 0.3, alpha: 1), outline: 0.7)
    }

    static func waveIcon(_ g: CGContext, _ c: CGPoint, _ r: CGFloat) {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: c.x - r * 1.4, y: c.y + r * 0.8))
        p.addCurve(to: CGPoint(x: c.x + r * 0.6, y: c.y - r * 1.0), control1: CGPoint(x: c.x - r * 1.2, y: c.y - r * 0.6), control2: CGPoint(x: c.x - r * 0.1, y: c.y - r * 1.3))
        p.addQuadCurve(to: CGPoint(x: c.x + r * 0.2, y: c.y - r * 0.2), control: CGPoint(x: c.x + r * 0.9, y: c.y - r * 0.4))
        p.addQuadCurve(to: CGPoint(x: c.x + r * 1.4, y: c.y + r * 0.8), control: CGPoint(x: c.x + r * 0.6, y: c.y + r * 0.6))
        p.closeSubpath()
        fill(g, p, UIColor(red: 0.15, green: 0.55, blue: 0.95, alpha: 1), outline: 1.4)
        line(g, [CGPoint(x: c.x - r * 0.6, y: c.y - r * 0.1), CGPoint(x: c.x + r * 0.3, y: c.y - r * 0.85)], UIColor(white: 1, alpha: 0.85), r * 0.18)
        for k in 0..<3 {
            g.setFillColor(UIColor.white.cgColor)
            g.addPath(ellipse(CGPoint(x: c.x + r * (0.55 + CGFloat(k) * 0.2), y: c.y - r * (0.9 - CGFloat(k) * 0.2)), r * 0.13, r * 0.13))
            g.fillPath()
        }
    }

    static func beachBall(_ g: CGContext, _ c: CGPoint, _ r: CGFloat) {
        let cols = [UIColor(red: 1, green: 0.25, blue: 0.25, alpha: 1), UIColor.white, UIColor(red: 0.2, green: 0.55, blue: 1, alpha: 1),
                    UIColor.white, UIColor(red: 1, green: 0.85, blue: 0.15, alpha: 1), UIColor.white]
        for (k, col) in cols.enumerated() {
            let p = CGMutablePath()
            p.move(to: c)
            p.addArc(center: c, radius: r, startAngle: CGFloat(k) * .pi / 3, endAngle: CGFloat(k + 1) * .pi / 3, clockwise: false)
            p.closeSubpath()
            fill(g, p, col, outline: 0, light: 0.3)
        }
        g.setStrokeColor(ink.cgColor)
        g.setLineWidth(1.4)
        g.addPath(ellipse(c, r, r))
        g.strokePath()
        shine(g, CGPoint(x: c.x - r * 0.35, y: c.y - r * 0.4), r * 0.3, r * 0.18)
    }

    static func entertainer(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        ball(g, CGPoint(x: c.x - r * 0.85, y: c.y), r * 0.28, skin, outline: 1.1)
        ball(g, CGPoint(x: c.x + r * 0.85, y: c.y - r * 0.35), r * 0.28, skin, outline: 1.1)
        line(g, [CGPoint(x: c.x + r * 0.85, y: c.y - r * 0.35), CGPoint(x: c.x + r * 0.75, y: c.y - r * 0.9)], ink, r * 0.15)
        ball(g, CGPoint(x: c.x + r * 0.75, y: c.y - r * 0.95), r * 0.17, UIColor(white: 0.3, alpha: 1), outline: 0.8)
        fill(g, ellipse(CGPoint(x: c.x, y: c.y + r * 0.3), r * 0.75, r * 0.65), col, outline: 1.4)
        g.setFillColor(UIColor(red: 1, green: 0.95, blue: 0.3, alpha: 1).cgColor)
        let star = CGMutablePath()
        for k in 0..<10 {
            let a = CGFloat(k) * .pi / 5 - .pi / 2
            let rr = k % 2 == 0 ? r * 0.28 : r * 0.12
            let p = CGPoint(x: c.x + cos(a) * rr, y: c.y + r * 0.35 + sin(a) * rr)
            if k == 0 { star.move(to: p) } else { star.addLine(to: p) }
        }
        star.closeSubpath()
        g.addPath(star)
        g.fillPath()
        ball(g, CGPoint(x: c.x, y: c.y - r * 0.4), r * 0.52, skin, outline: 1.3)
        fill(g, ellipse(CGPoint(x: c.x, y: c.y - r * 0.75), r * 0.5, r * 0.25), UIColor(red: 1, green: 0.6, blue: 0.1, alpha: 1), outline: 1.1)
        eyes(g, CGPoint(x: c.x, y: c.y - r * 0.42), gap: r * 0.2, r: r * 0.13)
        g.setFillColor(UIColor(red: 0.6, green: 0.1, blue: 0.15, alpha: 1).cgColor)
        g.addPath(ellipse(CGPoint(x: c.x, y: c.y - r * 0.15), r * 0.14, r * 0.1))
        g.fillPath()
    }

    static func pedalo(_ g: CGContext, _ c: CGPoint, _ r: CGFloat) {
        for s in [-1.0, 1.0] {
            fill(g, roundRect(CGRect(x: c.x + CGFloat(s) * r * 0.62 - r * 0.32, y: c.y - r * 1.25, width: r * 0.64, height: r * 2.5), r * 0.32),
                 UIColor(white: 0.97, alpha: 1), outline: 1.4)
            line(g, [CGPoint(x: c.x + CGFloat(s) * r * 0.62, y: c.y - r * 1.0), CGPoint(x: c.x + CGFloat(s) * r * 0.62, y: c.y + r * 1.0)],
                 UIColor(red: 0.2, green: 0.6, blue: 0.95, alpha: 1), r * 0.14)
        }
        fill(g, roundRect(CGRect(x: c.x - r * 0.6, y: c.y - r * 0.35, width: r * 1.2, height: r * 0.9), r * 0.2), UIColor(red: 1, green: 0.8, blue: 0.2, alpha: 1), outline: 1.3)
        // scivolo
        fill(g, roundRect(CGRect(x: c.x - r * 0.22, y: c.y + r * 0.5, width: r * 0.44, height: r * 0.85), r * 0.15), UIColor(red: 0.2, green: 0.7, blue: 0.95, alpha: 1), outline: 1.1)
        ball(g, CGPoint(x: c.x - r * 0.2, y: c.y - r * 0.05), r * 0.24, tan, outline: 1)
        ball(g, CGPoint(x: c.x + r * 0.22, y: c.y + r * 0.0), r * 0.24, skin, outline: 1)
    }

    static func jelly(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        for k in 0..<6 {
            let x = c.x - r * 0.6 + CGFloat(k) * r * 0.24
            let p = CGMutablePath()
            p.move(to: CGPoint(x: x, y: c.y))
            p.addCurve(to: CGPoint(x: x, y: c.y + r * 1.4), control1: CGPoint(x: x - r * 0.25, y: c.y + r * 0.5), control2: CGPoint(x: x + r * 0.25, y: c.y + r * 0.9))
            g.addPath(p)
            g.setStrokeColor(col.withAlphaComponent(0.75).cgColor)
            g.setLineWidth(r * 0.12)
            g.setLineCap(.round)
            g.strokePath()
        }
        let dome = CGMutablePath()
        dome.addArc(center: CGPoint(x: c.x, y: c.y + r * 0.1), radius: r, startAngle: .pi, endAngle: 0, clockwise: false)
        dome.closeSubpath()
        g.saveGState()
        g.setAlpha(0.85)
        fill(g, dome, col, outline: 1.3, light: 0.6)
        g.restoreGState()
        for (dx, dy) in [(-0.4, -0.3), (0.3, -0.5), (0.05, -0.15)] {
            g.setFillColor(UIColor(white: 1, alpha: 0.7).cgColor)
            g.addPath(ellipse(CGPoint(x: c.x + CGFloat(dx) * r, y: c.y + CGFloat(dy) * r), r * 0.1, r * 0.1))
            g.fillPath()
        }
    }

    static func iceCart(_ g: CGContext, _ c: CGPoint, _ r: CGFloat) {
        for s in [-1.0, 1.0] {
            ball(g, CGPoint(x: c.x + CGFloat(s) * r * 0.65, y: c.y + r * 0.85), r * 0.28, UIColor(white: 0.25, alpha: 1), outline: 1.1)
        }
        fill(g, roundRect(CGRect(x: c.x - r * 1.0, y: c.y - r * 0.1, width: r * 2.0, height: r * 0.95), r * 0.18), UIColor(red: 0.98, green: 0.96, blue: 0.92, alpha: 1), outline: 1.4)
        line(g, [CGPoint(x: c.x - r * 0.9, y: c.y + r * 0.45), CGPoint(x: c.x + r * 0.9, y: c.y + r * 0.45)], UIColor(red: 1, green: 0.5, blue: 0.7, alpha: 1), r * 0.2)
        let awning = CGRect(x: c.x - r * 1.15, y: c.y - r * 0.95, width: r * 2.3, height: r * 0.7)
        g.saveGState()
        g.addPath(roundRect(awning, r * 0.2))
        g.clip()
        for k in 0..<6 {
            (k % 2 == 0 ? UIColor(red: 1, green: 0.45, blue: 0.65, alpha: 1) : UIColor.white).setFill()
            g.fill(CGRect(x: awning.minX + CGFloat(k) * awning.width / 6, y: awning.minY, width: awning.width / 6 + 0.5, height: awning.height))
        }
        g.restoreGState()
        g.addPath(roundRect(awning, r * 0.2))
        g.setStrokeColor(ink.cgColor)
        g.setLineWidth(1.3)
        g.strokePath()
        let scoops = [UIColor(red: 1, green: 0.6, blue: 0.75, alpha: 1), UIColor(red: 0.55, green: 0.35, blue: 0.2, alpha: 1), UIColor(red: 0.6, green: 0.9, blue: 0.6, alpha: 1)]
        for (k, col) in scoops.enumerated() {
            ball(g, CGPoint(x: c.x + CGFloat(k - 1) * r * 0.55, y: c.y + r * 0.12), r * 0.24, col, outline: 1)
        }
    }

    static func shark(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        let tail = CGMutablePath()
        tail.move(to: CGPoint(x: c.x, y: c.y + r * 1.0))
        tail.addLine(to: CGPoint(x: c.x - r * 0.6, y: c.y + r * 1.55))
        tail.addLine(to: CGPoint(x: c.x, y: c.y + r * 1.3))
        tail.addLine(to: CGPoint(x: c.x + r * 0.6, y: c.y + r * 1.55))
        tail.closeSubpath()
        fill(g, tail, col.darker(0.85), outline: 1.2)
        for s in [-1.0, 1.0] {
            let fin = CGMutablePath()
            fin.move(to: CGPoint(x: c.x + CGFloat(s) * r * 0.4, y: c.y - r * 0.1))
            fin.addLine(to: CGPoint(x: c.x + CGFloat(s) * r * 1.2, y: c.y + r * 0.35))
            fin.addLine(to: CGPoint(x: c.x + CGFloat(s) * r * 0.4, y: c.y + r * 0.35))
            fin.closeSubpath()
            fill(g, fin, col.darker(0.85), outline: 1.1)
        }
        let body = CGMutablePath()
        body.move(to: CGPoint(x: c.x, y: c.y - r * 1.3))
        body.addQuadCurve(to: CGPoint(x: c.x, y: c.y + r * 1.15), control: CGPoint(x: c.x + r * 1.15, y: c.y - r * 0.2))
        body.addQuadCurve(to: CGPoint(x: c.x, y: c.y - r * 1.3), control: CGPoint(x: c.x - r * 1.15, y: c.y - r * 0.2))
        fill(g, body, col, outline: 1.5)
        line(g, [CGPoint(x: c.x, y: c.y - r * 0.5), CGPoint(x: c.x, y: c.y + r * 0.8)], col.mixed(with: .white, 0.35), r * 0.2)
        let dorsal = CGMutablePath()
        dorsal.move(to: CGPoint(x: c.x - r * 0.2, y: c.y + r * 0.1))
        dorsal.addLine(to: CGPoint(x: c.x, y: c.y - r * 0.45))
        dorsal.addLine(to: CGPoint(x: c.x + r * 0.2, y: c.y + r * 0.1))
        dorsal.closeSubpath()
        fill(g, dorsal, col.darker(0.7), outline: 1)
        eyes(g, CGPoint(x: c.x, y: c.y - r * 0.8), gap: r * 0.28, r: r * 0.12)
        g.move(to: CGPoint(x: c.x - r * 0.25, y: c.y - r * 1.05))
        for k in 0..<6 {
            g.addLine(to: CGPoint(x: c.x - r * 0.25 + CGFloat(k + 1) * r * 0.083, y: c.y - r * (k % 2 == 0 ? 0.98 : 1.05)))
        }
        g.setStrokeColor(UIColor.white.cgColor)
        g.setLineWidth(1)
        g.strokePath()
    }

    static func stormIcon(_ g: CGContext, _ c: CGPoint, _ r: CGFloat) {
        let bolt = CGMutablePath()
        bolt.move(to: CGPoint(x: c.x + r * 0.2, y: c.y - r * 0.1))
        bolt.addLine(to: CGPoint(x: c.x - r * 0.4, y: c.y + r * 0.7))
        bolt.addLine(to: CGPoint(x: c.x + r * 0.05, y: c.y + r * 0.65))
        bolt.addLine(to: CGPoint(x: c.x - r * 0.25, y: c.y + r * 1.4))
        bolt.addLine(to: CGPoint(x: c.x + r * 0.55, y: c.y + r * 0.4))
        bolt.addLine(to: CGPoint(x: c.x + r * 0.1, y: c.y + r * 0.45))
        bolt.closeSubpath()
        fill(g, bolt, UIColor(red: 1, green: 0.88, blue: 0.2, alpha: 1), outline: 1.2)
        for (dx, dy, rr) in [(-0.6, -0.3, 0.55), (0.55, -0.25, 0.55), (0.0, -0.6, 0.7)] {
            fill(g, ellipse(CGPoint(x: c.x + CGFloat(dx) * r, y: c.y + CGFloat(dy) * r), CGFloat(rr) * r, CGFloat(rr) * r * 0.85),
                 UIColor(white: 0.55, alpha: 1), outline: 1.2)
        }
    }

    static func king(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        for s in [-1.0, 1.0] { ball(g, CGPoint(x: c.x + CGFloat(s) * r * 0.9, y: c.y + r * 0.1), r * 0.27, tan, outline: 1.2) }
        fill(g, ellipse(CGPoint(x: c.x, y: c.y + r * 0.35), r * 0.85, r * 0.75), col, outline: 1.7)
        for (dx, dy) in [(-0.45, 0.2), (0.3, 0.55), (0.45, 0.05), (-0.15, 0.75), (-0.1, 0.3)] {
            let fc = CGPoint(x: c.x + CGFloat(dx) * r, y: c.y + CGFloat(dy) * r)
            for k in 0..<5 {
                let a = CGFloat(k) * .pi * 2 / 5
                g.setFillColor(UIColor(red: 1, green: 0.95, blue: 0.6, alpha: 1).cgColor)
                g.addPath(ellipse(CGPoint(x: fc.x + cos(a) * r * 0.08, y: fc.y + sin(a) * r * 0.08), r * 0.06, r * 0.06))
                g.fillPath()
            }
        }
        // catena d'oro
        g.addPath(ellipse(CGPoint(x: c.x, y: c.y + r * 0.0), r * 0.38, r * 0.25))
        g.setStrokeColor(UIColor(red: 1, green: 0.82, blue: 0.2, alpha: 1).cgColor)
        g.setLineWidth(r * 0.08)
        g.strokePath()
        ball(g, CGPoint(x: c.x, y: c.y - r * 0.45), r * 0.55, tan, outline: 1.5)
        g.setFillColor(ink.cgColor)
        g.addPath(roundRect(CGRect(x: c.x - r * 0.48, y: c.y - r * 0.55, width: r * 0.96, height: r * 0.22), r * 0.1))
        g.fillPath()
        shine(g, CGPoint(x: c.x - r * 0.25, y: c.y - r * 0.48), r * 0.12, r * 0.04, alpha: 0.7)
        smile(g, CGPoint(x: c.x, y: c.y - r * 0.22), r * 0.15)
        let crown = CGMutablePath()
        crown.move(to: CGPoint(x: c.x - r * 0.45, y: c.y - r * 0.85))
        crown.addLine(to: CGPoint(x: c.x - r * 0.5, y: c.y - r * 1.35))
        crown.addLine(to: CGPoint(x: c.x - r * 0.22, y: c.y - r * 1.1))
        crown.addLine(to: CGPoint(x: c.x, y: c.y - r * 1.5))
        crown.addLine(to: CGPoint(x: c.x + r * 0.22, y: c.y - r * 1.1))
        crown.addLine(to: CGPoint(x: c.x + r * 0.5, y: c.y - r * 1.35))
        crown.addLine(to: CGPoint(x: c.x + r * 0.45, y: c.y - r * 0.85))
        crown.closeSubpath()
        fill(g, crown, UIColor(red: 1, green: 0.8, blue: 0.15, alpha: 1), outline: 1.2, light: 0.6)
        ball(g, CGPoint(x: c.x, y: c.y - r * 1.02), r * 0.09, UIColor(red: 0.9, green: 0.1, blue: 0.3, alpha: 1), outline: 0.6)
    }

    static func flamingo(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        // ciambella
        let ring = CGMutablePath()
        ring.addEllipse(in: CGRect(x: c.x - r, y: c.y - r * 0.55, width: r * 2, height: r * 1.5))
        ring.addEllipse(in: CGRect(x: c.x - r * 0.45, y: c.y - r * 0.15, width: r * 0.9, height: r * 0.6))
        g.saveGState()
        g.addPath(ring)
        g.clip(using: .evenOdd)
        if let gr = gradient([col.mixed(with: .white, 0.5), col, col.darker(0.65)], [0, 0.5, 1]) {
            g.drawRadialGradient(gr, startCenter: CGPoint(x: c.x - r * 0.4, y: c.y - r * 0.3), startRadius: 0,
                                 endCenter: c, endRadius: r * 1.2, options: [.drawsAfterEndLocation])
        }
        g.restoreGState()
        g.addPath(ring)
        g.setStrokeColor(ink.cgColor)
        g.setLineWidth(1.5)
        g.strokePath()
        shine(g, CGPoint(x: c.x - r * 0.55, y: c.y - r * 0.2), r * 0.22, r * 0.1)
        // collo e testa
        let neck = CGMutablePath()
        neck.move(to: CGPoint(x: c.x + r * 0.55, y: c.y - r * 0.2))
        neck.addCurve(to: CGPoint(x: c.x + r * 0.35, y: c.y - r * 1.45), control1: CGPoint(x: c.x + r * 1.2, y: c.y - r * 0.7), control2: CGPoint(x: c.x - r * 0.1, y: c.y - r * 1.0))
        g.addPath(neck)
        g.setStrokeColor(ink.cgColor)
        g.setLineWidth(r * 0.36)
        g.setLineCap(.round)
        g.strokePath()
        g.addPath(neck)
        g.setStrokeColor(col.cgColor)
        g.setLineWidth(r * 0.24)
        g.strokePath()
        ball(g, CGPoint(x: c.x + r * 0.35, y: c.y - r * 1.5), r * 0.25, col, outline: 1.2)
        let beak = CGMutablePath()
        beak.move(to: CGPoint(x: c.x + r * 0.5, y: c.y - r * 1.58))
        beak.addLine(to: CGPoint(x: c.x + r * 0.95, y: c.y - r * 1.35))
        beak.addLine(to: CGPoint(x: c.x + r * 0.5, y: c.y - r * 1.4))
        beak.closeSubpath()
        fill(g, beak, UIColor(white: 0.95, alpha: 1), outline: 0.9)
        g.setFillColor(ink.cgColor)
        g.fill(CGRect(x: c.x + r * 0.78, y: c.y - r * 1.48, width: r * 0.18, height: r * 0.12))
        g.addPath(ellipse(CGPoint(x: c.x + r * 0.32, y: c.y - r * 1.55), r * 0.06, r * 0.06))
        g.fillPath()
    }

    static func fisher(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        // canna da pesca
        line(g, [CGPoint(x: c.x + r * 0.7, y: c.y + r * 0.2), CGPoint(x: c.x + r * 1.35, y: c.y - r * 1.5)], UIColor(red: 0.45, green: 0.3, blue: 0.15, alpha: 1), r * 0.12)
        g.move(to: CGPoint(x: c.x + r * 1.35, y: c.y - r * 1.5))
        g.addQuadCurve(to: CGPoint(x: c.x + r * 1.55, y: c.y - r * 0.4), control: CGPoint(x: c.x + r * 1.7, y: c.y - r * 1.2))
        g.setStrokeColor(UIColor(white: 1, alpha: 0.9).cgColor)
        g.setLineWidth(0.6)
        g.strokePath()
        ball(g, CGPoint(x: c.x + r * 1.55, y: c.y - r * 0.35), r * 0.12, UIColor(red: 1, green: 0.3, blue: 0.2, alpha: 1), outline: 0.6)
        ball(g, CGPoint(x: c.x + r * 0.75, y: c.y + r * 0.15), r * 0.27, skin, outline: 1)
        ball(g, CGPoint(x: c.x - r * 0.8, y: c.y + r * 0.2), r * 0.27, skin, outline: 1)
        fill(g, ellipse(CGPoint(x: c.x, y: c.y + r * 0.3), r * 0.75, r * 0.68), col, outline: 1.4)
        for s in [-1.0, 1.0] {
            fill(g, roundRect(CGRect(x: c.x + CGFloat(s) * r * 0.35 - r * 0.15, y: c.y + r * 0.2, width: r * 0.3, height: r * 0.3), r * 0.05), col.darker(0.8), outline: 0.8)
        }
        ball(g, CGPoint(x: c.x, y: c.y - r * 0.4), r * 0.5, skin, outline: 1.3)
        // cappello da pescatore
        fill(g, ellipse(CGPoint(x: c.x, y: c.y - r * 0.68), r * 0.72, r * 0.25), UIColor(red: 0.85, green: 0.80, blue: 0.62, alpha: 1), outline: 1.1)
        fill(g, ellipse(CGPoint(x: c.x, y: c.y - r * 0.82), r * 0.45, r * 0.3), UIColor(red: 0.88, green: 0.84, blue: 0.66, alpha: 1), outline: 1.1)
        eyes(g, CGPoint(x: c.x, y: c.y - r * 0.38), gap: r * 0.18, r: r * 0.11)
        g.setFillColor(UIColor(white: 0.85, alpha: 1).cgColor)
        g.addPath(ellipse(CGPoint(x: c.x, y: c.y - r * 0.08), r * 0.28, r * 0.16))
        g.fillPath()
    }

    static func jetski(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        for k in 0..<4 {
            g.setFillColor(UIColor(white: 1, alpha: 0.75 - CGFloat(k) * 0.15).cgColor)
            g.addPath(ellipse(CGPoint(x: c.x + CGFloat(k % 2 == 0 ? -1 : 1) * r * 0.35, y: c.y + r * (1.05 + CGFloat(k) * 0.18)), r * 0.25, r * 0.15))
            g.fillPath()
        }
        let hull = CGMutablePath()
        hull.move(to: CGPoint(x: c.x, y: c.y - r * 1.45))
        hull.addQuadCurve(to: CGPoint(x: c.x + r * 0.7, y: c.y + r * 1.0), control: CGPoint(x: c.x + r * 0.85, y: c.y - r * 0.6))
        hull.addLine(to: CGPoint(x: c.x - r * 0.7, y: c.y + r * 1.0))
        hull.addQuadCurve(to: CGPoint(x: c.x, y: c.y - r * 1.45), control: CGPoint(x: c.x - r * 0.85, y: c.y - r * 0.6))
        fill(g, hull, UIColor(white: 0.96, alpha: 1), outline: 1.5)
        g.saveGState()
        g.addPath(hull)
        g.clip()
        g.setFillColor(col.cgColor)
        g.fill(CGRect(x: c.x - r, y: c.y - r * 1.5, width: r * 2, height: r * 0.8))
        g.setFillColor(UIColor(red: 1, green: 0.85, blue: 0.2, alpha: 1).cgColor)
        g.fill(CGRect(x: c.x - r, y: c.y - r * 0.72, width: r * 2, height: r * 0.12))
        g.restoreGState()
        g.addPath(hull)
        g.setStrokeColor(ink.cgColor)
        g.setLineWidth(1.5)
        g.strokePath()
        fill(g, roundRect(CGRect(x: c.x - r * 0.28, y: c.y + r * 0.0, width: r * 0.56, height: r * 0.8), r * 0.25), UIColor(white: 0.15, alpha: 1), outline: 1)
        line(g, [CGPoint(x: c.x - r * 0.55, y: c.y - r * 0.35), CGPoint(x: c.x + r * 0.55, y: c.y - r * 0.35)], ink, r * 0.12)
        ball(g, CGPoint(x: c.x, y: c.y + r * 0.1), r * 0.38, tan, outline: 1.2)
        g.setFillColor(ink.cgColor)
        g.addPath(roundRect(CGRect(x: c.x - r * 0.3, y: c.y - r * 0.05, width: r * 0.6, height: r * 0.15), r * 0.07))
        g.fillPath()
    }

    static func sunscreen(_ g: CGContext, _ c: CGPoint, _ r: CGFloat) {
        let body = roundRect(CGRect(x: c.x - r * 0.6, y: c.y - r * 0.7, width: r * 1.2, height: r * 1.9), r * 0.35)
        fill(g, body, UIColor(red: 1, green: 0.85, blue: 0.25, alpha: 1), outline: 1.4, light: 0.6)
        fill(g, roundRect(CGRect(x: c.x - r * 0.3, y: c.y - r * 1.25, width: r * 0.6, height: r * 0.6), r * 0.12), UIColor(red: 1, green: 0.45, blue: 0.15, alpha: 1), outline: 1.2)
        ball(g, CGPoint(x: c.x, y: c.y + r * 0.25), r * 0.32, UIColor(red: 1, green: 0.55, blue: 0.1, alpha: 1), outline: 1)
        for k in 0..<8 {
            let a = CGFloat(k) * .pi / 4
            line(g, [CGPoint(x: c.x + cos(a) * r * 0.42, y: c.y + r * 0.25 + sin(a) * r * 0.42),
                     CGPoint(x: c.x + cos(a) * r * 0.55, y: c.y + r * 0.25 + sin(a) * r * 0.55)], UIColor(red: 1, green: 0.55, blue: 0.1, alpha: 1), r * 0.09)
        }
        shine(g, CGPoint(x: c.x - r * 0.32, y: c.y - r * 0.2), r * 0.1, r * 0.4)
    }

    static func twister(_ g: CGContext, _ c: CGPoint, _ r: CGFloat) {
        for k in 0..<5 {
            let y = c.y - r * 1.1 + CGFloat(k) * r * 0.5
            let w = r * (1.3 - CGFloat(k) * 0.22)
            let p = CGMutablePath()
            p.addEllipse(in: CGRect(x: c.x - w + CGFloat(k) * r * 0.08, y: y - r * 0.18, width: w * 2, height: r * 0.36))
            g.addPath(p)
            g.setStrokeColor(ink.cgColor)
            g.setLineWidth(r * 0.24)
            g.strokePath()
            g.addPath(p)
            g.setStrokeColor(UIColor(red: 0.70, green: 0.80, blue: 0.90, alpha: 1).mixed(with: .white, CGFloat(k) * 0.08).cgColor)
            g.setLineWidth(r * 0.15)
            g.strokePath()
        }
    }

    static func octopus(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        for k in 0..<8 {
            let a = CGFloat(k) / 8 * .pi * 2 + 0.2
            let p = CGMutablePath()
            let start = CGPoint(x: c.x + cos(a) * r * 0.5, y: c.y + r * 0.2 + sin(a) * r * 0.4)
            let end = CGPoint(x: c.x + cos(a) * r * 1.45, y: c.y + r * 0.2 + sin(a) * r * 1.1)
            p.move(to: start)
            p.addCurve(to: end, control1: CGPoint(x: start.x + cos(a + 0.9) * r * 0.6, y: start.y + sin(a + 0.9) * r * 0.6),
                       control2: CGPoint(x: end.x + cos(a - 1.2) * r * 0.4, y: end.y + sin(a - 1.2) * r * 0.4))
            g.addPath(p)
            g.setStrokeColor(ink.cgColor)
            g.setLineWidth(r * 0.34)
            g.setLineCap(.round)
            g.strokePath()
            g.addPath(p)
            g.setStrokeColor(col.cgColor)
            g.setLineWidth(r * 0.22)
            g.strokePath()
            g.setFillColor(UIColor(white: 1, alpha: 0.6).cgColor)
            g.addPath(ellipse(CGPoint(x: (start.x + end.x) / 2, y: (start.y + end.y) / 2), r * 0.05, r * 0.05))
            g.fillPath()
        }
        fill(g, ellipse(CGPoint(x: c.x, y: c.y - r * 0.2), r * 0.85, r * 0.95), col, outline: 1.6)
        shine(g, CGPoint(x: c.x - r * 0.3, y: c.y - r * 0.65), r * 0.28, r * 0.16)
        for (dx, dy) in [(0.4, -0.6), (-0.5, 0.1), (0.25, 0.15)] {
            g.setFillColor(col.darker(0.75).cgColor)
            g.addPath(ellipse(CGPoint(x: c.x + CGFloat(dx) * r, y: c.y + CGFloat(dy) * r), r * 0.1, r * 0.1))
            g.fillPath()
        }
        eyes(g, CGPoint(x: c.x, y: c.y - r * 0.05), gap: r * 0.3, r: r * 0.2)
    }

    // MARK: - Espansione

    static func person(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, shirt: UIColor, hair: UIColor?, skinTone: UIColor = skin,
                       headband: UIColor? = nil, chefHat: Bool = false) {
        ball(g, CGPoint(x: c.x - r * 0.85, y: c.y + r * 0.15), r * 0.28, skinTone, outline: 1.1)
        ball(g, CGPoint(x: c.x + r * 0.85, y: c.y + r * 0.15), r * 0.28, skinTone, outline: 1.1)
        fill(g, ellipse(CGPoint(x: c.x, y: c.y + r * 0.32), r * 0.76, r * 0.68), shirt, outline: 1.5)
        ball(g, CGPoint(x: c.x, y: c.y - r * 0.42), r * 0.52, skinTone, outline: 1.4)
        if let h = hair {
            g.saveGState()
            g.addPath(ellipse(CGPoint(x: c.x, y: c.y - r * 0.42), r * 0.52, r * 0.52))
            g.clip()
            g.setFillColor(h.cgColor)
            g.addPath(ellipse(CGPoint(x: c.x, y: c.y - r * 0.85), r * 0.68, r * 0.42))
            g.fillPath()
            g.restoreGState()
        }
        if let hb = headband {
            line(g, [CGPoint(x: c.x - r * 0.5, y: c.y - r * 0.62), CGPoint(x: c.x + r * 0.5, y: c.y - r * 0.62)], hb, r * 0.13)
        }
        if chefHat {
            fill(g, ellipse(CGPoint(x: c.x, y: c.y - r * 0.95), r * 0.45, r * 0.32), .white, outline: 1.1)
            fill(g, roundRect(CGRect(x: c.x - r * 0.35, y: c.y - r * 0.85, width: r * 0.7, height: r * 0.22), r * 0.05), .white, outline: 1)
        }
        eyes(g, CGPoint(x: c.x, y: c.y - r * 0.38), gap: r * 0.18, r: r * 0.12)
        smile(g, CGPoint(x: c.x, y: c.y - r * 0.15), r * 0.13)
    }

    static func hermit(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        for s in [-1.0, 1.0] {
            ball(g, CGPoint(x: c.x + CGFloat(s) * r * 0.7, y: c.y - r * 0.75), r * 0.32, UIColor(red: 0.95, green: 0.4, blue: 0.25, alpha: 1), outline: 1)
        }
        eyes(g, CGPoint(x: c.x, y: c.y - r * 0.95), gap: r * 0.28, r: r * 0.2)
        let shell = CGMutablePath()
        shell.move(to: CGPoint(x: c.x - r * 0.95, y: c.y + r * 0.6))
        shell.addQuadCurve(to: CGPoint(x: c.x + r * 0.2, y: c.y - r * 0.6), control: CGPoint(x: c.x - r * 1.0, y: c.y - r * 0.6))
        shell.addQuadCurve(to: CGPoint(x: c.x + r * 0.95, y: c.y + r * 0.6), control: CGPoint(x: c.x + r * 1.1, y: c.y - r * 0.2))
        shell.closeSubpath()
        fill(g, shell, col, outline: 1.4, light: 0.5)
        for k in 0..<3 {
            g.addPath(ellipse(CGPoint(x: c.x - r * 0.05, y: c.y + r * 0.05), r * (0.65 - CGFloat(k) * 0.2), r * (0.45 - CGFloat(k) * 0.14)))
        }
        g.setStrokeColor(col.darker(0.6).cgColor)
        g.setLineWidth(1)
        g.strokePath()
    }

    static func waterGun(_ g: CGContext, _ c: CGPoint, _ r: CGFloat) {
        fill(g, roundRect(CGRect(x: c.x + r * 0.55, y: c.y - r * 0.55, width: r * 0.35, height: r * 0.8), r * 0.1), UIColor(red: 0.2, green: 0.75, blue: 0.3, alpha: 1), outline: 1)
        ball(g, CGPoint(x: c.x + r * 0.72, y: c.y - r * 0.75), r * 0.2, UIColor(red: 1, green: 0.5, blue: 0.1, alpha: 1), outline: 0.9)
        g.setFillColor(UIColor(red: 0.6, green: 0.85, blue: 1, alpha: 0.9).cgColor)
        for k in 0..<3 {
            g.addPath(ellipse(CGPoint(x: c.x + r * 0.72, y: c.y - r * (1.05 + CGFloat(k) * 0.25)), r * 0.08, r * 0.1))
        }
        g.fillPath()
    }

    static func mosquito(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        for s in [-1.0, 1.0] {
            g.saveGState()
            g.setAlpha(0.7)
            fill(g, ellipse(CGPoint(x: c.x + CGFloat(s) * r * 0.85, y: c.y - r * 0.1), r * 0.75, r * 0.4), UIColor(red: 0.85, green: 0.92, blue: 1, alpha: 1), outline: 0.8)
            g.restoreGState()
        }
        fill(g, ellipse(CGPoint(x: c.x, y: c.y + r * 0.35), r * 0.35, r * 0.7), col, outline: 1)
        ball(g, CGPoint(x: c.x, y: c.y - r * 0.45), r * 0.38, col, outline: 1)
        line(g, [CGPoint(x: c.x, y: c.y - r * 0.8), CGPoint(x: c.x, y: c.y - r * 1.5)], ink, r * 0.12)
        g.setFillColor(UIColor(red: 1, green: 0.2, blue: 0.2, alpha: 1).cgColor)
        for s in [-1.0, 1.0] { g.addPath(ellipse(CGPoint(x: c.x + CGFloat(s) * r * 0.18, y: c.y - r * 0.5), r * 0.12, r * 0.12)) }
        g.fillPath()
    }

    static func bucket(_ g: CGContext, _ c: CGPoint, _ r: CGFloat) {
        let body = CGMutablePath()
        body.move(to: CGPoint(x: c.x - r * 0.8, y: c.y - r * 0.5))
        body.addLine(to: CGPoint(x: c.x + r * 0.8, y: c.y - r * 0.5))
        body.addLine(to: CGPoint(x: c.x + r * 0.6, y: c.y + r * 1.0))
        body.addLine(to: CGPoint(x: c.x - r * 0.6, y: c.y + r * 1.0))
        body.closeSubpath()
        fill(g, body, UIColor(red: 0.2, green: 0.55, blue: 0.95, alpha: 1), outline: 1.4)
        fill(g, ellipse(CGPoint(x: c.x, y: c.y - r * 0.5), r * 0.8, r * 0.25), UIColor(red: 0.6, green: 0.85, blue: 1, alpha: 1), outline: 1.2)
        g.addArc(center: CGPoint(x: c.x, y: c.y - r * 0.4), radius: r * 0.85, startAngle: .pi * 1.1, endAngle: .pi * 1.9, clockwise: false)
        g.setStrokeColor(ink.cgColor)
        g.setLineWidth(1.4)
        g.strokePath()
        for k in 0..<4 {
            ball(g, CGPoint(x: c.x + CGFloat(k - 2) * r * 0.35 + r * 0.15, y: c.y - r * (0.95 + CGFloat(k % 2) * 0.3)), r * 0.14, UIColor(red: 0.6, green: 0.85, blue: 1, alpha: 1), outline: 0.7)
        }
    }

    static func paddle(_ g: CGContext, _ c: CGPoint, _ r: CGFloat) {
        line(g, [CGPoint(x: c.x + r * 0.85, y: c.y + r * 0.15), CGPoint(x: c.x + r * 1.05, y: c.y - r * 0.35)], UIColor(red: 0.5, green: 0.35, blue: 0.2, alpha: 1), r * 0.14)
        fill(g, ellipse(CGPoint(x: c.x + r * 1.15, y: c.y - r * 0.75), r * 0.42, r * 0.5), UIColor(red: 0.9, green: 0.3, blue: 0.3, alpha: 1), outline: 1.1)
        ball(g, CGPoint(x: c.x - r * 1.0, y: c.y - r * 0.9), r * 0.16, UIColor(red: 1, green: 0.95, blue: 0.3, alpha: 1), outline: 0.8)
    }

    static func clam(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        let shell = CGMutablePath()
        shell.move(to: CGPoint(x: c.x - r, y: c.y + r * 0.3))
        shell.addQuadCurve(to: CGPoint(x: c.x + r, y: c.y + r * 0.3), control: CGPoint(x: c.x, y: c.y - r * 1.5))
        shell.addQuadCurve(to: CGPoint(x: c.x - r, y: c.y + r * 0.3), control: CGPoint(x: c.x, y: c.y + r * 0.9))
        fill(g, shell, col, outline: 1.2)
        for k in -2...2 {
            line(g, [CGPoint(x: c.x, y: c.y + r * 0.45), CGPoint(x: c.x + CGFloat(k) * r * 0.35, y: c.y - r * 0.4)], col.darker(0.7), 0.7)
        }
        eyes(g, CGPoint(x: c.x, y: c.y - r * 0.05), gap: r * 0.35, r: r * 0.26)
    }

    static func volley(_ g: CGContext, _ c: CGPoint, _ r: CGFloat) {
        let b = CGPoint(x: c.x + r * 0.95, y: c.y - r * 0.85)
        ball(g, b, r * 0.35, UIColor(white: 0.97, alpha: 1), outline: 1)
        line(g, [CGPoint(x: b.x - r * 0.3, y: b.y), CGPoint(x: b.x + r * 0.3, y: b.y)], UIColor(red: 0.2, green: 0.45, blue: 0.85, alpha: 1), r * 0.08)
        line(g, [CGPoint(x: b.x, y: b.y - r * 0.3), CGPoint(x: b.x, y: b.y + r * 0.3)], UIColor(red: 1, green: 0.8, blue: 0.2, alpha: 1), r * 0.08)
    }

    static func hut(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        let box = CGRect(x: c.x - r * 0.85, y: c.y - r * 0.5, width: r * 1.7, height: r * 1.5)
        g.saveGState()
        g.addPath(roundRect(box, r * 0.1))
        g.clip()
        for k in 0..<6 {
            (k % 2 == 0 ? col : UIColor.white).setFill()
            g.fill(CGRect(x: box.minX + CGFloat(k) * box.width / 6, y: box.minY, width: box.width / 6 + 0.5, height: box.height))
        }
        if let gr = gradient([UIColor(white: 1, alpha: 0.25), UIColor(white: 0, alpha: 0.25)], [0, 1]) {
            g.drawLinearGradient(gr, start: CGPoint(x: box.minX, y: 0), end: CGPoint(x: box.maxX, y: 0), options: [])
        }
        g.restoreGState()
        g.addPath(roundRect(box, r * 0.1))
        g.setStrokeColor(ink.cgColor)
        g.setLineWidth(1.5)
        g.strokePath()
        fill(g, roundRect(CGRect(x: c.x - r * 0.3, y: c.y + r * 0.2, width: r * 0.6, height: r * 0.8), r * 0.08), UIColor(red: 0.6, green: 0.42, blue: 0.24, alpha: 1), outline: 1.1)
        let roof = CGMutablePath()
        roof.move(to: CGPoint(x: c.x - r * 1.05, y: c.y - r * 0.45))
        roof.addLine(to: CGPoint(x: c.x, y: c.y - r * 1.35))
        roof.addLine(to: CGPoint(x: c.x + r * 1.05, y: c.y - r * 0.45))
        roof.closeSubpath()
        fill(g, roof, UIColor(red: 0.95, green: 0.35, blue: 0.3, alpha: 1), outline: 1.4)
        ball(g, CGPoint(x: c.x, y: c.y - r * 0.75), r * 0.15, UIColor(red: 1, green: 0.9, blue: 0.4, alpha: 1), outline: 0.8)
    }

    static func kite(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        g.move(to: CGPoint(x: c.x, y: c.y + r * 0.9))
        g.addCurve(to: CGPoint(x: c.x + r * 0.4, y: c.y + r * 1.6), control1: CGPoint(x: c.x + r * 0.5, y: c.y + r * 1.1), control2: CGPoint(x: c.x - r * 0.3, y: c.y + r * 1.4))
        g.setStrokeColor(ink.cgColor)
        g.setLineWidth(0.9)
        g.strokePath()
        for k in 0..<3 {
            ball(g, CGPoint(x: c.x + r * (0.1 + CGFloat(k) * 0.12), y: c.y + r * (1.1 + CGFloat(k) * 0.2)), r * 0.1,
                 [UIColor.yellow, UIColor.cyan, UIColor.green][k], outline: 0.6)
        }
        let cols = [col, UIColor(red: 1, green: 0.85, blue: 0.2, alpha: 1), UIColor(red: 0.2, green: 0.6, blue: 1, alpha: 1), col.darker(0.8)]
        let pts = [CGPoint(x: c.x, y: c.y - r * 1.2), CGPoint(x: c.x + r * 0.85, y: c.y - r * 0.15), CGPoint(x: c.x, y: c.y + r * 0.9), CGPoint(x: c.x - r * 0.85, y: c.y - r * 0.15)]
        for k in 0..<4 {
            let p = CGMutablePath()
            p.move(to: CGPoint(x: c.x, y: c.y - r * 0.15))
            p.addLine(to: pts[k])
            p.addLine(to: pts[(k + 1) % 4])
            p.closeSubpath()
            fill(g, p, cols[k], outline: 1.1)
        }
    }

    static func bodybuilder(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        for s in [-1.0, 1.0] {
            ball(g, CGPoint(x: c.x + CGFloat(s) * r * 0.95, y: c.y + r * 0.05), r * 0.38, col, outline: 1.3)
            ball(g, CGPoint(x: c.x + CGFloat(s) * r * 1.05, y: c.y - r * 0.45), r * 0.28, col, outline: 1.2)
        }
        fill(g, ellipse(CGPoint(x: c.x, y: c.y + r * 0.3), r * 0.82, r * 0.72), col, outline: 1.6)
        line(g, [CGPoint(x: c.x, y: c.y + r * 0.0), CGPoint(x: c.x, y: c.y + r * 0.6)], col.darker(0.75), 1)
        line(g, [CGPoint(x: c.x - r * 0.4, y: c.y + r * 0.15), CGPoint(x: c.x + r * 0.4, y: c.y + r * 0.15)], col.darker(0.75), 1)
        fill(g, roundRect(CGRect(x: c.x - r * 0.55, y: c.y + r * 0.7, width: r * 1.1, height: r * 0.3), r * 0.1), UIColor(red: 0.2, green: 0.3, blue: 0.9, alpha: 1), outline: 1)
        ball(g, CGPoint(x: c.x, y: c.y - r * 0.45), r * 0.45, col, outline: 1.4)
        g.setFillColor(ink.cgColor)
        g.addPath(roundRect(CGRect(x: c.x - r * 0.38, y: c.y - r * 0.55, width: r * 0.76, height: r * 0.17), r * 0.08))
        g.fillPath()
        smile(g, CGPoint(x: c.x, y: c.y - r * 0.25), r * 0.14)
    }

    static func spatula(_ g: CGContext, _ c: CGPoint, _ r: CGFloat) {
        line(g, [CGPoint(x: c.x + r * 0.85, y: c.y + r * 0.15), CGPoint(x: c.x + r * 1.1, y: c.y - r * 0.5)], UIColor(red: 0.35, green: 0.25, blue: 0.15, alpha: 1), r * 0.14)
        fill(g, roundRect(CGRect(x: c.x + r * 0.9, y: c.y - r * 1.05, width: r * 0.45, height: r * 0.55), r * 0.08), UIColor(white: 0.75, alpha: 1), outline: 1)
    }

    static func diver(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        for s in [-1.0, 1.0] {
            fill(g, ellipse(CGPoint(x: c.x + CGFloat(s) * r * 0.35, y: c.y + r * 1.15), r * 0.22, r * 0.45), UIColor(red: 1, green: 0.85, blue: 0.1, alpha: 1), outline: 1)
        }
        fill(g, roundRect(CGRect(x: c.x - r * 0.25, y: c.y - r * 0.1, width: r * 0.5, height: r * 0.9), r * 0.2), UIColor(white: 0.7, alpha: 1), outline: 1)
        person(g, c, r, shirt: col, hair: col, skinTone: tan)
        fill(g, roundRect(CGRect(x: c.x - r * 0.42, y: c.y - r * 0.6, width: r * 0.84, height: r * 0.35), r * 0.12), UIColor(red: 0.5, green: 0.85, blue: 1, alpha: 0.9), outline: 1.2)
        line(g, [CGPoint(x: c.x + r * 0.85, y: c.y + r * 0.15), CGPoint(x: c.x + r * 0.95, y: c.y - r * 1.1)], UIColor(white: 0.4, alpha: 1), r * 0.12)
    }

    static func grill(_ g: CGContext, _ c: CGPoint, _ r: CGFloat) {
        for s in [-1.0, 0.0, 1.0] {
            line(g, [CGPoint(x: c.x, y: c.y + r * 0.3), CGPoint(x: c.x + CGFloat(s) * r * 0.75, y: c.y + r * 1.15)], UIColor(white: 0.25, alpha: 1), r * 0.12)
        }
        fill(g, ellipse(CGPoint(x: c.x, y: c.y + r * 0.1), r * 1.0, r * 0.7), UIColor(white: 0.2, alpha: 1), outline: 1.5)
        for k in 0..<5 {
            let y = c.y - r * 0.25 + CGFloat(k) * r * 0.17
            line(g, [CGPoint(x: c.x - r * 0.75, y: y), CGPoint(x: c.x + r * 0.75, y: y)], UIColor(white: 0.55, alpha: 1), 0.8)
        }
        for (dx, col) in [(-0.4, UIColor(red: 0.75, green: 0.35, blue: 0.2, alpha: 1)), (0.35, UIColor(red: 0.8, green: 0.4, blue: 0.25, alpha: 1))] {
            fill(g, roundRect(CGRect(x: c.x + CGFloat(dx) * r - r * 0.12, y: c.y - r * 0.3, width: r * 0.24, height: r * 0.75), r * 0.12), col, outline: 0.9)
        }
        for k in 0..<3 {
            let f = CGMutablePath()
            let x = c.x + CGFloat(k - 1) * r * 0.45
            f.move(to: CGPoint(x: x - r * 0.18, y: c.y - r * 0.4))
            f.addQuadCurve(to: CGPoint(x: x, y: c.y - r * 1.1), control: CGPoint(x: x - r * 0.25, y: c.y - r * 0.8))
            f.addQuadCurve(to: CGPoint(x: x + r * 0.18, y: c.y - r * 0.4), control: CGPoint(x: x + r * 0.25, y: c.y - r * 0.7))
            f.closeSubpath()
            fill(g, f, UIColor(red: 1, green: 0.55, blue: 0.1, alpha: 1), outline: 0.9, light: 0.7)
        }
    }

    static func slush(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        let cup = CGMutablePath()
        cup.move(to: CGPoint(x: c.x - r * 0.7, y: c.y - r * 0.2))
        cup.addLine(to: CGPoint(x: c.x + r * 0.7, y: c.y - r * 0.2))
        cup.addLine(to: CGPoint(x: c.x + r * 0.45, y: c.y + r * 1.1))
        cup.addLine(to: CGPoint(x: c.x - r * 0.45, y: c.y + r * 1.1))
        cup.closeSubpath()
        fill(g, cup, UIColor(white: 0.96, alpha: 1), outline: 1.3)
        line(g, [CGPoint(x: c.x - r * 0.6, y: c.y + r * 0.3), CGPoint(x: c.x + r * 0.6, y: c.y + r * 0.3)], UIColor(red: 1, green: 0.35, blue: 0.35, alpha: 1), r * 0.18)
        for (dx, dy, rr) in [(-0.35, -0.35, 0.4), (0.3, -0.4, 0.42), (0.0, -0.7, 0.45)] {
            ball(g, CGPoint(x: c.x + CGFloat(dx) * r, y: c.y + CGFloat(dy) * r), CGFloat(rr) * r, col, outline: 1.1)
        }
        line(g, [CGPoint(x: c.x + r * 0.2, y: c.y - r * 0.6), CGPoint(x: c.x + r * 0.55, y: c.y - r * 1.5)], UIColor(red: 1, green: 0.3, blue: 0.6, alpha: 1), r * 0.14)
    }

    static func rocket(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        line(g, [CGPoint(x: c.x, y: c.y + r * 0.4), CGPoint(x: c.x, y: c.y + r * 1.5)], UIColor(red: 0.6, green: 0.45, blue: 0.25, alpha: 1), r * 0.1)
        fill(g, roundRect(CGRect(x: c.x - r * 0.3, y: c.y - r * 0.7, width: r * 0.6, height: r * 1.2), r * 0.1), col, outline: 1.3)
        line(g, [CGPoint(x: c.x - r * 0.3, y: c.y - r * 0.1), CGPoint(x: c.x + r * 0.3, y: c.y - r * 0.1)], UIColor(red: 1, green: 0.9, blue: 0.3, alpha: 1), r * 0.14)
        let tip = CGMutablePath()
        tip.move(to: CGPoint(x: c.x - r * 0.35, y: c.y - r * 0.7))
        tip.addLine(to: CGPoint(x: c.x, y: c.y - r * 1.3))
        tip.addLine(to: CGPoint(x: c.x + r * 0.35, y: c.y - r * 0.7))
        tip.closeSubpath()
        fill(g, tip, UIColor(red: 1, green: 0.85, blue: 0.2, alpha: 1), outline: 1.1)
        for k in 0..<8 {
            let a = CGFloat(k) * .pi / 4
            line(g, [CGPoint(x: c.x + cos(a) * r * 0.9, y: c.y - r * 1.25 + sin(a) * r * 0.4),
                     CGPoint(x: c.x + cos(a) * r * 1.2, y: c.y - r * 1.25 + sin(a) * r * 0.55)], UIColor(red: 1, green: 0.8, blue: 0.2, alpha: 1), r * 0.08)
        }
    }

    static func dolphin(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        let tail = CGMutablePath()
        tail.move(to: CGPoint(x: c.x, y: c.y + r * 0.9))
        tail.addLine(to: CGPoint(x: c.x - r * 0.55, y: c.y + r * 1.4))
        tail.addQuadCurve(to: CGPoint(x: c.x + r * 0.55, y: c.y + r * 1.4), control: CGPoint(x: c.x, y: c.y + r * 1.1))
        tail.closeSubpath()
        fill(g, tail, col.darker(0.85), outline: 1.1)
        for s in [-1.0, 1.0] {
            fill(g, ellipse(CGPoint(x: c.x + CGFloat(s) * r * 0.6, y: c.y + r * 0.1), r * 0.4, r * 0.18), col.darker(0.85), outline: 1)
        }
        let body = CGMutablePath()
        body.move(to: CGPoint(x: c.x, y: c.y - r * 1.4))
        body.addQuadCurve(to: CGPoint(x: c.x, y: c.y + r * 1.0), control: CGPoint(x: c.x + r * 1.0, y: c.y - r * 0.3))
        body.addQuadCurve(to: CGPoint(x: c.x, y: c.y - r * 1.4), control: CGPoint(x: c.x - r * 1.0, y: c.y - r * 0.3))
        fill(g, body, col, outline: 1.5)
        line(g, [CGPoint(x: c.x, y: c.y - r * 0.6), CGPoint(x: c.x, y: c.y + r * 0.6)], col.mixed(with: .white, 0.45), r * 0.22)
        eyes(g, CGPoint(x: c.x, y: c.y - r * 0.75), gap: r * 0.25, r: r * 0.11)
        smile(g, CGPoint(x: c.x, y: c.y - r * 1.15), r * 0.12)
    }

    static func netIcon(_ g: CGContext, _ c: CGPoint, _ r: CGFloat) {
        crab(g, CGPoint(x: c.x, y: c.y + r * 0.15), r * 0.7, UIColor(red: 0.95, green: 0.42, blue: 0.2, alpha: 1))
        g.saveGState()
        g.addPath(ellipse(c, r * 1.15, r * 1.15))
        g.clip()
        for k in -4...4 {
            let o = CGFloat(k) * r * 0.3
            line(g, [CGPoint(x: c.x + o - r, y: c.y - r * 1.2), CGPoint(x: c.x + o + r, y: c.y + r * 1.2)], UIColor(red: 0.55, green: 0.45, blue: 0.3, alpha: 0.85), 0.9)
            line(g, [CGPoint(x: c.x + o + r, y: c.y - r * 1.2), CGPoint(x: c.x + o - r, y: c.y + r * 1.2)], UIColor(red: 0.55, green: 0.45, blue: 0.3, alpha: 0.85), 0.9)
        }
        g.restoreGState()
        g.addPath(ellipse(c, r * 1.15, r * 1.15))
        g.setStrokeColor(UIColor(red: 0.45, green: 0.32, blue: 0.18, alpha: 1).cgColor)
        g.setLineWidth(2)
        g.strokePath()
    }

    static func mermaid(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        let tail = CGMutablePath()
        tail.move(to: CGPoint(x: c.x - r * 0.55, y: c.y + r * 0.2))
        tail.addQuadCurve(to: CGPoint(x: c.x + r * 0.1, y: c.y + r * 1.25), control: CGPoint(x: c.x - r * 0.5, y: c.y + r * 0.9))
        tail.addLine(to: CGPoint(x: c.x - r * 0.35, y: c.y + r * 1.6))
        tail.addLine(to: CGPoint(x: c.x + r * 0.55, y: c.y + r * 1.55))
        tail.addLine(to: CGPoint(x: c.x + r * 0.3, y: c.y + r * 1.2))
        tail.addQuadCurve(to: CGPoint(x: c.x + r * 0.55, y: c.y + r * 0.2), control: CGPoint(x: c.x + r * 0.6, y: c.y + r * 0.7))
        tail.closeSubpath()
        fill(g, tail, col, outline: 1.3, light: 0.55)
        ball(g, CGPoint(x: c.x - r * 0.75, y: c.y - r * 0.05), r * 0.24, skin, outline: 1)
        ball(g, CGPoint(x: c.x + r * 0.75, y: c.y - r * 0.05), r * 0.24, skin, outline: 1)
        fill(g, ellipse(CGPoint(x: c.x, y: c.y + r * 0.05), r * 0.55, r * 0.45), skin, outline: 1.3)
        for s in [-1.0, 1.0] {
            fill(g, ellipse(CGPoint(x: c.x + CGFloat(s) * r * 0.22, y: c.y - r * 0.02), r * 0.2, r * 0.16), UIColor(red: 0.95, green: 0.45, blue: 0.6, alpha: 1), outline: 0.8)
        }
        // capelli lunghi
        fill(g, ellipse(CGPoint(x: c.x, y: c.y - r * 0.55), r * 0.72, r * 0.62), UIColor(red: 0.95, green: 0.35, blue: 0.25, alpha: 1), outline: 1.3)
        ball(g, CGPoint(x: c.x, y: c.y - r * 0.5), r * 0.42, skin, outline: 1.2)
        eyes(g, CGPoint(x: c.x, y: c.y - r * 0.5), gap: r * 0.15, r: r * 0.1)
        smile(g, CGPoint(x: c.x, y: c.y - r * 0.3), r * 0.1)
        ball(g, CGPoint(x: c.x + r * 0.3, y: c.y - r * 0.85), r * 0.12, UIColor(red: 1, green: 0.85, blue: 0.9, alpha: 1), outline: 0.7)
    }

    static func whale(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        let tail = CGMutablePath()
        tail.move(to: CGPoint(x: c.x, y: c.y + r * 0.95))
        tail.addQuadCurve(to: CGPoint(x: c.x - r * 0.75, y: c.y + r * 1.45), control: CGPoint(x: c.x - r * 0.3, y: c.y + r * 1.4))
        tail.addQuadCurve(to: CGPoint(x: c.x, y: c.y + r * 1.2), control: CGPoint(x: c.x - r * 0.3, y: c.y + r * 1.15))
        tail.addQuadCurve(to: CGPoint(x: c.x + r * 0.75, y: c.y + r * 1.45), control: CGPoint(x: c.x + r * 0.3, y: c.y + r * 1.15))
        tail.addQuadCurve(to: CGPoint(x: c.x, y: c.y + r * 0.95), control: CGPoint(x: c.x + r * 0.3, y: c.y + r * 1.4))
        fill(g, tail, col.darker(0.85), outline: 1.3)
        fill(g, ellipse(CGPoint(x: c.x, y: c.y - r * 0.05), r * 0.95, r * 1.15), col, outline: 1.8)
        fill(g, ellipse(CGPoint(x: c.x, y: c.y + r * 0.2), r * 0.55, r * 0.7), col.mixed(with: .white, 0.5), outline: 0)
        for k in 0..<4 {
            line(g, [CGPoint(x: c.x - r * 0.4, y: c.y + r * (0.0 + CGFloat(k) * 0.2)), CGPoint(x: c.x + r * 0.4, y: c.y + r * (0.0 + CGFloat(k) * 0.2))], col.darker(0.8), 0.6)
        }
        eyes(g, CGPoint(x: c.x, y: c.y - r * 0.55), gap: r * 0.45, r: r * 0.12)
        // spruzzo
        for k in 0..<5 {
            let a = -CGFloat.pi / 2 + CGFloat(k - 2) * 0.35
            line(g, [CGPoint(x: c.x, y: c.y - r * 1.15), CGPoint(x: c.x + cos(a) * r * 0.5, y: c.y - r * 1.15 + sin(a) * r * 0.5)], UIColor(red: 0.7, green: 0.9, blue: 1, alpha: 1), r * 0.1)
        }
    }

    static func djBooth(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        for s in [-1.0, 1.0] {
            fill(g, roundRect(CGRect(x: c.x + CGFloat(s) * r * 0.95 - r * 0.3, y: c.y - r * 0.9, width: r * 0.6, height: r * 1.0), r * 0.1), UIColor(white: 0.18, alpha: 1), outline: 1.2)
            ball(g, CGPoint(x: c.x + CGFloat(s) * r * 0.95, y: c.y - r * 0.55), r * 0.2, UIColor(white: 0.45, alpha: 1), outline: 0.8)
        }
        person(g, CGPoint(x: c.x, y: c.y - r * 0.35), r * 0.75, shirt: col, hair: UIColor(red: 0.15, green: 0.12, blue: 0.1, alpha: 1))
        g.addArc(center: CGPoint(x: c.x, y: c.y - r * 0.7), radius: r * 0.45, startAngle: .pi, endAngle: 0, clockwise: false)
        g.setStrokeColor(ink.cgColor)
        g.setLineWidth(r * 0.12)
        g.strokePath()
        for s in [-1.0, 1.0] { ball(g, CGPoint(x: c.x + CGFloat(s) * r * 0.45, y: c.y - r * 0.65), r * 0.14, UIColor(red: 1, green: 0.3, blue: 0.6, alpha: 1), outline: 0.8) }
        fill(g, roundRect(CGRect(x: c.x - r * 1.0, y: c.y + r * 0.2, width: r * 2.0, height: r * 0.8), r * 0.12), UIColor(white: 0.22, alpha: 1), outline: 1.4)
        for s in [-1.0, 1.0] {
            ball(g, CGPoint(x: c.x + CGFloat(s) * r * 0.5, y: c.y + r * 0.6), r * 0.28, UIColor(white: 0.08, alpha: 1), outline: 1)
            g.setFillColor(col.cgColor)
            g.addPath(ellipse(CGPoint(x: c.x + CGFloat(s) * r * 0.5, y: c.y + r * 0.6), r * 0.09, r * 0.09))
            g.fillPath()
        }
        line(g, [CGPoint(x: c.x - r * 0.1, y: c.y + r * 0.4), CGPoint(x: c.x + r * 0.1, y: c.y + r * 0.8)], col.mixed(with: .white, 0.4), r * 0.08)
    }

    static func watermelon(_ g: CGContext, _ c: CGPoint, _ r: CGFloat) {
        fill(g, ellipse(c, r * 1.1, r * 0.85), UIColor(red: 0.2, green: 0.6, blue: 0.25, alpha: 1), outline: 1.5)
        g.saveGState()
        g.addPath(ellipse(c, r * 1.1, r * 0.85))
        g.clip()
        for k in -3...3 {
            line(g, [CGPoint(x: c.x + CGFloat(k) * r * 0.35, y: c.y - r), CGPoint(x: c.x + CGFloat(k) * r * 0.35 + r * 0.15, y: c.y + r)],
                 UIColor(red: 0.12, green: 0.4, blue: 0.15, alpha: 1), r * 0.14)
        }
        g.restoreGState()
        shine(g, CGPoint(x: c.x - r * 0.4, y: c.y - r * 0.35), r * 0.35, r * 0.14)
        let slice = CGMutablePath()
        slice.move(to: CGPoint(x: c.x + r * 0.2, y: c.y + r * 0.9))
        slice.addArc(center: CGPoint(x: c.x + r * 0.2, y: c.y + r * 0.9), radius: r * 0.75, startAngle: .pi * 1.05, endAngle: .pi * 1.6, clockwise: false)
        slice.closeSubpath()
        fill(g, slice, UIColor(red: 1, green: 0.3, blue: 0.35, alpha: 1), outline: 1)
    }

    static func swimmer(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        g.setFillColor(UIColor(red: 0.6, green: 0.85, blue: 1, alpha: 0.7).cgColor)
        g.addPath(ellipse(CGPoint(x: c.x, y: c.y + r * 0.3), r * 1.2, r * 0.5))
        g.fillPath()
        for s in [-1.0, 1.0] {
            line(g, [CGPoint(x: c.x + CGFloat(s) * r * 0.4, y: c.y), CGPoint(x: c.x + CGFloat(s) * r * 1.1, y: c.y - r * 0.6)], ink, r * 0.36)
            line(g, [CGPoint(x: c.x + CGFloat(s) * r * 0.4, y: c.y), CGPoint(x: c.x + CGFloat(s) * r * 1.05, y: c.y - r * 0.6)], skin, r * 0.24)
        }
        ball(g, CGPoint(x: c.x, y: c.y - r * 0.15), r * 0.55, skin, outline: 1.3)
        fill(g, ellipse(CGPoint(x: c.x, y: c.y - r * 0.4), r * 0.55, r * 0.3), col, outline: 1.1)
        fill(g, roundRect(CGRect(x: c.x - r * 0.4, y: c.y - r * 0.22, width: r * 0.8, height: r * 0.2), r * 0.08), UIColor(red: 0.3, green: 0.8, blue: 1, alpha: 0.9), outline: 0.8)
    }

    static func turtle(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        let skinG = UIColor(red: 0.55, green: 0.75, blue: 0.45, alpha: 1)
        for (dx, dy) in [(-0.85, -0.55), (0.85, -0.55), (-0.85, 0.6), (0.85, 0.6)] {
            fill(g, ellipse(CGPoint(x: c.x + CGFloat(dx) * r, y: c.y + CGFloat(dy) * r), r * 0.3, r * 0.22), skinG, outline: 1)
        }
        ball(g, CGPoint(x: c.x, y: c.y - r * 1.05), r * 0.32, skinG, outline: 1.1)
        eyes(g, CGPoint(x: c.x, y: c.y - r * 1.1), gap: r * 0.15, r: r * 0.09)
        fill(g, ellipse(c, r * 0.95, r * 1.0), col, outline: 1.6)
        let hex = col.darker(0.7)
        g.setStrokeColor(hex.cgColor)
        g.setLineWidth(1.1)
        g.addPath(ellipse(c, r * 0.35, r * 0.38))
        for k in 0..<6 {
            let a = CGFloat(k) * .pi / 3
            g.move(to: CGPoint(x: c.x + cos(a) * r * 0.35, y: c.y + sin(a) * r * 0.38))
            g.addLine(to: CGPoint(x: c.x + cos(a) * r * 0.9, y: c.y + sin(a) * r * 0.95))
        }
        g.strokePath()
        shine(g, CGPoint(x: c.x - r * 0.35, y: c.y - r * 0.45), r * 0.25, r * 0.12)
    }

    static func urchin(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        for k in 0..<18 {
            let a = CGFloat(k) / 18 * .pi * 2
            line(g, [CGPoint(x: c.x + cos(a) * r * 0.5, y: c.y + sin(a) * r * 0.5), CGPoint(x: c.x + cos(a) * r * 1.3, y: c.y + sin(a) * r * 1.3)], col.darker(0.6), r * 0.12)
        }
        ball(g, c, r * 0.65, col, outline: 1.3)
        shine(g, CGPoint(x: c.x - r * 0.2, y: c.y - r * 0.25), r * 0.2, r * 0.12)
    }

    static func pelican(_ g: CGContext, _ c: CGPoint, _ r: CGFloat) {
        let white = UIColor(white: 0.97, alpha: 1)
        for s in [-1.0, 1.0] {
            let wing = CGMutablePath()
            wing.move(to: CGPoint(x: c.x + CGFloat(s) * r * 0.3, y: c.y - r * 0.2))
            wing.addQuadCurve(to: CGPoint(x: c.x + CGFloat(s) * r * 1.55, y: c.y + r * 0.1), control: CGPoint(x: c.x + CGFloat(s) * r * 1.0, y: c.y - r * 0.8))
            wing.addQuadCurve(to: CGPoint(x: c.x + CGFloat(s) * r * 0.3, y: c.y + r * 0.4), control: CGPoint(x: c.x + CGFloat(s) * r * 1.0, y: c.y + r * 0.3))
            wing.closeSubpath()
            fill(g, wing, UIColor(white: 0.88, alpha: 1), outline: 1.2)
        }
        fill(g, ellipse(CGPoint(x: c.x, y: c.y + r * 0.2), r * 0.5, r * 0.75), white, outline: 1.3)
        ball(g, CGPoint(x: c.x, y: c.y - r * 0.55), r * 0.35, white, outline: 1.2)
        let beak = CGMutablePath()
        beak.move(to: CGPoint(x: c.x - r * 0.15, y: c.y - r * 0.75))
        beak.addQuadCurve(to: CGPoint(x: c.x, y: c.y - r * 1.65), control: CGPoint(x: c.x - r * 0.3, y: c.y - r * 1.3))
        beak.addQuadCurve(to: CGPoint(x: c.x + r * 0.15, y: c.y - r * 0.75), control: CGPoint(x: c.x + r * 0.3, y: c.y - r * 1.3))
        beak.closeSubpath()
        fill(g, beak, UIColor(red: 1, green: 0.7, blue: 0.2, alpha: 1), outline: 1)
        eyes(g, CGPoint(x: c.x, y: c.y - r * 0.6), gap: r * 0.16, r: r * 0.1)
    }

    static func camera(_ g: CGContext, _ c: CGPoint, _ r: CGFloat) {
        fill(g, roundRect(CGRect(x: c.x + r * 0.45, y: c.y - r * 0.6, width: r * 0.8, height: r * 0.55), r * 0.1), UIColor(white: 0.18, alpha: 1), outline: 1.1)
        ball(g, CGPoint(x: c.x + r * 0.85, y: c.y - r * 0.33), r * 0.18, UIColor(red: 0.4, green: 0.6, blue: 0.9, alpha: 1), outline: 0.8)
        g.setFillColor(UIColor(red: 1, green: 1, blue: 0.7, alpha: 0.8).cgColor)
        g.addPath(ellipse(CGPoint(x: c.x + r * 1.15, y: c.y - r * 0.75), r * 0.14, r * 0.14))
        g.fillPath()
    }

    static func crown2(_ g: CGContext, _ c: CGPoint, _ r: CGFloat) {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: c.x - r * 0.35, y: c.y - r * 0.1))
        p.addLine(to: CGPoint(x: c.x - r * 0.4, y: c.y - r * 0.5))
        p.addLine(to: CGPoint(x: c.x - r * 0.15, y: c.y - r * 0.3))
        p.addLine(to: CGPoint(x: c.x, y: c.y - r * 0.6))
        p.addLine(to: CGPoint(x: c.x + r * 0.15, y: c.y - r * 0.3))
        p.addLine(to: CGPoint(x: c.x + r * 0.4, y: c.y - r * 0.5))
        p.addLine(to: CGPoint(x: c.x + r * 0.35, y: c.y - r * 0.1))
        p.closeSubpath()
        fill(g, p, UIColor(red: 1, green: 0.8, blue: 0.2, alpha: 1), outline: 1, light: 0.6)
    }

    static func cocktailIcon(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        line(g, [CGPoint(x: c.x, y: c.y + r * 0.1), CGPoint(x: c.x, y: c.y + r * 1.0)], ink, r * 0.12)
        fill(g, ellipse(CGPoint(x: c.x, y: c.y + r * 1.05), r * 0.45, r * 0.12), UIColor(white: 0.9, alpha: 1), outline: 1)
        let glass = CGMutablePath()
        glass.move(to: CGPoint(x: c.x - r * 0.85, y: c.y - r * 0.7))
        glass.addLine(to: CGPoint(x: c.x + r * 0.85, y: c.y - r * 0.7))
        glass.addLine(to: CGPoint(x: c.x, y: c.y + r * 0.15))
        glass.closeSubpath()
        fill(g, glass, col, outline: 1.3, light: 0.6)
        ball(g, CGPoint(x: c.x + r * 0.7, y: c.y - r * 0.8), r * 0.3, UIColor(red: 1, green: 0.85, blue: 0.2, alpha: 1), outline: 1)
        line(g, [CGPoint(x: c.x - r * 0.2, y: c.y - r * 0.4), CGPoint(x: c.x - r * 0.6, y: c.y - r * 1.4)], UIColor(red: 0.3, green: 0.8, blue: 0.4, alpha: 1), r * 0.1)
        fill(g, ellipse(CGPoint(x: c.x - r * 0.65, y: c.y - r * 1.4), r * 0.35, r * 0.12), UIColor(red: 1, green: 0.4, blue: 0.6, alpha: 1), outline: 0.8)
    }

    static func lighthouse(_ g: CGContext, _ c: CGPoint, _ r: CGFloat) {
        let tower = CGMutablePath()
        tower.move(to: CGPoint(x: c.x - r * 0.6, y: c.y + r * 1.2))
        tower.addLine(to: CGPoint(x: c.x - r * 0.35, y: c.y - r * 0.6))
        tower.addLine(to: CGPoint(x: c.x + r * 0.35, y: c.y - r * 0.6))
        tower.addLine(to: CGPoint(x: c.x + r * 0.6, y: c.y + r * 1.2))
        tower.closeSubpath()
        fill(g, tower, .white, outline: 1.4)
        g.saveGState()
        g.addPath(tower)
        g.clip()
        g.setFillColor(UIColor(red: 0.9, green: 0.2, blue: 0.2, alpha: 1).cgColor)
        for k in 0..<3 { g.fill(CGRect(x: c.x - r, y: c.y - r * 0.4 + CGFloat(k) * r * 0.6, width: r * 2, height: r * 0.28)) }
        g.restoreGState()
        g.addPath(tower)
        g.setStrokeColor(ink.cgColor)
        g.setLineWidth(1.4)
        g.strokePath()
        fill(g, roundRect(CGRect(x: c.x - r * 0.42, y: c.y - r * 1.05, width: r * 0.84, height: r * 0.5), r * 0.08), UIColor(red: 1, green: 0.95, blue: 0.5, alpha: 1), outline: 1.2, light: 0.7)
        let roof = CGMutablePath()
        roof.move(to: CGPoint(x: c.x - r * 0.5, y: c.y - r * 1.05))
        roof.addLine(to: CGPoint(x: c.x, y: c.y - r * 1.5))
        roof.addLine(to: CGPoint(x: c.x + r * 0.5, y: c.y - r * 1.05))
        roof.closeSubpath()
        fill(g, roof, UIColor(red: 0.85, green: 0.15, blue: 0.15, alpha: 1), outline: 1.2)
        g.setFillColor(UIColor(red: 1, green: 1, blue: 0.7, alpha: 0.35).cgColor)
        let beam = CGMutablePath()
        beam.move(to: CGPoint(x: c.x, y: c.y - r * 0.8))
        beam.addLine(to: CGPoint(x: c.x + r * 1.6, y: c.y - r * 1.3))
        beam.addLine(to: CGPoint(x: c.x + r * 1.6, y: c.y - r * 0.4))
        beam.closeSubpath()
        g.addPath(beam)
        g.fillPath()
    }

    static func tsunami(_ g: CGContext, _ c: CGPoint, _ r: CGFloat, _ col: UIColor) {
        for k in 0..<3 {
            let y = c.y + r * (0.6 - CGFloat(k) * 0.5)
            let p = CGMutablePath()
            p.move(to: CGPoint(x: c.x - r * 1.4, y: y + r * 0.5))
            p.addQuadCurve(to: CGPoint(x: c.x + r * 0.9, y: y - r * 0.5), control: CGPoint(x: c.x - r * 0.4, y: y - r * 0.9))
            p.addQuadCurve(to: CGPoint(x: c.x + r * 0.5, y: y), control: CGPoint(x: c.x + r * 1.3, y: y - r * 0.1))
            p.addLine(to: CGPoint(x: c.x + r * 1.4, y: y + r * 0.5))
            p.closeSubpath()
            fill(g, p, col.mixed(with: .white, CGFloat(k) * 0.2), outline: 1.3)
        }
        for k in 0..<4 {
            ball(g, CGPoint(x: c.x + r * (0.6 + CGFloat(k) * 0.15), y: c.y - r * (0.95 - CGFloat(k) * 0.1)), r * 0.12, .white, outline: 0.6)
        }
    }

    // MARK: - Torri in vista 3/4

    static func lifeguardTower(team: Int, color: UIColor? = nil) -> SKTexture {
        if color == nil || color == teamColors[team], let ext = external("torre_\(team)") { return ext }
        let col = color ?? teamColors[team]
        return make("lgtower-\(team)-\(col.hashValue)", CGSize(width: 64, height: 86), shadowed: true, outlined: true) { g, s in
            let wood = UIColor(red: 0.72, green: 0.52, blue: 0.30, alpha: 1)
            // gambe posteriori
            line(g, [CGPoint(x: 17, y: 50), CGPoint(x: 12, y: 82)], wood.darker(0.6), 4.5)
            line(g, [CGPoint(x: 47, y: 50), CGPoint(x: 52, y: 82)], wood.darker(0.6), 4.5)
            // traverse a X
            line(g, [CGPoint(x: 18, y: 60), CGPoint(x: 46, y: 80)], wood.darker(0.75), 2.5)
            line(g, [CGPoint(x: 46, y: 60), CGPoint(x: 18, y: 80)], wood.darker(0.75), 2.5)
            // scala
            line(g, [CGPoint(x: 28, y: 52), CGPoint(x: 26, y: 84)], wood, 2)
            line(g, [CGPoint(x: 36, y: 52), CGPoint(x: 38, y: 84)], wood, 2)
            for k in 0..<5 { line(g, [CGPoint(x: 27, y: 57 + CGFloat(k) * 6), CGPoint(x: 37, y: 57 + CGFloat(k) * 6)], wood.darker(0.85), 1.6) }
            // gambe anteriori
            for (a, b) in [(CGPoint(x: 15, y: 48), CGPoint(x: 9, y: 84)), (CGPoint(x: 49, y: 48), CGPoint(x: 55, y: 84))] {
                line(g, [a, b], ink, 6.5)
                line(g, [a, b], wood, 4.5)
            }
            // piattaforma
            fill(g, roundRect(CGRect(x: 9, y: 34, width: 46, height: 17), 3), col, outline: 1.6)
            g.setFillColor(UIColor.white.cgColor)
            g.fill(CGRect(x: 10, y: 40, width: 44, height: 4))
            let attrs: [NSAttributedString.Key: Any] = [.font: UIFont(name: "AvenirNext-Heavy", size: 6.5) ?? UIFont.boldSystemFont(ofSize: 6.5),
                                                        .foregroundColor: col.darker(0.6)]
            let sos = NSAttributedString(string: "SOS", attributes: attrs)
            sos.draw(at: CGPoint(x: 32 - sos.size().width / 2, y: 38.5))
            // bagnino di vedetta
            ball(g, CGPoint(x: 32, y: 29), 7, tan, outline: 1.3)
            g.setFillColor(ink.cgColor)
            g.addPath(roundRect(CGRect(x: 26.5, y: 26.5, width: 11, height: 3.2), 1.5))
            g.fillPath()
            // pali e tettoia a strisce
            line(g, [CGPoint(x: 12, y: 36), CGPoint(x: 12, y: 15)], wood.darker(0.8), 2.2)
            line(g, [CGPoint(x: 52, y: 36), CGPoint(x: 52, y: 15)], wood.darker(0.8), 2.2)
            let roof = CGMutablePath()
            roof.move(to: CGPoint(x: 5, y: 18))
            roof.addQuadCurve(to: CGPoint(x: 59, y: 18), control: CGPoint(x: 32, y: -6))
            roof.addQuadCurve(to: CGPoint(x: 5, y: 18), control: CGPoint(x: 32, y: 13))
            g.saveGState()
            g.addPath(roof)
            g.clip()
            for k in 0..<7 {
                (k % 2 == 0 ? col : UIColor.white).setFill()
                g.fill(CGRect(x: 5 + CGFloat(k) * 54 / 7, y: 0, width: 54 / 7 + 0.5, height: 20))
            }
            if let gr = gradient([UIColor(white: 1, alpha: 0.35), UIColor(white: 0, alpha: 0.2)], [0, 1]) {
                g.drawLinearGradient(gr, start: CGPoint(x: 0, y: 2), end: CGPoint(x: 0, y: 18), options: [])
            }
            g.restoreGState()
            g.addPath(roof)
            g.setStrokeColor(ink.cgColor)
            g.setLineWidth(1.5)
            g.strokePath()
        }
    }

    static func beachBar(team: Int, color: UIColor? = nil) -> SKTexture {
        if color == nil || color == teamColors[team], let ext = external("bar_\(team)") { return ext }
        let col = color ?? teamColors[team]
        return make("beachbar-\(team)-\(col.hashValue)", CGSize(width: 86, height: 80), shadowed: true, outlined: true) { g, s in
            let wood = UIColor(red: 0.72, green: 0.52, blue: 0.30, alpha: 1)
            // pali
            for x in [14.0, 72.0] { line(g, [CGPoint(x: CGFloat(x), y: 30), CGPoint(x: CGFloat(x), y: 72)], wood.darker(0.7), 3.5) }
            // retro con bottiglie
            fill(g, CGPath(rect: CGRect(x: 16, y: 32, width: 54, height: 18), transform: nil), wood.darker(0.55), outline: 1.2)
            let bottles = [UIColor(red: 0.2, green: 0.6, blue: 0.3, alpha: 1), UIColor(red: 1, green: 0.5, blue: 0.1, alpha: 1),
                           UIColor(red: 0.3, green: 0.5, blue: 0.9, alpha: 1), UIColor(red: 0.9, green: 0.2, blue: 0.3, alpha: 1),
                           UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 1)]
            for (k, b) in bottles.enumerated() {
                fill(g, roundRect(CGRect(x: 21 + CGFloat(k) * 9.5, y: 37, width: 5, height: 11), 1.5), b, outline: 0.8)
            }
            // bancone
            fill(g, roundRect(CGRect(x: 10, y: 50, width: 66, height: 24), 3), wood, outline: 1.6)
            for k in 0..<3 { line(g, [CGPoint(x: 12, y: 57 + CGFloat(k) * 6), CGPoint(x: 74, y: 57 + CGFloat(k) * 6)], wood.darker(0.8), 1) }
            fill(g, roundRect(CGRect(x: 6, y: 47, width: 74, height: 6), 2), col, outline: 1.3)
            fill(g, roundRect(CGRect(x: 28, y: 55, width: 30, height: 13), 2.5), UIColor(red: 0.98, green: 0.96, blue: 0.9, alpha: 1), outline: 1.1)
            let attrs: [NSAttributedString.Key: Any] = [.font: UIFont(name: "AvenirNext-Heavy", size: 9) ?? UIFont.boldSystemFont(ofSize: 9),
                                                        .foregroundColor: col.darker(0.7)]
            let bar = NSAttributedString(string: "BAR", attributes: attrs)
            bar.draw(at: CGPoint(x: 43 - bar.size().width / 2, y: 55.5))
            // tetto di paglia con frange
            let roof = CGMutablePath()
            roof.move(to: CGPoint(x: 2, y: 34))
            roof.addLine(to: CGPoint(x: 20, y: 6))
            roof.addLine(to: CGPoint(x: 66, y: 6))
            roof.addLine(to: CGPoint(x: 84, y: 34))
            for k in 0..<14 {
                let x = 84 - CGFloat(k + 1) * 82 / 14
                roof.addLine(to: CGPoint(x: x + 82 / 28, y: k % 2 == 0 ? 40 : 37))
                roof.addLine(to: CGPoint(x: x, y: 34))
            }
            roof.closeSubpath()
            fill(g, roof, UIColor(red: 0.90, green: 0.74, blue: 0.40, alpha: 1), outline: 1.6, light: 0.35)
            g.saveGState()
            g.addPath(roof)
            g.clip()
            for k in 0..<18 {
                let x = 4 + CGFloat(k) * 4.6
                line(g, [CGPoint(x: 43 + (x - 43) * 0.55, y: 6), CGPoint(x: x, y: 40)], UIColor(red: 0.68, green: 0.50, blue: 0.24, alpha: 0.7), 0.8)
            }
            g.restoreGState()
            fill(g, roundRect(CGRect(x: 18, y: 2, width: 50, height: 7), 3), col, outline: 1.2)
        }
    }

    static func battleTray() -> SKTexture {
        make("battle-tray", CGSize(width: W, height: arenaBottom)) { g, size in
            let body = CGRect(origin: .zero, size: size)
            let deep = UIColor(red: 0.035, green: 0.12, blue: 0.17, alpha: 1)
            g.setFillColor(deep.cgColor)
            g.fill(body)
            if let gloss = gradient([deep.mixed(with: .white, 0.24), deep, deep.darker(0.7)], [0, 0.30, 1]) {
                g.drawLinearGradient(gloss, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
            }
            for i in 0..<4 {
                let x = 98 + CGFloat(i) * 72
                let well = CGRect(x: x - 35, y: 29, width: 70, height: 89)
                g.addPath(roundRect(well, 10))
                g.setFillColor(UIColor(white: 0, alpha: 0.33).cgColor)
                g.fillPath()
            }
            let brass = UIColor(red: 0.82, green: 0.65, blue: 0.37, alpha: 1)
            for x in [CGFloat(5), W - 5] {
                for y in [CGFloat(6), arenaBottom - 6] { ball(g, CGPoint(x: x, y: y), 2.4, brass, outline: 0.5) }
            }
        }
    }

    static func deckPanel() -> SKTexture {
        return make("deck-panel", CGSize(width: W, height: arenaBottom)) { g, s in
            for k in 0..<6 {
                let y = CGFloat(k) * s.height / 6
                let base = k % 2 == 0 ? UIColor(red: 0.55, green: 0.36, blue: 0.20, alpha: 1) : UIColor(red: 0.50, green: 0.33, blue: 0.18, alpha: 1)
                if let gr = gradient([base.mixed(with: .white, 0.12), base, base.darker(0.8)], [0, 0.5, 1]) {
                    g.saveGState()
                    g.clip(to: CGRect(x: 0, y: y, width: s.width, height: s.height / 6))
                    g.drawLinearGradient(gr, start: CGPoint(x: 0, y: y), end: CGPoint(x: 0, y: y + s.height / 6), options: [])
                    g.restoreGState()
                }
                line(g, [CGPoint(x: 0, y: y), CGPoint(x: s.width, y: y)], UIColor(red: 0.30, green: 0.18, blue: 0.08, alpha: 1), 1.2)
                for n in 0..<3 {
                    let x = CGFloat((k * 97 + n * 131) % Int(s.width))
                    g.setFillColor(UIColor(red: 0.30, green: 0.18, blue: 0.08, alpha: 0.8).cgColor)
                    g.addPath(ellipse(CGPoint(x: x, y: y + s.height / 12), 1.2, 1.2))
                    g.fillPath()
                }
            }
            if let gr = gradient([UIColor(white: 0, alpha: 0.45), UIColor(white: 0, alpha: 0)], [0, 1]) {
                g.drawLinearGradient(gr, start: .zero, end: CGPoint(x: 0, y: 14), options: [])
            }
        }
    }

    // MARK: - Torri

    static func umbrella(team: Int, radius r: CGFloat) -> SKTexture {
        let s = r * 2 + 8
        return make("umb-\(team)-\(Int(r))", CGSize(width: s, height: s)) { g, size in
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let col = teamColors[team]
            let n = 8
            let rim = CGMutablePath()
            for k in 0..<n {
                let a0 = CGFloat(k) / CGFloat(n) * .pi * 2
                let a1 = CGFloat(k + 1) / CGFloat(n) * .pi * 2
                let p = CGMutablePath()
                p.move(to: c)
                p.addLine(to: CGPoint(x: c.x + cos(a0) * r, y: c.y + sin(a0) * r))
                let mid = (a0 + a1) / 2
                p.addQuadCurve(to: CGPoint(x: c.x + cos(a1) * r, y: c.y + sin(a1) * r),
                               control: CGPoint(x: c.x + cos(mid) * r * 0.86, y: c.y + sin(mid) * r * 0.86))
                p.closeSubpath()
                let base = k % 2 == 0 ? col : UIColor(white: 0.98, alpha: 1)
                g.saveGState()
                g.addPath(p)
                g.clip()
                if let gr = gradient([base.mixed(with: .white, 0.35), base, base.darker(0.72)], [0, 0.55, 1]) {
                    g.drawRadialGradient(gr, startCenter: CGPoint(x: c.x - r * 0.25, y: c.y - r * 0.3), startRadius: 0,
                                         endCenter: c, endRadius: r * 1.05, options: [.drawsAfterEndLocation])
                }
                g.restoreGState()
                g.addPath(p)
                g.setStrokeColor(UIColor(white: 0, alpha: 0.18).cgColor)
                g.setLineWidth(0.8)
                g.strokePath()
                if k == 0 { rim.move(to: CGPoint(x: c.x + cos(a0) * r, y: c.y + sin(a0) * r)) }
                rim.addQuadCurve(to: CGPoint(x: c.x + cos(a1) * r, y: c.y + sin(a1) * r),
                                 control: CGPoint(x: c.x + cos(mid) * r * 0.86, y: c.y + sin(mid) * r * 0.86))
            }
            rim.closeSubpath()
            g.addPath(rim)
            g.setStrokeColor(ink.cgColor)
            g.setLineWidth(1.8)
            g.strokePath()
            ball(g, c, r * 0.14, UIColor(red: 0.6, green: 0.4, blue: 0.2, alpha: 1), outline: 1)
        }
    }

    static func kiosk(team: Int) -> SKTexture {
        return make("kiosk-\(team)", CGSize(width: 60, height: 60)) { g, s in
            let col = teamColors[team]
            let roof = CGRect(x: 6, y: 6, width: 48, height: 48)
            fill(g, roundRect(roof, 9), UIColor(red: 0.90, green: 0.74, blue: 0.44, alpha: 1), outline: 0)
            g.saveGState()
            g.addPath(roundRect(roof, 9))
            g.clip()
            for row in 0..<7 {
                let y = roof.minY + CGFloat(row) * 7 + 4
                for k in 0..<8 {
                    let x = roof.minX + CGFloat(k) * 7 + (row % 2 == 0 ? 0 : 3.5)
                    g.move(to: CGPoint(x: x, y: y))
                    g.addQuadCurve(to: CGPoint(x: x + 7, y: y), control: CGPoint(x: x + 3.5, y: y + 5))
                }
            }
            g.setStrokeColor(UIColor(red: 0.66, green: 0.48, blue: 0.24, alpha: 1).cgColor)
            g.setLineWidth(1)
            g.strokePath()
            if let gr = gradient([UIColor(white: 1, alpha: 0.35), UIColor(white: 1, alpha: 0), UIColor(white: 0, alpha: 0.25)], [0, 0.5, 1]) {
                g.drawLinearGradient(gr, start: CGPoint(x: roof.minX, y: roof.minY), end: CGPoint(x: roof.maxX, y: roof.maxY), options: [])
            }
            g.restoreGState()
            g.addPath(roundRect(roof, 9))
            g.setStrokeColor(col.cgColor)
            g.setLineWidth(4)
            g.strokePath()
            g.addPath(roundRect(roof.insetBy(dx: -2, dy: -2), 10))
            g.setStrokeColor(ink.cgColor)
            g.setLineWidth(1.2)
            g.strokePath()
            let sign = CGRect(x: 15, y: 24, width: 30, height: 13)
            fill(g, roundRect(sign, 3), UIColor(red: 0.98, green: 0.96, blue: 0.9, alpha: 1), outline: 1.1)
            let attrs: [NSAttributedString.Key: Any] = [.font: UIFont(name: "AvenirNext-Heavy", size: 9) ?? UIFont.boldSystemFont(ofSize: 9),
                                                        .foregroundColor: col]
            let text = NSAttributedString(string: "BAR", attributes: attrs)
            let ts = text.size()
            text.draw(at: CGPoint(x: sign.midX - ts.width / 2, y: sign.midY - ts.height / 2))
        }
    }

    static func palm() -> SKTexture {
        return make("palm", CGSize(width: 130, height: 200)) { g, s in
            // tronco curvo a segmenti
            var pts: [CGPoint] = []
            for k in 0...9 {
                let t = CGFloat(k) / 9
                pts.append(CGPoint(x: 26 + sin(t * 1.4) * 30, y: s.height - t * 150))
            }
            for k in 0..<9 {
                let a = pts[k], b = pts[k + 1]
                let w: CGFloat = 13 - CGFloat(k) * 0.6
                let seg = CGMutablePath()
                seg.move(to: CGPoint(x: a.x - w / 2, y: a.y))
                seg.addLine(to: CGPoint(x: b.x - w / 2 + 1, y: b.y))
                seg.addLine(to: CGPoint(x: b.x + w / 2 - 1, y: b.y))
                seg.addLine(to: CGPoint(x: a.x + w / 2, y: a.y))
                seg.closeSubpath()
                fill(g, seg, UIColor(red: 0.62, green: 0.44, blue: 0.26, alpha: 1), outline: 1.2, light: 0.3)
            }
            let top = pts[9]
            let leaf = UIColor(red: 0.22, green: 0.68, blue: 0.30, alpha: 1)
            for (k, ang) in [-2.9, -2.3, -1.7, -1.1, -0.5, 0.1].enumerated() {
                let a = CGFloat(ang)
                let len: CGFloat = 62 - CGFloat(k % 2) * 8
                let tip = CGPoint(x: top.x + cos(a) * len, y: top.y + sin(a) * len * 0.55 + 18)
                let ctrl = CGPoint(x: top.x + cos(a) * len * 0.5, y: top.y + sin(a) * len * 0.5 - 14)
                let p = CGMutablePath()
                p.move(to: top)
                p.addQuadCurve(to: tip, control: CGPoint(x: ctrl.x, y: ctrl.y - 10))
                p.addQuadCurve(to: top, control: CGPoint(x: ctrl.x, y: ctrl.y + 10))
                fill(g, p, k % 2 == 0 ? leaf : leaf.darker(0.85), outline: 1.2, light: 0.35)
                line(g, [top, CGPoint(x: (top.x + tip.x) / 2, y: (top.y + tip.y) / 2 - 8), tip], leaf.darker(0.6), 0.8)
            }
            for dx in [-6.0, 4.0, -1.0] {
                ball(g, CGPoint(x: top.x + CGFloat(dx), y: top.y + 6 + CGFloat(abs(dx))), 5, UIColor(red: 0.45, green: 0.30, blue: 0.15, alpha: 1), outline: 1)
            }
        }
    }

    // MARK: - Interfaccia

    static func cardBackground(rarity: Int) -> SKTexture {
        return make("card3-\(rarity)", CGSize(width: 70, height: 88)) { g, s in
            let outer = CGRect(x: 1, y: 1, width: s.width - 2, height: s.height - 2)
            let rc = rarityColors[rarity]
            // cornice metallica (arcobaleno per le leggendarie)
            g.saveGState()
            g.addPath(roundRect(outer, 11))
            g.clip()
            let frameColors: [UIColor] = rarity == 3
                ? [UIColor(red: 1, green: 0.45, blue: 0.45, alpha: 1), UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 1),
                   UIColor(red: 0.45, green: 0.9, blue: 0.5, alpha: 1), UIColor(red: 0.4, green: 0.7, blue: 1, alpha: 1),
                   UIColor(red: 0.8, green: 0.45, blue: 1, alpha: 1)]
                : [rc.mixed(with: .white, 0.55), rc, rc.darker(0.55), rc.mixed(with: .white, 0.25), rc.darker(0.7)]
            if let gr = gradient(frameColors, [0, 0.25, 0.5, 0.75, 1]) {
                g.drawLinearGradient(gr, start: CGPoint(x: 0, y: 0), end: CGPoint(x: s.width, y: s.height), options: [])
            }
            g.restoreGState()
            let inner = outer.insetBy(dx: 4, dy: 4)
            // smusso interno
            g.addPath(roundRect(outer.insetBy(dx: 2, dy: 2), 9.5))
            g.setStrokeColor(UIColor(white: 1, alpha: 0.5).cgColor)
            g.setLineWidth(0.8)
            g.strokePath()
            // sfondo: cielo e spiaggia
            g.saveGState()
            g.addPath(roundRect(inner, 8))
            g.clip()
            if let sky = gradient([UIColor(red: 0.45, green: 0.78, blue: 0.98, alpha: 1), UIColor(red: 0.75, green: 0.92, blue: 1, alpha: 1)], [0, 1]) {
                g.drawLinearGradient(sky, start: CGPoint(x: 0, y: inner.minY), end: CGPoint(x: 0, y: inner.minY + inner.height * 0.55), options: [.drawsAfterEndLocation])
            }
            g.setFillColor(UIColor(red: 0.2, green: 0.65, blue: 0.85, alpha: 1).cgColor)
            g.fill(CGRect(x: inner.minX, y: inner.minY + inner.height * 0.5, width: inner.width, height: inner.height * 0.12))
            if let sand = gradient([UIColor(red: 0.99, green: 0.9, blue: 0.68, alpha: 1), UIColor(red: 0.92, green: 0.77, blue: 0.5, alpha: 1)], [0, 1]) {
                g.drawLinearGradient(sand, start: CGPoint(x: 0, y: inner.minY + inner.height * 0.62), end: CGPoint(x: 0, y: inner.maxY), options: [.drawsBeforeStartLocation])
            }
            g.setFillColor(UIColor.white.withAlphaComponent(0.85).cgColor)
            g.fill(CGRect(x: inner.minX, y: inner.minY + inner.height * 0.61, width: inner.width, height: 1.2))
            // raggi di luce
            g.setFillColor(UIColor(white: 1, alpha: 0.12).cgColor)
            for k in 0..<4 {
                let p = CGMutablePath()
                p.move(to: CGPoint(x: inner.minX, y: inner.minY))
                p.addLine(to: CGPoint(x: inner.minX + CGFloat(k) * 18 + 10, y: inner.maxY))
                p.addLine(to: CGPoint(x: inner.minX + CGFloat(k) * 18 + 18, y: inner.maxY))
                p.closeSubpath()
                g.addPath(p)
            }
            g.fillPath()
            // pavimento d'ombra sotto il personaggio
            g.setFillColor(UIColor(white: 0, alpha: 0.18).cgColor)
            g.addPath(ellipse(CGPoint(x: inner.midX, y: inner.minY + inner.height * 0.7), inner.width * 0.32, 4))
            g.fillPath()
            g.restoreGState()
            // nastro del nome con le punte
            let rb = CGRect(x: 1.5, y: s.height - 22, width: s.width - 3, height: 15)
            let ribbon = CGMutablePath()
            ribbon.move(to: CGPoint(x: rb.minX, y: rb.minY))
            ribbon.addLine(to: CGPoint(x: rb.maxX, y: rb.minY))
            ribbon.addLine(to: CGPoint(x: rb.maxX - 4, y: rb.midY))
            ribbon.addLine(to: CGPoint(x: rb.maxX, y: rb.maxY))
            ribbon.addLine(to: CGPoint(x: rb.minX, y: rb.maxY))
            ribbon.addLine(to: CGPoint(x: rb.minX + 4, y: rb.midY))
            ribbon.closeSubpath()
            fill(g, ribbon, rarity == 3 ? UIColor(red: 0.35, green: 0.2, blue: 0.55, alpha: 1) : rc.darker(0.55), outline: 1.2, light: 0.25)
            g.addPath(roundRect(inner, 8))
            g.setStrokeColor(UIColor(white: 0, alpha: 0.35).cgColor)
            g.setLineWidth(1)
            g.strokePath()
            g.addPath(roundRect(outer, 11))
            g.setStrokeColor(ink.cgColor)
            g.setLineWidth(1.6)
            g.strokePath()
            // gemma della rarità
            let gem = CGMutablePath()
            let gc = CGPoint(x: s.width / 2, y: s.height - 2.5)
            gem.move(to: CGPoint(x: gc.x, y: gc.y - 5))
            gem.addLine(to: CGPoint(x: gc.x + 5, y: gc.y))
            gem.addLine(to: CGPoint(x: gc.x, y: gc.y + 2))
            gem.addLine(to: CGPoint(x: gc.x - 5, y: gc.y))
            gem.closeSubpath()
            fill(g, gem, rarity == 3 ? UIColor(red: 1, green: 0.85, blue: 0.3, alpha: 1) : rc, outline: 1, light: 0.7)
        }
    }

    // MARK: - Texture d'ambiente

    static func waterStrip() -> SKTexture {
        return make("water-strip", CGSize(width: W * 2, height: 28)) { g, s in
            if let gr = gradient([UIColor(red: 0.08, green: 0.50, blue: 0.72, alpha: 1), UIColor(red: 0.25, green: 0.78, blue: 0.90, alpha: 1),
                                  UIColor(red: 0.08, green: 0.50, blue: 0.72, alpha: 1)], [0, 0.5, 1]) {
                g.drawLinearGradient(gr, start: .zero, end: CGPoint(x: 0, y: s.height), options: [])
            }
            // caustiche: linee di luce ondulate (periodiche su W per scorrere senza stacchi)
            for k in 0..<5 {
                let y0 = 4 + CGFloat(k) * 5
                let p = CGMutablePath()
                p.move(to: CGPoint(x: 0, y: y0))
                var x: CGFloat = 0
                let step = W / CGFloat(6 + k)
                while x < s.width {
                    p.addQuadCurve(to: CGPoint(x: x + step, y: y0), control: CGPoint(x: x + step / 2, y: y0 + (k % 2 == 0 ? 3 : -3)))
                    x += step
                }
                g.addPath(p)
                g.setStrokeColor(UIColor(white: 1, alpha: 0.18 + CGFloat(k % 2) * 0.1).cgColor)
                g.setLineWidth(1.1)
                g.strokePath()
            }
        }
    }

    /// Logo "BEACH CLASH" con contorno spesso e sfumatura vera
    static func logo() -> SKTexture {
        return make("logo", CGSize(width: 320, height: 150), shadowed: true) { g, s in
            // sole dietro la scritta
            if let gr = gradient([UIColor(red: 1, green: 0.95, blue: 0.6, alpha: 0.9), UIColor(red: 1, green: 0.8, blue: 0.3, alpha: 0)], [0, 1]) {
                g.drawRadialGradient(gr, startCenter: CGPoint(x: 160, y: 72), startRadius: 0, endCenter: CGPoint(x: 160, y: 72), endRadius: 95, options: [])
            }
            func word(_ text: String, size: CGFloat, centerY: CGFloat, top: UIColor, bottom: UIColor) {
                let font = UIFont(name: "AvenirNext-Heavy", size: size) ?? UIFont.boldSystemFont(ofSize: size)
                let base = NSAttributedString(string: text, attributes: [.font: font])
                let ts = base.size()
                let origin = CGPoint(x: (s.width - ts.width) / 2, y: centerY - ts.height / 2)
                // ombra e contorno
                let stroke = NSAttributedString(string: text, attributes: [.font: font, .strokeColor: ink, .strokeWidth: 22, .foregroundColor: ink])
                stroke.draw(at: CGPoint(x: origin.x, y: origin.y + 4))
                stroke.draw(at: origin)
                // riempimento sfumato a bande
                let bands = 24
                for b in 0..<bands {
                    let t = CGFloat(b) / CGFloat(bands - 1)
                    g.saveGState()
                    g.clip(to: CGRect(x: 0, y: origin.y + ts.height * CGFloat(b) / CGFloat(bands), width: s.width, height: ts.height / CGFloat(bands) + 0.6))
                    let col = top.mixed(with: bottom, t)
                    NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: col]).draw(at: origin)
                    g.restoreGState()
                }
                // riflesso
                g.saveGState()
                g.clip(to: CGRect(x: 0, y: origin.y + ts.height * 0.28, width: s.width, height: ts.height * 0.12))
                NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: UIColor(white: 1, alpha: 0.45)]).draw(at: origin)
                g.restoreGState()
            }
            word("BEACH", size: 50, centerY: 46, top: UIColor(red: 1, green: 0.97, blue: 0.6, alpha: 1), bottom: UIColor(red: 1, green: 0.66, blue: 0.1, alpha: 1))
            word("CLASH", size: 58, centerY: 102, top: UIColor(red: 1, green: 0.62, blue: 0.5, alpha: 1), bottom: UIColor(red: 0.85, green: 0.18, blue: 0.2, alpha: 1))
            // ombrellino sul logo
            let uc = CGPoint(x: 268, y: 30)
            for k in 0..<6 {
                let p = CGMutablePath()
                p.move(to: uc)
                p.addArc(center: uc, radius: 20, startAngle: .pi + CGFloat(k) * .pi / 6, endAngle: .pi + CGFloat(k + 1) * .pi / 6, clockwise: false)
                p.closeSubpath()
                fill(g, p, k % 2 == 0 ? UIColor(red: 0.15, green: 0.65, blue: 0.9, alpha: 1) : .white, outline: 1.2)
            }
            line(g, [uc, CGPoint(x: uc.x - 4, y: uc.y + 26)], ink, 2)
        }
    }

    static func popsicle() -> SKTexture {
        return make("popsicle", CGSize(width: 22, height: 32)) { g, s in
            fill(g, roundRect(CGRect(x: 9, y: 21, width: 4, height: 10), 2), UIColor(red: 0.85, green: 0.68, blue: 0.45, alpha: 1), outline: 1)
            fill(g, roundRect(CGRect(x: 2, y: 1, width: 18, height: 23), 8), UIColor(red: 1, green: 0.32, blue: 0.62, alpha: 1), outline: 1.4, light: 0.55)
            shine(g, CGPoint(x: 7, y: 9), 2.2, 5)
        }
    }

    static func crown(team: Int) -> SKTexture {
        return make("crown-\(team)", CGSize(width: 30, height: 24)) { g, s in
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 3, y: 21))
            p.addLine(to: CGPoint(x: 2, y: 6))
            p.addLine(to: CGPoint(x: 9, y: 12))
            p.addLine(to: CGPoint(x: 15, y: 2))
            p.addLine(to: CGPoint(x: 21, y: 12))
            p.addLine(to: CGPoint(x: 28, y: 6))
            p.addLine(to: CGPoint(x: 27, y: 21))
            p.closeSubpath()
            fill(g, p, team == 0 ? teamColors[0] : teamColors[1], outline: 1.5, light: 0.6)
            ball(g, CGPoint(x: 15, y: 15), 2.5, UIColor(red: 1, green: 0.85, blue: 0.2, alpha: 1), outline: 0.8)
        }
    }

    static func trophy() -> SKTexture {
        return make("trophy", CGSize(width: 26, height: 28)) { g, s in
            let gold = UIColor(red: 1, green: 0.78, blue: 0.15, alpha: 1)
            fill(g, roundRect(CGRect(x: 7, y: 22, width: 12, height: 5), 1.5), gold.darker(0.8), outline: 1)
            fill(g, roundRect(CGRect(x: 11, y: 16, width: 4, height: 7), 1), gold, outline: 1)
            for sx in [-1.0, 1.0] {
                g.addPath(ellipse(CGPoint(x: 13 + CGFloat(sx) * 8, y: 8), 4, 4))
                g.setStrokeColor(ink.cgColor)
                g.setLineWidth(1.6)
                g.strokePath()
            }
            let cup = CGMutablePath()
            cup.move(to: CGPoint(x: 5, y: 2))
            cup.addLine(to: CGPoint(x: 21, y: 2))
            cup.addQuadCurve(to: CGPoint(x: 13, y: 17), control: CGPoint(x: 21, y: 15))
            cup.addQuadCurve(to: CGPoint(x: 5, y: 2), control: CGPoint(x: 5, y: 15))
            fill(g, cup, gold, outline: 1.3, light: 0.6)
        }
    }
}

extension UIColor {
    func mixed(with other: UIColor, _ t: CGFloat) -> UIColor {
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        other.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        return UIColor(red: r1 + (r2 - r1) * t, green: g1 + (g2 - g1) * t, blue: b1 + (b2 - b1) * t, alpha: a1)
    }
}
