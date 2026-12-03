import XCTest
import SpriteKit
import Metal
import ImageIO
import UniformTypeIdentifiers
@testable import BeachClash

final class RosterMotionTests: XCTestCase {
    @MainActor func testMovementFamiliesTogetherAtArenaScale() throws {
        let size = CGSize(width: 520, height: 600)
        let bounds = CGRect(origin: .zero, size: size)
        let view = SKView(frame: bounds)
        let scene = SKScene(size: size)
        scene.backgroundColor = UIColor(red: 0.97, green: 0.93, blue: 0.84, alpha: 1)
        let renderer = SKRenderer(device: try XCTUnwrap(MTLCreateSystemDefaultDevice()))
        renderer.scene = scene
        let game = GameScene(size: CGSize(width: W, height: H))
        scene.addChild(game.world)
        var units: [Entity] = [], starts: [CGPoint] = []
        let ids = ["pescatore", "bodybuilder", "granchi", "aragosta", "gabbiani", "pellicano",
                   "squalo", "delfino", "surfista", "ciclista"]
        func label(_ name: String, _ point: CGPoint, font: CGFloat) {
            let text = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
            text.text = name
            text.position = point
            text.horizontalAlignmentMode = .left
            text.fontSize = font
            text.fontColor = UIColor(red: 0.12, green: 0.20, blue: 0.21, alpha: 1)
            scene.addChild(text)
        }
        for (i, id) in ids.enumerated() {
            var card = try XCTUnwrap(Cards.byId(id))
            card.count = 1
            let x = CGFloat(i % 2) * 260
            let y = CGFloat(4 - i / 2) * 120
            let start = CGPoint(x: x + 65, y: y + 34)
            game.spawn(card, team: 0, at: start, deployDelay: 0)
            let unit = try XCTUnwrap(game.entities.last)
            let art = try XCTUnwrap(unit.art)
            art.removeAllActions()
            art.alpha = 1
            art.position = .zero
            Art.sprite(of: art)?.removeAction(forKey: "spawn")
            unit.barBg.isHidden = true
            unit.dir = "side"
            unit.facing = 1
            unit.turnBlend = 1
            unit.walk = 0.35 * CGFloat(i)
            unit.breathPhase = CGFloat(i)
            units.append(unit)
            starts.append(start)
            label(card.name, CGPoint(x: x + 20, y: y + 7), font: 16)
        }

        let bytes = NSMutableData()
        let frames = 55
        let gif = try XCTUnwrap(CGImageDestinationCreateWithData(bytes, UTType.gif.identifier as CFString, frames, nil))
        CGImageDestinationSetProperties(gif, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1
        fmt.opaque = true
        let capture = UIGraphicsImageRenderer(size: size, format: fmt)
        for tick in 1...(frames * 3) {
            let dt: CGFloat = 1 / 60
            for (i, unit) in units.enumerated() {
                let sprite = try XCTUnwrap(Art.sprite(of: unit.art))
                let gait = try XCTUnwrap(unit.gait)
                unit.moving = tick <= 88
                if unit.moving {
                    unit.pos.x = starts[i].x + min(70, unit.def?.speed ?? 0) * CGFloat(tick) * dt
                    unit.node.position = unit.pos
                }
                if tick == 89 { game.playAttackAnim(unit, unit, windup: unit.contactDelay) }
                game.updateLidoPose(unit, sprite: sprite, gait: gait, dt: dt)
                if tick == 30 { XCTAssertNotNil(sprite.warpGeometry, unit.id) }
            }
            renderer.update(atTime: Double(tick) / 60)
            if tick.isMultiple(of: 3) {
                try autoreleasepool {
                    let texture = try XCTUnwrap(view.texture(from: scene, crop: bounds))
                    let frame = capture.image { _ in
                        UIImage(cgImage: texture.cgImage()).draw(in: bounds)
                    }
                    CGImageDestinationAddImage(gif, try XCTUnwrap(frame.cgImage),
                        [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 0.05]] as CFDictionary)
                }
            }
        }
        XCTAssertTrue(CGImageDestinationFinalize(gif))
        let film = XCTAttachment(data: bytes as Data, uniformTypeIdentifier: UTType.gif.identifier)
        film.name = "Famiglie-in-movimento.gif"
        film.lifetime = .keepAlways
        add(film)
    }
}
