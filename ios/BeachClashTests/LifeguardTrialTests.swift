import XCTest
import SpriteKit
import Metal
import ImageIO
import UniformTypeIdentifiers
@testable import BeachClash

final class LifeguardTrialTests: XCTestCase {
    @MainActor func testSingleLifeguardWalkTurnStrikeAndReset() throws {
        let home = MenuScene(size: CGSize(width: W, height: H))
        home.addChild(home.content)
        home.buildBattle()
        XCTAssertNotNil(home.content.childNode(withName: "btnTrial"))

        let window = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }.first { $0.isKeyWindow })
        let surface = SKView(frame: window.bounds)
        window.addSubview(surface)
        defer { surface.removeFromSuperview() }
        let renderer = SKRenderer(device: try XCTUnwrap(MTLCreateSystemDefaultDevice()))
        let game = GameScene(size: CGSize(width: W, height: H))
        let trial = LifeguardTrial()
        game.scaleMode = .aspectFit
        game.lifeguardTrial = trial
        renderer.scene = game
        game.didMove(to: surface)
        let fighter = try XCTUnwrap(trial.fighter)
        let target = try XCTUnwrap(trial.target)
        let body = try XCTUnwrap(Art.sprite(of: fighter.art))
        XCTAssertEqual(game.entities.count, 2)
        XCTAssertEqual(fighter.id, "bagnino")
        let anchor = target.pos
        var views = Set<String>()
        var poses = Set<ObjectIdentifier>()
        var images: [CGImage] = []
        var tick = 0
        // Il clock del renderer avanza di un fotogramma anche se la lettura GPU è lenta.
        func advance(until done: () -> Bool) {
            let limit = tick + 60 * 8
            while !done() && tick < limit {
                tick += 1
                renderer.update(atTime: Double(tick) / 60)
                views.insert(fighter.dir)
                if let texture = body.texture { poses.insert(ObjectIdentifier(texture)) }
                if tick.isMultiple(of: 5) && images.count < 120,
                   let texture = surface.texture(from: game, crop: CGRect(x: 0, y: 0, width: W, height: H)) {
                    let format = UIGraphicsImageRendererFormat()
                    format.scale = 1
                    format.opaque = true
                    let size = CGSize(width: 270, height: 570)
                    let sample = UIGraphicsImageRenderer(size: size, format: format).image { _ in
                        UIImage(cgImage: texture.cgImage()).draw(in: CGRect(origin: .zero, size: size))
                    }
                    if let image = sample.cgImage { images.append(image) }
                }
            }
        }
        let stops = [CGPoint(x: 171, y: 355), CGPoint(x: 171, y: 411), CGPoint(x: 171, y: 369)]
        for stop in stops {
            trial.command(at: stop, in: game)
            advance { dist(fighter.pos, stop) < 0.8 && !fighter.moving }
            XCTAssertLessThan(dist(fighter.pos, stop), 0.8)
        }
        XCTAssertEqual(views, Set(["front", "back", "side"]))
        XCTAssertGreaterThan(poses.count, 10)
        trial.command(at: CGPoint(x: anchor.x, y: anchor.y + 32), in: game)
        advance { trial.hits == 1 && fighter.strikeTime < 0 }
        XCTAssertEqual(trial.hits, 1)
        XCTAssertEqual(target.pos, anchor)
        let stopped = fighter.pos
        let waitUntil = tick + 27
        advance { tick >= waitUntil }
        XCTAssertEqual(fighter.pos, stopped)
        XCTAssertEqual(trial.hits, 1)
        XCTAssertGreaterThan(images.count, 8)
        let bytes = NSMutableData()
        let gif = try XCTUnwrap(CGImageDestinationCreateWithData(bytes, UTType.gif.identifier as CFString, images.count, nil))
        CGImageDestinationSetProperties(gif, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        for image in images {
            CGImageDestinationAddImage(gif, image, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 5.0 / 60.0]] as CFDictionary)
        }
        XCTAssertTrue(CGImageDestinationFinalize(gif))
        let clip = XCTAttachment(data: bytes as Data, uniformTypeIdentifier: UTType.gif.identifier)
        clip.name = "Prova-Bagnino.gif"
        clip.lifetime = .keepAlways
        add(clip)
        trial.command(at: CGPoint(x: 196, y: 52), in: game)
        XCTAssertTrue(trial.halfSpeed)
        trial.command(at: CGPoint(x: 70, y: 52), in: game)
        XCTAssertEqual(trial.hits, 0)
        XCTAssertEqual(game.entities.count, 2)
        XCTAssertEqual(trial.fighter?.pos, CGPoint(x: 96, y: 355))
    }
}
