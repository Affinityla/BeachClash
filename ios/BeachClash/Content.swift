import UIKit

/// Contenuti aggiornabili dal server AFFINITY senza reinstallare l'app:
/// all'avvio scarica l'indice, poi solo le immagini nuove o cambiate, e le usa al posto di quelle incluse nell'app.
enum Content {
    static let base = "https://affinity.sascau1607.workers.dev/contenuti/beachclash/"
    static var version: Int {
        get { return UserDefaults.standard.integer(forKey: "content_version") }
        set { UserDefaults.standard.set(newValue, forKey: "content_version") }
    }
    static var lastSync: String {
        get { return UserDefaults.standard.string(forKey: "content_last_sync") ?? "mai" }
        set { UserDefaults.standard.set(newValue, forKey: "content_last_sync") }
    }
    private static var versions: [String: Int] {
        get { return UserDefaults.standard.dictionary(forKey: "content_versions") as? [String: Int] ?? [:] }
        set { UserDefaults.standard.set(newValue, forKey: "content_versions") }
    }
    static var dir: URL {
        let d = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("BeachClashContent", isDirectory: true)
        if !FileManager.default.fileExists(atPath: d.path) {
            try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        }
        return d
    }
    private static func safe(_ name: String) -> Bool {
        return !name.isEmpty && name.count < 80 && name.allSatisfy { $0.isLowercase || $0.isNumber || $0 == "_" }
    }
    /// Immagine scaricata (se esiste) per un nome come "unit_bagnino_front0"
    static func image(_ name: String) -> UIImage? {
        guard safe(name) else { return nil }
        // prima il WebP (6 volte più leggero), poi il PNG dei vecchi aggiornamenti
        for ext in ["webp", "png"] {
            let p = dir.appendingPathComponent(name + "." + ext).path
            if FileManager.default.fileExists(atPath: p), let img = UIImage(contentsOfFile: p) { return img }
        }
        return nil
    }

    private static var syncing = false
    /// Scarica gli aggiornamenti. done(n) viene chiamato sul thread principale con il numero di file aggiornati
    static func sync(done: @escaping (Int) -> Void) {
        guard !syncing, let url = URL(string: base + "manifest.json") else { return }
        syncing = true
        var req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 8)
        req.httpMethod = "GET"
        URLSession.shared.dataTask(with: req) { data, resp, _ in
            guard let data = data, (resp as? HTTPURLResponse)?.statusCode == 200,
                  let js = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let files = js["file"] as? [[String: Any]] else {
                DispatchQueue.main.async { syncing = false; done(0) }
                return
            }
            let serverVersion = js["versione"] as? Int ?? 0
            var newCards = 0
            if let carte = js["carte"] as? [[String: Any]] {
                let before = Set(Cards.all.map { $0.id })
                let parsed = RemoteCards.parse(carte)
                newCards = parsed.filter { !before.contains($0.id) }.count
                DispatchQueue.main.async { RemoteCards.save(carte) }
            }
            var have = versions
            var todo: [(String, Int)] = []
            for f in files {
                guard let n = f["nome"] as? String, n.hasSuffix(".png") || n.hasSuffix(".webp") else { continue }
                let ext = n.hasSuffix(".webp") ? "webp" : "png"
                let name = String(n.dropLast(ext.count + 1)) + "." + ext
                let v = f["v"] as? Int ?? 1
                let stem = String(name.split(separator: ".").first ?? "")
                if safe(stem) && (have[name] ?? 0) < v { todo.append((name, v)) }
            }
            let group = DispatchGroup()
            let lock = NSLock()
            var updated = 0
            for (name, v) in todo {
                guard let fu = URL(string: base + name) else { continue }
                group.enter()
                URLSession.shared.dataTask(with: URLRequest(url: fu, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)) { d, r, _ in
                    defer { group.leave() }
                    guard let d = d, (r as? HTTPURLResponse)?.statusCode == 200, UIImage(data: d) != nil else { return }
                    let dest = dir.appendingPathComponent(name)
                    if (try? d.write(to: dest, options: .atomic)) != nil {
                        // il WebP sostituisce il vecchio PNG: libera spazio
                        if name.hasSuffix(".webp") {
                            let old = dir.appendingPathComponent(String(name.dropLast(5)) + ".png")
                            try? FileManager.default.removeItem(at: old)
                        }
                        lock.lock(); have[name] = v; updated += 1; lock.unlock()
                    }
                }.resume()
            }
            group.notify(queue: .main) {
                versions = have
                version = serverVersion
                let f = DateFormatter()
                f.dateFormat = "dd/MM HH:mm"
                lastSync = f.string(from: Date())
                if updated > 0 { Sprites.clearExternal() }
                syncing = false
                done(updated + newCards)
            }
        }.resume()
    }
}
