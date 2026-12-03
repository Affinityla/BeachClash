import XCTest
import SpriteKit
@testable import BeachClash

final class PresentationTests: XCTestCase {
    @MainActor func testEveryBundledPortraitHasAnimationInTheSameViews() throws {
        let bundle = Bundle(for: GameScene.self)
        let names = try XCTUnwrap(bundle.urls(forResourcesWithExtension: "webp", subdirectory: nil))
            .map { $0.deletingPathExtension().lastPathComponent }
        let portraits = names.filter { $0.hasPrefix("lido_") && !$0.hasPrefix("lido_back_") }
        XCTAssertEqual(portraits.count, 85)
        XCTAssertEqual(names.filter { $0.hasPrefix("motion_back_") }.count, 71)
        XCTAssertEqual(names.filter { $0.hasPrefix("motion_side_") }.count, 71)
        for card in Cards.builtin where !card.isSpell && !card.isBuilding {
            XCTAssertTrue(names.contains("motion_front_" + card.id), card.id)
            XCTAssertTrue(names.contains("motion_back_" + card.id), card.id)
        }
        for portrait in portraits {
            let id = String(portrait.dropFirst(5))
            let clip = try XCTUnwrap(LidoClip.load(id), id)
            XCTAssertEqual(clip.walk.count, 32)
            XCTAssertEqual(clip.strike.count, 16)
            XCTAssertEqual(clip.recovery.count, 7)
            XCTAssertNotNil(BattleFigure.all[id], id)
            if names.contains("lido_back_" + id) {
                XCTAssertNotNil(LidoClip.load(id, back: true), id)
                XCTAssertEqual(LidoClip.load(id, view: "side")?.walk.count, 32, id)
            }
        }
    }

    @MainActor func testRosterUsesMeasuredArtWithoutChangingGameplayRadius() throws {
        XCTAssertEqual(BattleFigure.all.count, 85)
        XCTAssertEqual(BattleFigure.all["bagnino"]?.measure, 55)
        let base = try XCTUnwrap(Cards.byId("bagnino"))
        for (id, figure) in BattleFigure.all {
            try autoreleasepool {
                var card = Cards.byId(id) ?? base
                card.id = id
                let game = GameScene(size: CGSize(width: W, height: H))
                game.spawn(card, team: 0, at: CGPoint(x: 70, y: 310))
                let unit = try XCTUnwrap(game.entities.last, id)
                let sprite = try XCTUnwrap(Art.sprite(of: unit.art), id)
                XCTAssertEqual(sprite.size.height, figure.canvas, accuracy: 0.1, id)
                XCTAssertEqual(sprite.anchorPoint.y, 0.1, accuracy: 0.001, id)
                XCTAssertEqual(unit.radius, card.radius, id)
                XCTAssertEqual(unit.range, card.range, id)
                XCTAssertGreaterThan(unit.barBg.position.y, unit.figureHeight - unit.radius, id)
                if unit.sideClip != nil {
                    let gait = try XCTUnwrap(unit.gait)
                    sprite.removeAction(forKey: "spawn")
                    unit.dir = "side"
                    unit.facing = 1
                    unit.moving = true
                    unit.pos.x += 3
                    game.updateLidoPose(unit, sprite: sprite, gait: gait, dt: 0.1)
                    if id == "bagnino" { XCTAssertNil(sprite.warpGeometry, id) }
                    else { XCTAssertNotNil(sprite.warpGeometry, id) }
                    game.playAttackAnim(unit, unit, windup: unit.contactDelay)
                    game.updateLidoPose(unit, sprite: sprite, gait: gait, dt: unit.contactDelay)
                    XCTAssertTrue(sprite.texture === unit.sideClip?.strike.last, id)
                }
            }
        }
    }

    @MainActor func testBattleSelectsWalkDirectionAndImpactPoses() throws {
        let scene = GameScene(size: CGSize(width: W, height: H))
        for id in ["bagnino", "granchi", "gabbiani", "delfino", "surfista", "dj"] {
            let card = try XCTUnwrap(Cards.byId(id))
            scene.spawn(card, team: 0, at: CGPoint(x: 80, y: 310))
            let unit = try XCTUnwrap(scene.entities.last)
            let sprite = try XCTUnwrap(Art.sprite(of: unit.art))
            let gait = try XCTUnwrap(unit.gait)
            sprite.removeAction(forKey: "spawn")
            let clip = try XCTUnwrap(unit.backClip ?? unit.frontClip)
            var seen = Set<ObjectIdentifier>()
            for _ in 0..<90 {
                unit.moving = !unit.isStructure
                if unit.moving { unit.pos.y += 0.75 }
                scene.updateLidoPose(unit, sprite: sprite, gait: gait, dt: 1 / 60)
                let texture = try XCTUnwrap(sprite.texture)
                XCTAssertTrue(clip.walk.contains { $0 === texture }, id)
                seen.insert(ObjectIdentifier(texture))
            }
            XCTAssertGreaterThan(seen.count, 3, id)
            unit.dir = "front"
            scene.playAttackAnim(unit, unit, windup: 0.1)
            scene.updateLidoPose(unit, sprite: sprite, gait: gait, dt: 0.1)
            XCTAssertTrue(sprite.texture === unit.frontClip?.strike.last, id)
        }
    }

    @MainActor func testTroopsAdvanceInRenderedMatch() throws {
        let window = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }.first { $0.isKeyWindow })
        let surface = SKView(frame: window.bounds)
        window.addSubview(surface)
        defer { surface.presentScene(nil); surface.removeFromSuperview() }
        let game = GameScene(size: CGSize(width: W, height: H))
        game.scaleMode = .aspectFit
        surface.presentScene(game)
        game.countdown = 0
        game.botTimer = 60
        let card = try XCTUnwrap(Cards.byId("bagnino"))
        game.spawn(card, team: 0, at: CGPoint(x: 80, y: 330), deployDelay: 0.1)
        let walker = try XCTUnwrap(game.entities.last)
        let initialPosition = walker.pos
        for (id, x, y, team) in [("nonna", 280, 330, 0), ("gabbiani", 100, 515, 1),
                                  ("granchi", 255, 510, 1), ("surfista", 210, 360, 0)] {
            game.spawn(try XCTUnwrap(Cards.byId(id)), team: team, at: CGPoint(x: CGFloat(x), y: CGFloat(y)))
        }
        let sprite = try XCTUnwrap(Art.sprite(of: walker.art))
        var seen = Set<ObjectIdentifier>()
        let deadline = Date().addingTimeInterval(12)
        while Date() < deadline {
            RunLoop.main.run(until: Date().addingTimeInterval(0.06))
            if let texture = sprite.texture { seen.insert(ObjectIdentifier(texture)) }
            if seen.count >= 5 && dist(walker.pos, initialPosition) > 15 { break }
        }
        XCTAssertGreaterThan(dist(walker.pos, initialPosition), 15)
        XCTAssertGreaterThanOrEqual(seen.count, 5)
    }

    @MainActor func testHomeRetainsBattleDeckChestsAndActivities() throws {
        let menu = MenuScene(size: CGSize(width: W, height: H))
        menu.addChild(menu.content)
        menu.buildBattle()
        for route in ["btnBattle", "btnBridgeTrial", "btnModeToggle", "btnRoad", "btnAehtra", "navDeck", "btnActivities", "btnChest0"] {
            XCTAssertNotNil(menu.content.childNode(withName: route), route)
        }
        menu.showHomeActivities()
        for action in ["btnLidi", "btnNemesi", "btnGiallo", "btnAlbum", "btnMeteo", "btnMercante", "btnBet"] {
            XCTAssertNotNil(menu.infoOverlay?.childNode(withName: "homeRoute-" + action), action)
        }
    }
}
