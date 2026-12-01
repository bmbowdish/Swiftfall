import Foundation

// https://scryfall.com/docs/api/cards
extension Swiftfall {

    // MARK: - Search options

    /// How `searchCards` rolls up duplicate results.
    public enum UniqueMode: String {
        case cards, art, prints
    }

    /// How `searchCards` sorts results.
    public enum SortOrder: String {
        case name, set, released, rarity, color, usd, tix, eur, cmc, power, toughness, edhrec, penny, artist, review
    }

    /// The direction `searchCards` sorts in.
    public enum SortDirection: String {
        case auto, asc, desc
    }

    /// Sort order for the card manifest.
    public enum ManifestOrder: String {
        case released, imageupdated
    }

    private static func searchQuery(_ query: String, unique: UniqueMode?, order: SortOrder?, dir: SortDirection?,
                                    includeExtras: Bool, includeMultilingual: Bool, includeVariations: Bool,
                                    page: Int?) -> [(String, String?)] {
        return [
            ("q", query),
            ("unique", unique?.rawValue),
            ("order", order?.rawValue),
            ("dir", dir?.rawValue),
            ("include_extras", includeExtras ? "true" : nil),
            ("include_multilingual", includeMultilingual ? "true" : nil),
            ("include_variations", includeVariations ? "true" : nil),
            ("page", page.map(String.init)),
        ]
    }

    // MARK: - Search

    /// Full-text search using Scryfall’s search syntax. Returns one page (up to 175 cards);
    /// use `getNextPage()` / `getAllPages()` on the result for more.
    /// https://scryfall.com/docs/api/cards/search
    public static func searchCards(query: String, unique: UniqueMode? = nil, order: SortOrder? = nil,
                                   dir: SortDirection? = nil, includeExtras: Bool = false,
                                   includeMultilingual: Bool = false, includeVariations: Bool = false,
                                   page: Int? = nil) throws -> CardList {
        return try fetch(path: ["cards", "search"], query: searchQuery(
            query, unique: unique, order: order, dir: dir, includeExtras: includeExtras,
            includeMultilingual: includeMultilingual, includeVariations: includeVariations, page: page))
    }

    public static func searchCards(query: String, unique: UniqueMode? = nil, order: SortOrder? = nil,
                                   dir: SortDirection? = nil, includeExtras: Bool = false,
                                   includeMultilingual: Bool = false, includeVariations: Bool = false,
                                   page: Int? = nil) async throws -> CardList {
        return try await fetchAsync(path: ["cards", "search"], query: searchQuery(
            query, unique: unique, order: order, dir: dir, includeExtras: includeExtras,
            includeMultilingual: includeMultilingual, includeVariations: includeVariations, page: page))
    }

    // MARK: - Named

    /// Fuzzy name search, e.g. `"jac bele"` → Jace Beleren. Optionally limited to one set.
    public static func getCard(fuzzy: String, set: String? = nil) throws -> Card {
        return try fetch(path: ["cards", "named"], query: [("fuzzy", fuzzy), ("set", set)])
    }

    public static func getCard(fuzzy: String, set: String? = nil) async throws -> Card {
        return try await fetchAsync(path: ["cards", "named"], query: [("fuzzy", fuzzy), ("set", set)])
    }

    /// Exact (case-insensitive) name search. Optionally limited to one set.
    public static func getCard(exact: String, set: String? = nil) throws -> Card {
        return try fetch(path: ["cards", "named"], query: [("exact", exact), ("set", set)])
    }

    public static func getCard(exact: String, set: String? = nil) async throws -> Card {
        return try await fetchAsync(path: ["cards", "named"], query: [("exact", exact), ("set", set)])
    }

    // MARK: - Autocomplete

    /// Up to 20 card names that could complete the given string.
    public static func autocomplete(_ string: String, includeExtras: Bool = false) throws -> Catalog {
        return try fetch(path: ["cards", "autocomplete"],
                         query: [("q", string), ("include_extras", includeExtras ? "true" : nil)])
    }

    public static func autocomplete(_ string: String, includeExtras: Bool = false) async throws -> Catalog {
        return try await fetchAsync(path: ["cards", "autocomplete"],
                                    query: [("q", string), ("include_extras", includeExtras ? "true" : nil)])
    }

    // MARK: - Random

    /// A random card, optionally filtered by a Scryfall search query.
    public static func getRandomCard(query: String? = nil) throws -> Card {
        return try fetch(path: ["cards", "random"], query: [("q", query)])
    }

    public static func getRandomCard(query: String? = nil) async throws -> Card {
        return try await fetchAsync(path: ["cards", "random"], query: [("q", query)])
    }

    // MARK: - Collection

    /// Fetches many cards at once by identifier. Requests are batched 75 at a time.
    /// Identifiers that don't match are returned in `notFound`.
    /// https://scryfall.com/docs/api/cards/collection
    public static func getCollection(identifiers: [CardIdentifier]) throws -> CardList {
        var cards: [Card] = []
        var notFound: [CardIdentifier] = []
        for batch in collectionBatches(identifiers) {
            let list: CardList = try fetch(try collectionRequest(batch))
            cards += list.data
            notFound += list.notFound ?? []
        }
        return CardList(data: cards, notFound: notFound)
    }

    public static func getCollection(identifiers: [CardIdentifier]) async throws -> CardList {
        var cards: [Card] = []
        var notFound: [CardIdentifier] = []
        for batch in collectionBatches(identifiers) {
            let list: CardList = try await fetchAsync(try collectionRequest(batch))
            cards += list.data
            notFound += list.notFound ?? []
        }
        return CardList(data: cards, notFound: notFound)
    }

    private struct CollectionBody: Encodable {
        let identifiers: [CardIdentifier]
    }

    private static func collectionBatches(_ identifiers: [CardIdentifier]) -> [[CardIdentifier]] {
        return stride(from: 0, to: identifiers.count, by: 75).map {
            Array(identifiers[$0..<min($0 + 75, identifiers.count)])
        }
    }

    private static func collectionRequest(_ batch: [CardIdentifier]) throws -> APIRequest {
        var request = try APIRequest(path: ["cards", "collection"])
        request.method = "POST"
        request.body = try makeEncoder().encode(CollectionBody(identifiers: batch))
        return request
    }

    // MARK: - By set code and collector number

    /// A card by set code and collector number, optionally in another language (e.g. `"ja"`).
    public static func getCard(code: String, number: String, lang: String? = nil) throws -> Card {
        return try fetch(path: ["cards", code.lowercased(), number] + (lang.map { [$0] } ?? []))
    }

    public static func getCard(code: String, number: String, lang: String? = nil) async throws -> Card {
        return try await fetchAsync(path: ["cards", code.lowercased(), number] + (lang.map { [$0] } ?? []))
    }

    /// A card by set code and collector number. Collector numbers can contain letters
    /// (e.g. `"123a"`, `"★"`); prefer the `String` overload.
    public static func getCard(code: String, number: Int) throws -> Card {
        return try getCard(code: code, number: String(number))
    }

    public static func getCard(code: String, number: Int) async throws -> Card {
        return try await getCard(code: code, number: String(number))
    }

    // MARK: - By ID

    /// A card by its Scryfall ID.
    public static func getCard(id: String) throws -> Card {
        return try fetch(path: ["cards", id])
    }

    public static func getCard(id: String) async throws -> Card {
        return try await fetchAsync(path: ["cards", id])
    }

    /// A card by its Gatherer multiverse ID.
    public static func getCard(multiverse: Int) throws -> Card {
        return try fetch(path: ["cards", "multiverse", String(multiverse)])
    }

    public static func getCard(multiverse: Int) async throws -> Card {
        return try await fetchAsync(path: ["cards", "multiverse", String(multiverse)])
    }

    /// A card by its Magic Online ID (catalog ID).
    public static func getCard(mtgo: Int) throws -> Card {
        return try fetch(path: ["cards", "mtgo", String(mtgo)])
    }

    public static func getCard(mtgo: Int) async throws -> Card {
        return try await fetchAsync(path: ["cards", "mtgo", String(mtgo)])
    }

    /// A card by its MTG Arena ID.
    public static func getCard(arena: Int) throws -> Card {
        return try fetch(path: ["cards", "arena", String(arena)])
    }

    public static func getCard(arena: Int) async throws -> Card {
        return try await fetchAsync(path: ["cards", "arena", String(arena)])
    }

    /// A card by its TCGplayer productId.
    public static func getCard(tcgplayer: Int) throws -> Card {
        return try fetch(path: ["cards", "tcgplayer", String(tcgplayer)])
    }

    public static func getCard(tcgplayer: Int) async throws -> Card {
        return try await fetchAsync(path: ["cards", "tcgplayer", String(tcgplayer)])
    }

    /// A card by its Cardmarket idProduct.
    public static func getCard(cardmarket: Int) throws -> Card {
        return try fetch(path: ["cards", "cardmarket", String(cardmarket)])
    }

    public static func getCard(cardmarket: Int) async throws -> Card {
        return try await fetchAsync(path: ["cards", "cardmarket", String(cardmarket)])
    }

    // MARK: - Manifest

    /// A compact listing of every card (15,000 per page) for syncing a local copy.
    /// Rate limited to 10 requests per minute.
    /// https://scryfall.com/docs/api/cards/manifest
    public static func getManifest(lang: String? = nil, order: ManifestOrder? = nil, page: Int? = nil) throws -> ManifestList {
        return try fetch(path: ["cards", "manifest"],
                         query: [("lang", lang), ("order", order?.rawValue), ("page", page.map(String.init))])
    }

    public static func getManifest(lang: String? = nil, order: ManifestOrder? = nil, page: Int? = nil) async throws -> ManifestList {
        return try await fetchAsync(path: ["cards", "manifest"],
                                    query: [("lang", lang), ("order", order?.rawValue), ("page", page.map(String.init))])
    }

    // MARK: - Removed

    @available(*, deprecated, message: "Scryfall removed the /cards endpoint. Use searchCards(query:), getManifest(), or bulk data instead.")
    public static func getCardList() throws -> CardList {
        throw SwiftfallError.endpointRemoved(
            "Scryfall removed the /cards endpoint. Use searchCards(query:), getManifest(), or bulk data instead.")
    }

    @available(*, deprecated, message: "Scryfall removed the /cards endpoint. Use searchCards(query:page:), getManifest(), or bulk data instead.")
    public static func getCardList(page: Int) throws -> CardList {
        return try getCardList()
    }
}
