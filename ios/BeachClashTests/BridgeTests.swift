import XCTest
import SpriteKit
import Metal
import ImageIO
import UniformTypeIdentifiers
@testable import BeachClash

final class BridgeTests: XCTestCase {
    @MainActor func testDamageAndContactShareATickAndReactionsDependOnReceiver() throws {
        let game = GameScene(size: CGSize(width: W, height: H))
        for (i, id) in ["bodybuilder", "granchi", "balena"].enumerated() {
            game.spawn(try XCTUnwrap(Cards.byId(id)), team: i == 0 ? 0 : 1,
                       at: CGPoint(x: 70 + 12 * i, y: 430), deployDelay: 0)
        }
        let attacker = try XCTUnwrap(game.entities.first)
        let crab = try XCTUnwrap(game.entities.first { $0.id == "granchi" })
        let whale = try XCTUnwrap(game.entities.first { $0.id == "balena" })
        let sprite = try XCTUnwrap(Art.sprite(of: attacker.art))
        sprite.removeAction(forKey: "spawn")
        let start = whale.hp
        var hits = 0
        game.attack(attacker, whale) { hits += 1 }
        XCTAssertEqual(whale.hp, start)
        let early = attacker.windup - 0.001
        game.updatePending(dt: early)
        game.cleanup(dt: early)
        XCTAssertEqual(whale.hp, start)
        game.updatePending(dt: 0.0011)
        game.cleanup(dt: 0.0011)
        XCTAssertEqual(hits, 1)
        XCTAssertEqual(whale.hp, start - attacker.dmg)
        XCTAssertTrue(sprite.texture === attacker.sideClip?.strike.last)
        game.applyDamage(crab, 10, source: attacker.id, from: attacker.pos)
        game.applyDamage(whale, 10, source: attacker.id, from: attacker.pos)
        XCTAssertGreaterThan(hypot(crab.recoilVector.x, crab.recoilVector.y),
                             hypot(whale.recoilVector.x, whale.recoilVector.y) * 2)
        game.updatePending(dt: 1)
        XCTAssertEqual(hits, 1)
    }

    @MainActor func testCyclistArcsAndSharkTailFollowsTheTurn() throws {
        for id in ["ciclista", "squalo"] {
            let game = GameScene(size: CGSize(width: W, height: H))
            let card = try XCTUnwrap(Cards.byId(id))
            let start = CGPoint(x: 125, y: 310)
            game.spawn(card, team: 0, at: start, deployDelay: 0)
            let unit = try XCTUnwrap(game.entities.last)
            let sprite = try XCTUnwrap(Art.sprite(of: unit.art))
            sprite.removeAction(forKey: "spawn")
            unit.travelHeading = 0
            unit.travelSpeed = 40
            unit.moving = true
            for _ in 0..<3 {
                game.move(unit, toward: CGPoint(x: start.x, y: start.y + 80), speed: 40, dt: 1 / 60)
                game.updateLidoPose(unit, sprite: sprite, gait: try XCTUnwrap(unit.gait), dt: 1 / 60)
            }
            XCTAssertGreaterThan(unit.pos.x, start.x, id)
            XCTAssertGreaterThan(unit.pos.y, start.y, id)
            XCTAssertEqual(unit.dir, "side", id)
            if id == "squalo" { XCTAssertNotNil(sprite.warpGeometry) }
        }
    }

    @MainActor func testTargetEscapingWindupAvoidsMeleeContact() throws {
        let game = GameScene(size: CGSize(width: W, height: H))
        for team in 0..<2 {
            game.spawn(try XCTUnwrap(Cards.byId("bagnino")), team: team,
                       at: CGPoint(x: 85 + team * 15, y: 400), deployDelay: 0)
        }
        let a = game.entities[0], b = game.entities[1]
        game.attack(a, b)
        b.pos.y += 95
        game.updatePending(dt: a.contactDelay + 0.01)
        XCTAssertEqual(b.hp, b.maxHp)
        XCTAssertTrue(a.firstHit)
    }

    @MainActor func testBridgeMeleeAtBattleScale() throws {
        let surface = SKView(frame: CGRect(x: 0, y: 0, width: W, height: H))
        let renderer = SKRenderer(device: try XCTUnwrap(MTLCreateSystemDefaultDevice()))
        let game = GameScene(size: CGSize(width: W, height: H))
        let trial = BridgeTrial()
        game.bridgeTrial = trial
        renderer.scene = game
        game.didMove(to: surface)
        let initialHP = game.entities.map { $0.hp }.reduce(0, +)
        XCTAssertEqual(game.entities.map { $0.id }, ["bagnino", "granchi", "granchi", "granchi", "bodybuilder"])
        let guardUnit = try XCTUnwrap(game.entities.first)
        let measured = try XCTUnwrap(BattleFigure.all["bagnino"])
        XCTAssertEqual(Art.sprite(of: guardUnit.art)?.size.height, measured.canvas)
        let bytes = NSMutableData()
        let frames = 56
        let gif = try XCTUnwrap(CGImageDestinationCreateWithData(bytes, UTType.gif.identifier as CFString, frames, nil))
        CGImageDestinationSetProperties(gif, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        var damaged = false
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let size = CGSize(width: 360, height: 456)
        let imageRenderer = UIGraphicsImageRenderer(size: size, format: format)
        for tick in 1...(frames * 6) {
            renderer.update(atTime: Double(tick) / 60)
            damaged = damaged || game.entities.contains { $0.hp < $0.maxHp }
            if tick.isMultiple(of: 6) {
                try autoreleasepool {
                    let crop = CGRect(x: 0, y: riverY - 220, width: W, height: size.height)
                    let sceneTexture = try XCTUnwrap(surface.texture(from: game, crop: crop))
                    let frame = imageRenderer.image { _ in
                        UIImage(cgImage: sceneTexture.cgImage()).draw(in: CGRect(origin: .zero, size: size))
                    }
                    CGImageDestinationAddImage(gif, try XCTUnwrap(frame.cgImage),
                        [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 0.1]] as CFDictionary)
                }
                let bars = game.entities.filter { !$0.barBg.isHidden }.map { $0.barBg.frame.offsetBy(dx: $0.node.position.x, dy: $0.node.position.y) }
                for (i, bar) in bars.enumerated() {
                    XCTAssertFalse(bars.dropFirst(i + 1).contains { $0.intersects(bar) })
                }
            }
        }
        XCTAssertTrue(damaged)
        XCTAssertLessThan(game.entities.map { $0.hp }.reduce(0, +), initialHP)
        XCTAssertTrue(CGImageDestinationFinalize(gif))
        let recording = XCTAttachment(data: bytes as Data, uniformTypeIdentifier: UTType.gif.identifier)
        recording.name = "Mischia-sul-ponte.gif"
        recording.lifetime = .keepAlways
        add(recording)
        trial.command(at: CGPoint(x: 266, y: 59), in: game)
        XCTAssertTrue(trial.halfSpeed)
        trial.command(at: CGPoint(x: 90, y: 59), in: game)
        XCTAssertEqual(game.entities.count, 5)
        XCTAssertEqual(game.entities.map { $0.hp }.reduce(0, +), initialHP)
        XCTAssertTrue(game.pendingActions.isEmpty)
    }
}
