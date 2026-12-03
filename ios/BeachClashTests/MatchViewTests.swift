import XCTest
import SpriteKit
import Metal
@testable import BeachClash

final class MatchViewTests: XCTestCase {
    @MainActor func testFullBattlePresentation() throws {
        let surface = SKView(frame: CGRect(x: 0, y: 0, width: W, height: H))
        let renderer = SKRenderer(device: try XCTUnwrap(MTLCreateSystemDefaultDevice()))
        let game = GameScene(size: CGSize(width: W, height: H))
        renderer.scene = game
        game.didMove(to: surface)
        game.countdown = 0
        game.botTimer = 60
        game.hands[0] = ["bagnino", "granchi", "pescatore", "onda"].compactMap { Cards.byId($0) }
        game.queues[0] = ["surfista"].compactMap { Cards.byId($0) }
        game.refreshHand()
        for tick in 1...270 { renderer.update(atTime: Double(tick) / 60) }
        let formation = [("bagnino", 0, 100, 397), ("granchi", 0, 67, 400),
                         ("bodybuilder", 1, 86, 467), ("pescatore", 0, 248, 293), ("surfista", 1, 282, 519)]
        for (id, team, x, y) in formation {
            game.spawn(try XCTUnwrap(Cards.byId(id)), team: team, at: CGPoint(x: x, y: y), deployDelay: 0.1)
        }
        for (i, unit) in game.entities.enumerated() {
            unit.walk = CGFloat(i) * 0.7
            unit.breathPhase = CGFloat(i) * 0.27
        }
        for tick in 271...318 { renderer.update(atTime: Double(tick) / 60) }
        XCTAssertEqual(game.entities.filter { $0.isTower }.count, 6)
        XCTAssertEqual(game.cardSlots.count, 4)
        XCTAssertNotNil(game.timeLabel.text)
        let texture = try XCTUnwrap(surface.texture(from: game, crop: CGRect(x: 0, y: 0, width: W, height: H)))
        let shot = XCTAttachment(image: UIImage(cgImage: texture.cgImage()), quality: .original)
        shot.name = "Campo-intero"
        shot.lifetime = .keepAlways
        add(shot)
    }
}
