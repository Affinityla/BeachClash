import Foundation
import UIKit

/// Collegamento con Aehtra (il modello di Andrei su RunPod) tramite il server Cloudflare di AFFINITY.
/// Se Aehtra è spenta il gioco continua con l'IA locale: nessuna funzione dipende da lei.
enum Aehtra {
    static let base = "https://affinity.sascau1607.workers.dev"
    static var online = false
    static var lastCheck: Date?
    static let statusChanged = Notification.Name("AehtraStatusChanged")

    private static var session: URLSession = {
        let c = URLSessionConfiguration.default
        c.timeoutIntervalForRequest = 50
        c.waitsForConnectivity = false
        return URLSession(configuration: c)
    }()

    /// Controlla se Aehtra è accesa (al massimo una volta ogni 60 secondi)
    static func refresh(force: Bool = false, done: ((Bool) -> Void)? = nil) {
        if !force, let t = lastCheck, Date().timeIntervalSince(t) < 60 {
            done?(online)
            return
        }
        lastCheck = Date()
        guard let url = URL(string: base + "/api/bc/stato") else { return }
        var req = URLRequest(url: url)
        req.timeoutInterval = 10
        session.dataTask(with: req) { data, _, _ in
            var on = false
            if let d = data, let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any] {
                on = (j["aehtra"] as? Bool) ?? false
            }
            DispatchQueue.main.async {
                let changed = on != online
                online = on
                if changed { NotificationCenter.default.post(name: statusChanged, object: nil) }
                done?(on)
            }
        }.resume()
    }

    /// Chiede ad Aehtra di svolgere un compito (coach, mazzo, bilancia, missioni). Risponde con il JSON prodotto.
    static func ask(_ compito: String, dati: [String: Any], done: @escaping ([String: Any]?) -> Void) {
        guard online, let url = URL(string: base + "/api/bc/aehtra"),
              let body = try? JSONSerialization.data(withJSONObject: ["compito": compito, "dati": dati]) else {
            done(nil)
            return
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "content-type")
        req.httpBody = body
        req.timeoutInterval = 50
        session.dataTask(with: req) { data, resp, _ in
            var out: [String: Any]?
            if let d = data, let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any] {
                if j["offline"] as? Bool == true {
                    DispatchQueue.main.async { online = false }
                } else {
                    out = j["json"] as? [String: Any]
                }
            }
            DispatchQueue.main.async { done(out) }
        }.resume()
    }

    /// Manda il riassunto della partita all'archivio: Aehtra lo usa per imparare dal gioco
    static func archive(_ summary: [String: Any]) {
        guard let url = URL(string: base + "/api/bc/partita"),
              let body = try? JSONSerialization.data(withJSONObject: summary) else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "content-type")
        req.httpBody = body
        session.dataTask(with: req).resume()
    }

    static func cardList() -> [[String: Any]] {
        return Cards.all.map { ["id": $0.id, "nome": $0.name, "costo": $0.cost, "descrizione": $0.desc] }
    }

    // MARK: - Bilanciamento suggerito da Aehtra

    static func proposeBalance(done: @escaping ([String]) -> Void) {
        let st = Balance.stats
        var rows: [[String: Any]] = []
        for (id, v) in st where v.count >= 5 && v[0] >= 4 {
            guard let c = Cards.byId(id) else { continue }
            let spent = max(1, v[4] * Double(c.cost))
            rows.append(["id": id, "nome": c.name, "costo": c.cost, "partite": Int(v[0]),
                         "vittorie_percento": Int(v[1] / max(1, v[0]) * 100),
                         "danni_fatti_per_ghiacciolo": Int(v[2] / spent),
                         "danni_assorbiti_per_ghiacciolo": Int(v[3] / spent),
                         "vita_attuale_percento": Int(round(Double(Balance.hpMult(id)) * 100)),
                         "danni_attuali_percento": Int(round(Double(Balance.dmgMult(id)) * 100)),
                         "descrizione": c.desc])
        }
        guard rows.count >= 3 else { done([]); return }
        ask("bilancia", dati: ["statistiche": rows,
                               "regole": "Per ogni carta puoi proporre 'cambio' tra -6 e +6 (percento) e 'parte': 'vita', 'danni' o 'entrambi'. Massimo 3 carte. Tocca solo carte con dati chiari."]) { j in
            guard let mods = j?["modifiche"] as? [[String: Any]] else { done([]); return }
            var hm = Balance.hpMults, dm = Balance.dmgMults
            var notes: [String] = []
            for m in mods.prefix(3) {
                guard let id = m["id"] as? String, let c = Cards.byId(id) else { continue }
                let change = max(-6, min(6, (m["cambio"] as? NSNumber)?.doubleValue ?? 0))
                if change == 0 { continue }
                let part = (m["parte"] as? String ?? "entrambi").lowercased()
                let k = 1 + change / 100
                func clamp(_ x: Double) -> Double { return min(Double(Balance.maxMult), max(Double(Balance.minMult), x)) }
                if part.hasPrefix("vit") || part.hasPrefix("entr") { hm[id] = clamp((hm[id] ?? 1) * k) }
                if part.hasPrefix("dan") || part.hasPrefix("entr") { dm[id] = clamp((dm[id] ?? 1) * k) }
                let what = part.hasPrefix("vit") ? "vita" : (part.hasPrefix("dan") ? "danni" : "vita e danni")
                let why = (m["motivo"] as? String).map { String($0.prefix(90)) } ?? ""
                notes.append("Aehtra · \(c.name) \(change > 0 ? "+" : "")\(Int(change))% \(what): \(why)")
            }
            Balance.hpMults = hm
            Balance.dmgMults = dm
            if !notes.isEmpty { Balance.log = Balance.log + notes }
            done(notes)
        }
    }

    // MARK: - Missioni scritte da Aehtra

    static func proposeMissions(done: @escaping (Bool) -> Void) {
        let use = Missions.cardUse
        let dati: [String: Any] = ["mazzo": Profile.deck, "uso_carte": use, "vittorie": Profile.wins, "sconfitte": Profile.losses,
                                   "ultimi_risultati": Missions.recentResults.map { $0 ? "V" : "S" }.joined()]
        ask("missioni", dati: dati) { j in
            guard let list = j?["missioni"] as? [[String: Any]] else { done(false); return }
            var out: [Mission] = []
            for (k, m) in list.prefix(3).enumerated() {
                let kind = (m["tipo"] as? String) ?? ""
                guard ["win", "towers", "deploy", "spells", "card"].contains(kind) else { continue }
                var card = (m["carta"] as? String) ?? ""
                if kind == "card" && Cards.byId(card) == nil { card = Profile.deck.first ?? "granchi" }
                let target = max(1, min(30, (m["obiettivo"] as? Int) ?? 3))
                let reward = max(50, min(120, (m["premio"] as? Int) ?? 80))
                let text = String(((m["testo"] as? String) ?? "Missione di Aehtra").prefix(60))
                out.append(Mission(id: "aehtra\(k)", text: "✦ " + text, kind: kind, card: card, target: target, progress: 0, reward: reward, claimed: false))
            }
            guard out.count >= 2 else { done(false); return }
            // tiene le missioni già completate e aggiunge quelle di Aehtra
            let kept = Missions.current.filter { $0.claimed || $0.done }
            Missions.current = Array((kept + out).prefix(4))
            UserDefaults.standard.set(Missions.todayKey(), forKey: "aehtra_missions_day")
            done(true)
        }
    }

    static var missionsAskedToday: Bool {
        return UserDefaults.standard.string(forKey: "aehtra_missions_day") == Missions.todayKey()
    }
}
