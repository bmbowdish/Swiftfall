import Foundation

// MARK: - Sets
// https://scryfall.com/docs/api/sets
extension Swiftfall {

    /// Every set on Scryfall.
    public static func getSetList() throws -> SetList {
        return try fetch(path: ["sets"])
    }

    public static func getSetList() async throws -> SetList {
        return try await fetchAsync(path: ["sets"])
    }

    /// A set by its code, e.g. `"ktk"`.
    public static func getSet(code: String) throws -> ScryfallSet {
        return try fetch(path: ["sets", code.lowercased()])
    }

    public static func getSet(code: String) async throws -> ScryfallSet {
        return try await fetchAsync(path: ["sets", code.lowercased()])
    }

    /// A set by its Scryfall ID.
    public static func getSet(id: String) throws -> ScryfallSet {
        return try fetch(path: ["sets", id])
    }

    public static func getSet(id: String) async throws -> ScryfallSet {
        return try await fetchAsync(path: ["sets", id])
    }

    /// A set by its TCGplayer groupId.
    public static func getSet(tcgplayer: Int) throws -> ScryfallSet {
        return try fetch(path: ["sets", "tcgplayer", String(tcgplayer)])
    }

    public static func getSet(tcgplayer: Int) async throws -> ScryfallSet {
        return try await fetchAsync(path: ["sets", "tcgplayer", String(tcgplayer)])
    }
}

// MARK: - Rulings
// https://scryfall.com/docs/api/rulings
extension Swiftfall {

    /// Rulings for a card by set code and collector number.
    public static func getRulingList(code: String, number: String) throws -> RulingList {
        return try fetch(path: ["cards", code.lowercased(), number, "rulings"])
    }

    public static func getRulingList(code: String, number: String) async throws -> RulingList {
        return try await fetchAsync(path: ["cards", code.lowercased(), number, "rulings"])
    }

    public static func getRulingList(code: String, number: Int) throws -> RulingList {
        return try getRulingList(code: code, number: String(number))
    }

    public static func getRulingList(code: String, number: Int) async throws -> RulingList {
        return try await getRulingList(code: code, number: String(number))
    }

    /// Rulings for a card by Scryfall ID.
    public static func getRulingList(id: String) throws -> RulingList {
        return try fetch(path: ["cards", id, "rulings"])
    }

    public static func getRulingList(id: String) async throws -> RulingList {
        return try await fetchAsync(path: ["cards", id, "rulings"])
    }

    /// Rulings for a card by multiverse ID.
    public static func getRulingList(multiverse: Int) throws -> RulingList {
        return try fetch(path: ["cards", "multiverse", String(multiverse), "rulings"])
    }

    public static func getRulingList(multiverse: Int) async throws -> RulingList {
        return try await fetchAsync(path: ["cards", "multiverse", String(multiverse), "rulings"])
    }

    /// Rulings for a card by MTGO ID.
    public static func getRulingList(mtgo: Int) throws -> RulingList {
        return try fetch(path: ["cards", "mtgo", String(mtgo), "rulings"])
    }

    public static func getRulingList(mtgo: Int) async throws -> RulingList {
        return try await fetchAsync(path: ["cards", "mtgo", String(mtgo), "rulings"])
    }

    /// Rulings for a card by Arena ID.
    public static func getRulingList(arena: Int) throws -> RulingList {
        return try fetch(path: ["cards", "arena", String(arena), "rulings"])
    }

    public static func getRulingList(arena: Int) async throws -> RulingList {
        return try await fetchAsync(path: ["cards", "arena", String(arena), "rulings"])
    }

    /// Rulings for a card object you already have.
    public static func getRulingList(for card: Card) throws -> RulingList {
        return try fetch(uri: card.rulingsUri)
    }

    public static func getRulingList(for card: Card) async throws -> RulingList {
        return try await fetchAsync(uri: card.rulingsUri)
    }
}

// MARK: - Symbology
// https://scryfall.com/docs/api/card-symbols
extension Swiftfall {

    /// Every card symbol.
    public static func getSymbols() throws -> SymbolList {
        return try fetch(path: ["symbology"])
    }

    public static func getSymbols() async throws -> SymbolList {
        return try await fetchAsync(path: ["symbology"])
    }

    /// Parses a mana cost string such as `"2WW"` or `"RUx"`.
    public static func parseMana(_ cost: String) throws -> ManaCost {
        return try fetch(path: ["symbology", "parse-mana"], query: [("cost", cost)])
    }

    public static func parseMana(_ cost: String) async throws -> ManaCost {
        return try await fetchAsync(path: ["symbology", "parse-mana"], query: [("cost", cost)])
    }
}

// MARK: - Catalogs
// https://scryfall.com/docs/api/catalogs
extension Swiftfall {

    /// The catalogs Scryfall provides.
    public enum CatalogName: String, CaseIterable {
        case cardNames = "card-names"
        case artistNames = "artist-names"
        case wordBank = "word-bank"
        case supertypes = "supertypes"
        case cardTypes = "card-types"
        case artifactTypes = "artifact-types"
        case battleTypes = "battle-types"
        case creatureTypes = "creature-types"
        case enchantmentTypes = "enchantment-types"
        case landTypes = "land-types"
        case planeswalkerTypes = "planeswalker-types"
        case spellTypes = "spell-types"
        case powers = "powers"
        case toughnesses = "toughnesses"
        case loyalties = "loyalties"
        case watermarks = "watermarks"
        case keywordAbilities = "keyword-abilities"
        case keywordActions = "keyword-actions"
        case abilityWords = "ability-words"
        case flavorWords = "flavor-words"
    }

    /// A catalog by its name, e.g. `"land-types"`.
    public static func getCatalog(catalog: String) throws -> Catalog {
        return try fetch(path: ["catalog", catalog])
    }

    public static func getCatalog(catalog: String) async throws -> Catalog {
        return try await fetchAsync(path: ["catalog", catalog])
    }

    public static func getCatalog(_ catalog: CatalogName) throws -> Catalog {
        return try getCatalog(catalog: catalog.rawValue)
    }

    public static func getCatalog(_ catalog: CatalogName) async throws -> Catalog {
        return try await getCatalog(catalog: catalog.rawValue)
    }

    /// Prints a list of all catalogs.
    public static func catalogs() {
        print("There are \(CatalogName.allCases.count) catalogs.\n" +
              CatalogName.allCases.map { "* \($0.rawValue)" }.joined(separator: "\n"))
    }

    public static func cardNames() throws -> Catalog { return try getCatalog(.cardNames) }
    public static func artistNames() throws -> Catalog { return try getCatalog(.artistNames) }
    public static func wordBank() throws -> Catalog { return try getCatalog(.wordBank) }
    public static func supertypes() throws -> Catalog { return try getCatalog(.supertypes) }
    public static func cardTypes() throws -> Catalog { return try getCatalog(.cardTypes) }
    public static func artifactTypes() throws -> Catalog { return try getCatalog(.artifactTypes) }
    public static func battleTypes() throws -> Catalog { return try getCatalog(.battleTypes) }
    public static func creatureTypes() throws -> Catalog { return try getCatalog(.creatureTypes) }
    public static func enchantmentTypes() throws -> Catalog { return try getCatalog(.enchantmentTypes) }
    public static func landTypes() throws -> Catalog { return try getCatalog(.landTypes) }
    public static func planeswalkerTypes() throws -> Catalog { return try getCatalog(.planeswalkerTypes) }
    public static func spellTypes() throws -> Catalog { return try getCatalog(.spellTypes) }
    public static func powers() throws -> Catalog { return try getCatalog(.powers) }
    public static func toughnesses() throws -> Catalog { return try getCatalog(.toughnesses) }
    public static func loyalties() throws -> Catalog { return try getCatalog(.loyalties) }
    public static func watermarks() throws -> Catalog { return try getCatalog(.watermarks) }
    public static func keywordAbilities() throws -> Catalog { return try getCatalog(.keywordAbilities) }
    public static func keywordActions() throws -> Catalog { return try getCatalog(.keywordActions) }
    public static func abilityWords() throws -> Catalog { return try getCatalog(.abilityWords) }
    public static func flavorWords() throws -> Catalog { return try getCatalog(.flavorWords) }
}

// MARK: - Bulk data
// https://scryfall.com/docs/api/bulk-data
extension Swiftfall {

    /// Every bulk data file.
    public static func getBulkDataList() throws -> BulkDataList {
        return try fetch(path: ["bulk-data"])
    }

    public static func getBulkDataList() async throws -> BulkDataList {
        return try await fetchAsync(path: ["bulk-data"])
    }

    /// A bulk data file by ID or by type (e.g. `"oracle_cards"`, `"default_cards"`).
    public static func getBulkData(_ idOrType: String) throws -> BulkData {
        return try fetch(path: ["bulk-data", idOrType])
    }

    public static func getBulkData(_ idOrType: String) async throws -> BulkData {
        return try await fetchAsync(path: ["bulk-data", idOrType])
    }
}

// MARK: - Migrations
// https://scryfall.com/docs/api/migrations
extension Swiftfall {

    /// Card migrations, most recent first.
    public static func getMigrations(page: Int? = nil) throws -> MigrationList {
        return try fetch(path: ["migrations"], query: [("page", page.map(String.init))])
    }

    public static func getMigrations(page: Int? = nil) async throws -> MigrationList {
        return try await fetchAsync(path: ["migrations"], query: [("page", page.map(String.init))])
    }

    /// A single migration by ID.
    public static func getMigration(id: String) throws -> Migration {
        return try fetch(path: ["migrations", id])
    }

    public static func getMigration(id: String) async throws -> Migration {
        return try await fetchAsync(path: ["migrations", id])
    }
}
