//
//  LiveAPITests.swift
//  Swiftfall
//
//  Created by Braden Bowdish on 2/24/18.
//
//  These tests call the live Scryfall API. Set SWIFTFALL_SKIP_LIVE=1 to skip them.
//

import XCTest
import Swiftfall

class LiveAPITests: XCTestCase {

    override func setUpWithError() throws {
        if ProcessInfo.processInfo.environment["SWIFTFALL_SKIP_LIVE"] != nil {
            throw XCTSkip("Live Scryfall API tests skipped (SWIFTFALL_SKIP_LIVE is set).")
        }
        Swiftfall.userAgent = "SwiftfallTests/2.0"
    }

    // MARK: - Symbology

    func testSymbols() throws {
        let syms = try Swiftfall.getSymbols()
        XCTAssertGreaterThan(syms.data.count, 1)
        XCTAssertNotNil(syms.data.first { $0.symbol == "{W}" }?.svgUri)
    }

    func testParseMana() throws {
        let cost = try Swiftfall.parseMana("2ww")
        XCTAssertEqual(cost.cost, "{2}{W}{W}")
        XCTAssertEqual(cost.cmc, 4)
    }

    // MARK: - Rulings

    func testRulingList() throws {
        let rulings = try Swiftfall.getRulingList(code: "ima", number: 65)
        XCTAssertGreaterThan(rulings.data.count, 1)
    }

    func testRulingsByOtherIdentifiers() throws {
        XCTAssertFalse(try Swiftfall.getRulingList(multiverse: 3255).data.isEmpty)
        XCTAssertFalse(try Swiftfall.getRulingList(arena: 67462).data.isEmpty)
        let card = try Swiftfall.getCard(code: "cma", number: "176")
        XCTAssertFalse(try Swiftfall.getRulingList(id: card.id).data.isEmpty)
        XCTAssertFalse(try Swiftfall.getRulingList(for: card).data.isEmpty)
    }

    // MARK: - Cards

    func testRandomCard() throws {
        _ = try Swiftfall.getRandomCard()
    }

    func testRandomCardWithQuery() throws {
        let card = try Swiftfall.getRandomCard(query: "t:goblin")
        let typeLines = [card.typeLine].compactMap { $0 } + (card.cardFaces ?? []).compactMap { $0.typeLine }
        XCTAssertTrue(typeLines.contains { $0.contains("Goblin") })
    }

    func testGetCardCodeNumber() throws {
        let card = try Swiftfall.getCard(code: "xln", number: 96)
        XCTAssertEqual(card.name, "Costly Plunder")
    }

    func testGetCardCodeNumberLanguage() throws {
        let card = try Swiftfall.getCard(code: "dom", number: "1", lang: "ja")
        XCTAssertEqual(card.lang, "ja")
        XCTAssertNotNil(card.printedName)
    }

    func testGetCardNonNumericCollectorNumber() throws {
        let card = try Swiftfall.getCard(code: "war", number: "1★", lang: "ja")
        XCTAssertEqual(card.collectorNumber, "1★")
        XCTAssertEqual(card.lang, "ja")
    }

    func testFractionalManaCost() throws {
        let card = try Swiftfall.getCard(exact: "Little Girl")
        XCTAssertEqual(card.cmc, 0.5)
    }

    func testFuzzySpellSimpleSingleWord() throws {
        _ = try Swiftfall.getCard(fuzzy: "Shock")
    }

    func testFuzzySpellSimpleMultiWord() throws {
        _ = try Swiftfall.getCard(fuzzy: "Fatal Push")
    }

    func testFuzzySpellApostrophe() throws {
        _ = try Swiftfall.getCard(fuzzy: "Gaea's Blessing")
    }

    func testExactSpellSimpleSingleWord() throws {
        _ = try Swiftfall.getCard(exact: "Shock")
    }

    func testExactSpellSimpleMultiWord() throws {
        _ = try Swiftfall.getCard(exact: "Fatal Push")
    }

    func testExactSpellApostrophe() throws {
        _ = try Swiftfall.getCard(exact: "Gaea's Blessing")
    }

    func testExactWithSet() throws {
        let card = try Swiftfall.getCard(exact: "Lightning Bolt", set: "m10")
        XCTAssertEqual(card.set, "m10")
    }

    func testFuzzyCreatureSimpleSingleWordStringPowerStringTough() throws {
        _ = try Swiftfall.getCard(fuzzy: "Tarmogoyf")
    }

    func testFuzzyCreatureSimpleSingleWord() throws {
        let card = try Swiftfall.getCard(fuzzy: "Triskelion")
        XCTAssertNotNil(card.power)
    }

    func testExactCreatureApostrophe() throws {
        let card = try Swiftfall.getCard(exact: "Abu Ja'far")
        XCTAssertNotNil(card.power)
    }

    func testExactNotMTGO() throws {
        _ = try Swiftfall.getCard(exact: "Flash")
    }

    func testVeryFuzzy() throws {
        _ = try Swiftfall.getCard(fuzzy: "austere")
    }

    func testExactVsFuzzy() throws {
        let cardF = try Swiftfall.getCard(fuzzy: "aust comm")
        let cardE = try Swiftfall.getCard(exact: "Austere Command")
        XCTAssertEqual(cardF.name, cardE.name)
    }

    func testAmbiguousFuzzyThrowsScryfallError() throws {
        XCTAssertThrowsError(try Swiftfall.getCard(fuzzy: "bolt")) { error in
            let apiError = error as? Swiftfall.ScryfallError
            XCTAssertEqual(apiError?.status, 404)
            XCTAssertEqual(apiError?.type, "ambiguous")
        }
    }

    func testPurchaseURI() throws {
        let card = try Swiftfall.getCard(fuzzy: "Black Lotus")
        XCTAssertNotNil(card.purchaseUris)
    }

    func testPlaneswalker() throws {
        let card = try Swiftfall.getCard(exact: "Jace Beleren")
        XCTAssertNotNil(card.loyalty)
    }

    func testBattle() throws {
        let card = try Swiftfall.getCard(exact: "Invasion of Zendikar")
        XCTAssertNotNil(card.cardFaces?.first?.defense)
    }

    func testImageURIs() throws {
        let card = try Swiftfall.getCard(exact: "Lightning Bolt")
        XCTAssertNotNil(card.imageUris?.normal)
        XCTAssertNotNil(card.imageUris?["art_crop"])
    }

    func testDoubleFaced() throws {
        let card = try Swiftfall.getCard(fuzzy: "Jace Vryn's Prodigy")
        XCTAssertEqual(card.cardFaces?.count, 2)
    }

    func testLegalities() throws {
        let card = try Swiftfall.getCard(exact: "Black Lotus")
        XCTAssertEqual(card.legalities["vintage"], "restricted")
    }

    func testEDHRECRank() throws {
        _ = try Swiftfall.getCard(exact: "Sensei's Divining Top").edhrecRank
    }

    func testReserved() throws {
        XCTAssertTrue(try Swiftfall.getCard(exact: "Black Lotus").reserved)
    }

    func testPrices() throws {
        let card = try Swiftfall.getCard(fuzzy: "Brainstorm")
        XCTAssertNotNil(card.prices)
    }

    func testCardByOtherIdentifiers() throws {
        let byArena = try Swiftfall.getCard(arena: 67330)
        XCTAssertEqual(byArena.arenaId, 67330)
        let byMultiverse = try Swiftfall.getCard(multiverse: 409574)
        XCTAssertTrue(byMultiverse.multiverseIds?.contains(409574) ?? false)
        let byMTGO = try Swiftfall.getCard(mtgo: 54957)
        XCTAssertTrue(byMTGO.mtgoId == 54957 || byMTGO.mtgoFoilId == 54957)
        let byTCGplayer = try Swiftfall.getCard(tcgplayer: 162145)
        XCTAssertEqual(byTCGplayer.tcgplayerId, 162145)
        let byCardmarket = try Swiftfall.getCard(cardmarket: 262945)
        XCTAssertEqual(byCardmarket.cardmarketId, 262945)
        let byId = try Swiftfall.getCard(id: byArena.id)
        XCTAssertEqual(byId.id, byArena.id)
    }

    // MARK: - Search & pagination

    func testSearch() throws {
        let page = try Swiftfall.searchCards(query: "c:white mv=1")
        XCTAssertTrue(page.hasMore)
        XCTAssertEqual(page.data.count, 175)
        XCTAssertGreaterThan(page.totalCards ?? 0, 175)
        let next = try XCTUnwrap(try page.getNextPage())
        XCTAssertNotEqual(next.data.first?.id, page.data.first?.id)
    }

    func testSearchOptions() throws {
        let page = try Swiftfall.searchCards(query: "!\"Lightning Bolt\"", unique: .prints, order: .released, dir: .asc)
        XCTAssertGreaterThan(page.data.count, 1)
        XCTAssertEqual(page.data.first?.set, "lea")
    }

    func testSearchAllPages() throws {
        let page = try Swiftfall.searchCards(query: "t:wall c:u mv<=2 r:c")
        let all = try page.getAllPages()
        XCTAssertEqual(all.count, page.totalCards)
    }

    func testSearchWithNoResultsThrows() throws {
        XCTAssertThrowsError(try Swiftfall.searchCards(query: "is:slick cmc>cmc")) { error in
            XCTAssertNotNil((error as? Swiftfall.ScryfallError)?.warnings)
        }
    }

    func testCollection() throws {
        let list = try Swiftfall.getCollection(identifiers: [
            .name("Ancient Tomb"),
            .collectorNumber("150", set: "mrd"),
            .multiverseId(409574),
            .name("Definitely Not A Real Card Name"),
        ])
        XCTAssertEqual(list.data.count, 3)
        XCTAssertEqual(list.notFound?.count, 1)
        XCTAssertEqual(list.notFound?.first?.name, "Definitely Not A Real Card Name")
    }

    func testCollectionBatchesOver75() throws {
        let names = try Swiftfall.searchCards(query: "t:goblin r:c", unique: .cards).data.prefix(80).compactMap { $0.name }
        let list = try Swiftfall.getCollection(identifiers: names.map { .name($0) })
        XCTAssertEqual(list.data.count, names.count)
    }

    func testAutocomplete() throws {
        let catalog = try Swiftfall.autocomplete("Thal")
        XCTAssertFalse(catalog.data.isEmpty)
    }

    func testAutocompleteEncodesInput() throws {
        let catalog = try Swiftfall.autocomplete("Gaea's B")
        XCTAssertTrue(catalog.data.contains("Gaea's Blessing"))
    }

    func testManifest() throws {
        let manifest = try Swiftfall.getManifest(lang: "en")
        XCTAssertFalse(manifest.data.isEmpty)
        XCTAssertTrue(manifest.hasMore)
    }

    @available(*, deprecated)
    func testRemovedCardListEndpointThrows() throws {
        XCTAssertThrowsError(try Swiftfall.getCardList())
    }

    // MARK: - Sets

    func testSetCode() throws {
        let set = try Swiftfall.getSet(code: "KTK")
        XCTAssertEqual(set.code, "ktk")
        XCTAssertNotNil(set.mtgoCode)
    }

    func testSetFoil() throws {
        XCTAssertFalse(try Swiftfall.getSet(code: "KTK").foilOnly)
    }

    func testSetCodeNoBlock() throws {
        _ = try Swiftfall.getSet(code: "EMA")
    }

    func testSetByIdAndTCGplayer() throws {
        let set = try Swiftfall.getSet(code: "aer")
        XCTAssertEqual(try Swiftfall.getSet(id: try XCTUnwrap(set.id)).code, "aer")
        XCTAssertEqual(try Swiftfall.getSet(tcgplayer: try XCTUnwrap(set.tcgplayerId)).code, "aer")
    }

    func testSetList() throws {
        XCTAssertGreaterThan(try Swiftfall.getSetList().data.count, 500)
    }

    func testSetGetCardsInOrder() throws {
        let set = try Swiftfall.getSet(code: "ktk")
        let pages = set.getCards()
        XCTAssertGreaterThan(pages.count, 1)
        XCTAssertEqual(pages.first??.data.first?.collectorNumber, "1")
        let all = try set.getAllCards()
        XCTAssertEqual(all.count, pages.compactMap { $0?.data.count }.reduce(0, +))
    }

    // MARK: - Catalogs

    func testCatalog() throws {
        XCTAssertNotNil(try Swiftfall.getCatalog(catalog: "land-types").totalValues)
    }

    func testEveryCatalog() throws {
        for name in Swiftfall.CatalogName.allCases {
            XCTAssertFalse(try Swiftfall.getCatalog(name).data.isEmpty, name.rawValue)
        }
    }

    func testCatalogShortcuts() throws {
        _ = try Swiftfall.cardNames()
        _ = try Swiftfall.wordBank()
        _ = try Swiftfall.creatureTypes()
        _ = try Swiftfall.planeswalkerTypes()
        _ = try Swiftfall.landTypes()
        _ = try Swiftfall.spellTypes()
        _ = try Swiftfall.artifactTypes()
        _ = try Swiftfall.powers()
        _ = try Swiftfall.toughnesses()
        _ = try Swiftfall.loyalties()
        _ = try Swiftfall.watermarks()
        _ = try Swiftfall.keywordAbilities()
        _ = try Swiftfall.battleTypes()
    }

    // MARK: - Bulk data & migrations

    func testBulkData() throws {
        let list = try Swiftfall.getBulkDataList()
        XCTAssertTrue(list.data.contains { $0.type == "default_cards" })
        let oracle = try Swiftfall.getBulkData("oracle_cards")
        XCTAssertNotNil(oracle.jsonlDownloadUri)
    }

    func testMigrations() throws {
        let list = try Swiftfall.getMigrations()
        let first = try XCTUnwrap(list.data.first)
        XCTAssertEqual(try Swiftfall.getMigration(id: first.id).id, first.id)
    }

    // MARK: - async/await

    func testAsyncVariants() async throws {
        let card = try await Swiftfall.getCard(exact: "Black Lotus")
        XCTAssertEqual(card.name, "Black Lotus")
        let search = try await Swiftfall.searchCards(query: "t:wall c:u mv<=2 r:c")
        let all = try await search.getAllPages()
        XCTAssertEqual(all.count, search.totalCards)
        let set = try await Swiftfall.getSet(code: "aer")
        XCTAssertEqual(set.name, "Aether Revolt")
        let cost = try await Swiftfall.parseMana("RUx")
        XCTAssertEqual(cost.cost, "{X}{U}{R}")
    }

    func testAsyncConcurrentRequestsRespectRateLimit() async throws {
        let start = Date()
        async let a = Swiftfall.getCard(exact: "Shock")
        async let b = Swiftfall.getCard(exact: "Opt")
        async let c = Swiftfall.getCard(exact: "Duress")
        let names = try await [a, b, c].compactMap { $0.name }
        XCTAssertEqual(Set(names), ["Shock", "Opt", "Duress"])
        // /cards/named allows 2 requests per second, so three requests take at least ~1s.
        XCTAssertGreaterThanOrEqual(Date().timeIntervalSince(start), 0.95)
    }
}
