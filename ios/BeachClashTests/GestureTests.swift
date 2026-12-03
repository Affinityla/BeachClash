import XCTest
import SpriteKit
import Metal
import ImageIO
import UniformTypeIdentifiers
@testable import BeachClash

final class GestureTests: XCTestCase {
    @MainActor func testAttackPreparationContactAndRecovery() throws {
        for (id, expected) in [("bagnino", AttackGesture.jab), ("bodybuilder", .fist),
                               ("granchi", .claw), ("pescatore", .cast), ("pirata", .swing),
                               ("pallavolista", .toss), ("sub", .aim)] {
            let card = try XCTUnwrap(Cards.byId(id))
            let gesture = AttackGesture(card: card)
            XCTAssertEqual(gesture, expected, id)
            let stroke = gesture.stroke
            let ready = gesture.pose(time: stroke.delay * stroke.gather, contact: stroke.delay, recovery: stroke.settle)
            let hit = gesture.pose(time: stroke.delay, contact: stroke.delay, recovery: stroke.settle)
            let rested = gesture.pose(time: stroke.delay + stroke.settle, contact: stroke.delay, recovery: stroke.settle)
            XCTAssertEqual(ready.load, 1, accuracy: 0.001)
            XCTAssertEqual(hit.clip, 1, accuracy: 0.001)
            XCTAssertEqual(rested.extensionAmount, 0, accuracy: 0.001)
        }
    }

    @MainActor func testApproachAndAttackAtBattleScale() throws {
        let surface = SKView(frame: CGRect(x: 0, y: 0, width: W, height: H))
        let renderer = SKRenderer(device: try XCTUnwrap(MTLCreateSystemDefaultDevice()))
        let game = GameScene(size: CGSize(width: W, height: H))
        renderer.scene = game
        game.addChild(game.stage)
        for node in [game.arena, game.world, game.fx] { game.stage.addChild(node) }
        game.buildArena()
        var fighters: [Entity] = [], targets: [Entity] = []
        for (name, y, targetX) in [("bagnino", 512, 172), ("granchi", 367, 161), ("pescatore", 255, 220)] {
            var card = try XCTUnwrap(Cards.byId(name))
            card.count = 1
            game.spawn(card, team: 0, at: CGPoint(x: 98, y: y), deployDelay: 0)
            fighters.append(try XCTUnwrap(game.entities.last))
            var dummy = try XCTUnwrap(Cards.byId("bodybuilder"))
            dummy.hp = 9000
            game.spawn(dummy, team: 1, at: CGPoint(x: targetX, y: y), deployDelay: 0)
            targets.append(try XCTUnwrap(game.entities.last))
        }
        let bytes = NSMutableData()
        let frames = 72
        let gif = try XCTUnwrap(CGImageDestinationCreateWithData(bytes, UTType.gif.identifier as CFString, frames, nil))
        CGImageDestinationSetProperties(gif, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let size = CGSize(width: 400, height: 666)
        let capture = UIGraphicsImageRenderer(size: size, format: format)
        let crop = CGRect(x: 51, y: 207, width: 224, height: 373)
        let guardSprite = try XCTUnwrap(Art.sprite(of: fighters[0].art))
        XCTAssertNotNil(fighters[0].leftSideClip)
        var verifiedPunch = false
        var sawFishingLine = false
        for tick in 1...(frames * 3) {
            let dt: CGFloat = 1 / 60
            let previousHP = targets[0].hp
            for fighter in fighters { game.updateEntity(fighter, dt: dt) }
            game.updatePending(dt: dt)
            game.updateProjectiles(dt: dt)
            game.cleanup(dt: dt)
            if !verifiedPunch && targets[0].hp < previousHP {
                XCTAssertEqual(fighters[0].dir, "side")
                XCTAssertTrue(guardSprite.texture === fighters[0].sideClip?.strike.last)
                verifiedPunch = true
            }
            renderer.update(atTime: Double(tick) / 60)
            sawFishingLine = sawFishingLine || game.projectiles.contains { $0.fishingLine?.path != nil }
            if tick.isMultiple(of: 3) {
                try autoreleasepool {
                    let texture = try XCTUnwrap(surface.texture(from: game, crop: CGRect(x: 0, y: 0, width: W, height: H)))
                    let full = texture.cgImage()
                    let sx = CGFloat(full.width) / W, sy = CGFloat(full.height) / H
                    let pixelCrop = CGRect(x: crop.minX * sx, y: (H - crop.maxY) * sy,
                                           width: crop.width * sx, height: crop.height * sy)
                    let close = try XCTUnwrap(full.cropping(to: pixelCrop.integral))
                    let frame = capture.image { _ in
                        UIImage(cgImage: close).draw(in: CGRect(origin: .zero, size: size))
                    }
                    CGImageDestinationAddImage(gif, try XCTUnwrap(frame.cgImage),
                        [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 0.05]] as CFDictionary)
                }
            }
        }
        XCTAssertTrue(verifiedPunch)
        XCTAssertTrue(sawFishingLine)
        XCTAssertTrue(targets.allSatisfy { $0.hp < $0.maxHp })
        XCTAssertTrue(CGImageDestinationFinalize(gif))
        let movie = XCTAttachment(data: bytes as Data, uniformTypeIdentifier: UTType.gif.identifier)
        movie.name = "Gesti-in-battaglia.gif"
        movie.lifetime = .keepAlways
        add(movie)
    }
}
