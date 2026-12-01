import XCTest
import Foundation
@testable import Swiftfall

/// Offline tests that decode real Scryfall responses saved in Fixtures/.
final class DecodingTests: XCTestCase {

    private func fixture<T: Decodable>(_ name: String, as type: T.Type = T.self) throws -> T {
        let url = try XCTUnwrap(Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Fixtures"))
        return try Swiftfall.makeDecoder().decode(T.self, from: Data(contentsOf: url))
    }

    func testNormalCard() throws {
        let card: Swiftfall.Card = try fixture("normal_card")
        XCTAssertEqual(card.name, "Sol Ring")
        XCTAssertNotNil(card.oracleId)
        XCTAssertFalse(card.finishes.isEmpty)
        XCTAssertFalse(card.games.isEmpty)
        XCTAssertNotNil(card.imageUris?.normal)
        XCTAssertNotNil(card.imageUris?.artCrop)
        XCTAssertEqual(card.imageUris?["art_crop"], card.imageUris?.artCrop)
        XCTAssertNotNil(card.relatedUris?.edhrec)
        XCTAssertNotNil(card.legalities["commander"])
        XCTAssertNotNil(card.prices)
    }

    func testTransformCard() throws {
        let card: Swiftfall.Card = try fixture("transform_card")
        XCTAssertEqual(card.layout, "transform")
        let faces = try XCTUnwrap(card.cardFaces)
        XCTAssertEqual(faces.count, 2)
        XCTAssertNotNil(faces[0].imageUris?.normal)
        XCTAssertNil(card.imageUris)
        XCTAssertTrue(card.description.contains(faces[1].name ?? "?"))
    }

    func testReversibleCardHasNoTopLevelOracleId() throws {
        let card: Swiftfall.Card = try fixture("reversible_card")
        XCTAssertEqual(card.layout, "reversible_card")
        XCTAssertNil(card.oracleId)
        XCTAssertNil(card.cmc)
        XCTAssertNil(card.typeLine)
        let faces = try XCTUnwrap(card.cardFaces)
        XCTAssertNotNil(faces[0].oracleId)
        XCTAssertNotNil(faces[0].cmc)
        XCTAssertNotNil(faces[0].layout)
    }

    func testErrorWithoutTypeButWithWarnings() throws {
        let error: Swiftfall.ScryfallError = try fixture("error")
        XCTAssertEqual(error.status, 400)
        XCTAssertNil(error.type)
        XCTAssertEqual(error.warnings?.count, 2)
    }

    func testSet() throws {
        let set: Swiftfall.ScryfallSet = try fixture("set")
        XCTAssertEqual(set.code, "aer")
        XCTAssertEqual(set.mtgoCode, "aer")
        XCTAssertEqual(set.arenaCode, "aer")
        XCTAssertEqual(set.printedSize, 184)
        XCTAssertEqual(set.nonfoilOnly, false)
        XCTAssertNotNil(set.tcgplayerId)
    }

    func testSymbol() throws {
        let symbol: Swiftfall.Symbol = try fixture("symbol")
        XCTAssertEqual(symbol.symbol, "{T}")
        XCTAssertNotNil(symbol.svgUri)
        XCTAssertEqual(symbol.manaValue, 0)
        XCTAssertEqual(symbol.hybrid, false)
        XCTAssertEqual(symbol.gathererAlternates ?? [], ["ocT", "oT"])
    }

    func testManaCost() throws {
        let cost: Swiftfall.ManaCost = try fixture("mana_cost")
        XCTAssertEqual(cost.cost, "{X}{U}{R}")
        XCTAssertEqual(cost.cmc, 2)
        XCTAssertTrue(cost.multicolored)
    }

    func testRulings() throws {
        let rulings: Swiftfall.RulingList = try fixture("rulings")
        XCTAssertFalse(rulings.data.isEmpty)
        XCTAssertNotNil(rulings.data[0].oracleId)
    }

    func testMigration() throws {
        let migration: Swiftfall.Migration = try fixture("migration")
        XCTAssertEqual(migration.migrationStrategy, "merge")
        XCTAssertNotNil(migration.newScryfallId)
        XCTAssertNotNil(migration.metadata?["lang"]?.stringValue)
    }

    func testBulkData() throws {
        let bulk: Swiftfall.BulkData = try fixture("bulk_data")
        XCTAssertEqual(bulk.type, "oracle_cards")
        XCTAssertNotNil(bulk.jsonlDownloadUri)
        XCTAssertNotNil(bulk.compressedSize)
    }

    func testSearchPage() throws {
        let page: Swiftfall.CardList = try fixture("search_page")
        XCTAssertTrue(page.hasMore)
        XCTAssertNotNil(page.nextPage)
        XCTAssertNotNil(page.totalCards)
    }

    func testManifestPage() throws {
        let page: Swiftfall.ManifestList = try fixture("manifest_page")
        XCTAssertFalse(page.data.isEmpty)
        XCTAssertFalse(page.data[0].setCode.isEmpty)
    }

    func testCardIdentifierEncodesSnakeCase() throws {
        let data = try Swiftfall.makeEncoder().encode([
            Swiftfall.CardIdentifier.collectorNumber("150", set: "mrd"),
            Swiftfall.CardIdentifier.multiverseId(409574),
        ])
        let json = String(decoding: data, as: UTF8.self)
        XCTAssertTrue(json.contains("\"collector_number\":\"150\""))
        XCTAssertTrue(json.contains("\"multiverse_id\":409574"))
        XCTAssertFalse(json.contains("null"))
    }
}

/// Offline tests for request building and rate limiting.
final class RequestTests: XCTestCase {

    func testQueryValuesArePercentEncoded() throws {
        let request = try Swiftfall.APIRequest(path: ["cards", "search"], query: [("q", "o:\"+1/+1\" t:elf & c=g"), ("page", nil)])
        XCTAssertEqual(request.url.absoluteString,
                       "https://api.scryfall.com/cards/search?q=o%3A%22%2B1%2F%2B1%22%20t%3Aelf%20%26%20c%3Dg")
    }

    func testPathComponentsArePercentEncoded() throws {
        let request = try Swiftfall.APIRequest(path: ["cards", "sld", "★1", "ja"])
        XCTAssertEqual(request.url.absoluteString, "https://api.scryfall.com/cards/sld/%E2%98%851/ja")
    }

    func testApostropheAndUnicodeNames() throws {
        let request = try Swiftfall.APIRequest(path: ["cards", "named"], query: [("exact", "Gaea's Blessing"), ("set", nil)])
        XCTAssertEqual(request.url.absoluteString, "https://api.scryfall.com/cards/named?exact=Gaea%27s%20Blessing")
    }

    func testRateLimiterSpacesRequests() throws {
        let limiter = RateLimiter()
        let search = URL(string: "https://api.scryfall.com/cards/search?q=a")!
        let named = URL(string: "https://api.scryfall.com/cards/named?exact=Opt")!
        let set = URL(string: "https://api.scryfall.com/sets/aer")!
        XCTAssertEqual(limiter.reserve(for: search), 0, accuracy: 0.01)
        // search, named, random and collection share one 2/second budget.
        XCTAssertEqual(limiter.reserve(for: named), 0.55, accuracy: 0.05)
        // Other methods have their own 10/second budget and aren't blocked by queued searches.
        XCTAssertEqual(limiter.reserve(for: set), 0, accuracy: 0.01)
        XCTAssertEqual(limiter.reserve(for: set), 0.1, accuracy: 0.05)
        // Image CDN requests aren't rate limited.
        XCTAssertEqual(limiter.reserve(for: URL(string: "https://cards.scryfall.io/x.jpg")!), 0)
    }

    func testRateLimiterPenaltyAfter429() throws {
        let limiter = RateLimiter()
        limiter.penalize()
        XCTAssertEqual(limiter.reserve(for: URL(string: "https://api.scryfall.com/sets")!), 30, accuracy: 0.5)
    }
}
