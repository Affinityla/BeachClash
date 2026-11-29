import SpriteKit
import AVFoundation

/// Effetti sonori brevi (file .wav inclusi nell'app). Rispetta il tasto silenzioso dell'iPhone.
enum Sfx {
    static var on: Bool {
        get { return UserDefaults.standard.object(forKey: "sfx_on") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "sfx_on") }
    }
    private static var actions: [String: SKAction] = [:]
    private static var last: [String: TimeInterval] = [:]
    private static var configured = false

    static func play(_ name: String, on node: SKNode?, minGap: TimeInterval = 0.05) {
        guard on, let node = node else { return }
        if !configured {
            configured = true
            try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        }
        let now = Date().timeIntervalSince1970
        if let l = last[name], now - l < minGap { return }
        last[name] = now
        let a: SKAction
        if let c = actions[name] { a = c } else {
            guard Bundle.main.url(forResource: name, withExtension: "wav") != nil else { return }
            a = SKAction.playSoundFileNamed(name + ".wav", waitForCompletion: false)
            actions[name] = a
        }
        node.run(a)
    }
}
