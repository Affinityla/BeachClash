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
    static var isSyncing: Bool { return syncing }
    private static var lastCheck: Double = 0
    /// Scarica gli aggiornamenti a gruppi (6 alla volta), riprova i file falliti e salva i progressi man mano.
    /// progress(fatti, totale) e done(n) arrivano sul thread principale.
    static func sync(force: Bool = true, progress: ((Int, Int) -> Void)? = nil, done: @escaping (Int) -> Void) {
        let now = Date().timeIntervalSince1970
        guard !syncing, force || now - lastCheck > 60, let url = URL(string: base + "manifest.json") else { return }
        syncing = true
        lastCheck = now
        var req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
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
            let have = versions
            var todo: [(String, Int)] = []
            for f in files {
                guard let n = f["nome"] as? String, n.hasSuffix(".png") || n.hasSuffix(".webp") else { continue }
                let v = f["v"] as? Int ?? 1
                let stem = String(n.split(separator: ".").first ?? "")
                if safe(stem) && (have[n] ?? 0) < v { todo.append((n, v)) }
            }
            if todo.isEmpty {
                DispatchQueue.main.async { version = serverVersion; syncing = false; done(newCards) }
                return
            }
            let total = todo.count
            let lock = NSLock()
            var queue = todo
            var finished = 0, updated = 0
            var got: [String: Int] = [:]
            let cfg = URLSessionConfiguration.default
            cfg.httpMaximumConnectionsPerHost = 6
            cfg.timeoutIntervalForRequest = 30
            cfg.requestCachePolicy = .reloadIgnoringLocalCacheData
            let session = URLSession(configuration: cfg)
            let group = DispatchGroup()
            func save() {
                var all = versions
                for (k, v) in got { all[k] = v }
                versions = all
            }
            func worker() {
                lock.lock()
                guard !queue.isEmpty else { lock.unlock(); group.leave(); return }
                let (name, v) = queue.removeFirst()
                lock.unlock()
                fetch(name, v, tries: 3)
            }
            func fetch(_ name: String, _ v: Int, tries: Int) {
                guard let fu = URL(string: base + name) else { step(nil, v); return }
                session.dataTask(with: fu) { d, r, _ in
                    if let d = d, (r as? HTTPURLResponse)?.statusCode == 200, UIImage(data: d) != nil,
                       (try? d.write(to: dir.appendingPathComponent(name), options: .atomic)) != nil {
                        if name.hasSuffix(".webp") {
                            try? FileManager.default.removeItem(at: dir.appendingPathComponent(String(name.dropLast(5)) + ".png"))
                        }
                        step(name, v)
                    } else if tries > 1 {
                        DispatchQueue.global().asyncAfter(deadline: .now() + 1) { fetch(name, v, tries: tries - 1) }
                    } else {
                        step(nil, v)   // riproverà al prossimo controllo
                    }
                }.resume()
            }
            func step(_ name: String?, _ v: Int) {
                lock.lock()
                finished += 1
                if let n = name { got[n] = v; updated += 1 }
                let f = finished
                if f % 60 == 0 { save() }
                lock.unlock()
                if f % 20 == 0 || f == total { DispatchQueue.main.async { progress?(f, total) } }
                worker()
            }
            for _ in 0..<6 { group.enter(); worker() }
            group.notify(queue: .main) {
                lock.lock(); save(); lock.unlock()
                if updated == total { version = serverVersion }
                let f = DateFormatter()
                f.dateFormat = "dd/MM HH:mm"
                lastSync = f.string(from: Date())
                if updated > 0 { Sprites.clearExternal() }
                syncing = false
                session.finishTasksAndInvalidate()
                done(updated + newCards)
            }
        }.resume()
    }
}
