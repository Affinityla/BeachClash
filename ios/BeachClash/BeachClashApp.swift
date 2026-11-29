import SwiftUI
import SpriteKit

@main
struct BeachClashApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    @State private var scene: GameScene = {
        let s = GameScene(size: CGSize(width: 360, height: 760))
        s.scaleMode = .aspectFit
        s.backgroundColor = .clear
        return s
    }()

    var body: some View {
        ZStack {
            Color(red: 0.05, green: 0.27, blue: 0.34).ignoresSafeArea()
            SpriteView(scene: scene, options: [.allowsTransparency])
        }
        .statusBarHidden(true)
    }
}
