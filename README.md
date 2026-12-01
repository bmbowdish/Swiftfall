# Swiftfall
Swiftfall is a wrapper written in Swift for the [Scryfall API](https://scryfall.com/docs/api).

Scryfall is an API which handles information about the card game Magic: The Gathering.

Swiftfall 2.0 tracks the current Scryfall API: it sends the required `User-Agent` and `Accept`
headers, respects Scryfall's rate limits, covers every documented endpoint, and decodes every
field of the current Card, Set, Symbol, Ruling, Catalog, Bulk Data, and Migration objects.
See [CHANGELOG.md](CHANGELOG.md) for what changed from 1.x.

# Setup

Add Swiftfall to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/bmbowdish/Swiftfall.git", from: "2.0.0")
],
targets: [
    .target(name: "MyApp", dependencies: ["Swiftfall"]),
]
```

Requires Swift 5.5+ and macOS 10.15 / iOS 13 / tvOS 13 / watchOS 6, or Linux.

### Identify your app

Scryfall requires every request to carry a `User-Agent` that accurately names your application.
Set it once at launch:

```swift
import Swiftfall
Swiftfall.userAgent = "MyDeckApp/1.0"
```

# Usage

Every function comes in two flavours with the same name:

* **Synchronous**: blocks until the request finishes, `throws` on failure.
* **`async`**: use it from an async context with `try await`.

```swift
// Synchronous
let card = try Swiftfall.getCard(exact: "Black Lotus")

// async/await
let card = try await Swiftfall.getCard(exact: "Black Lotus")
```

Requests are automatically spaced out to stay under
[Scryfall's rate limits](https://scryfall.com/docs/api/rate-limits)
(2/second for search, named, random and collection; 10/minute for the manifest; 10/second for everything else).
If Scryfall ever answers with HTTP 429, Swiftfall holds all requests for Scryfall's 30-second penalty window.
You can turn this off with `Swiftfall.rateLimitingEnabled = false` if you handle limiting yourself.

## Errors

Errors returned by Scryfall are thrown as `Swiftfall.ScryfallError`:

```swift
do {
    _ = try Swiftfall.getCard(fuzzy: "bolt")
} catch let error as Swiftfall.ScryfallError {
    print(error.status)   // 404
    print(error.type)     // Optional("ambiguous")
    print(error.details)  // Too many cards match ambiguous name “bolt”...
}
```

Other failures (network, decoding) are thrown as `Swiftfall.SwiftfallError`.

## Types

All types are structs nested in `Swiftfall`.

| Type | Scryfall object |
|---|---|
| `Card` (with `Card.Face`, `Card.RelatedCard`, `Card.Prices`, `Card.ImageUris`, `Card.RelatedUris`, `Card.Preview`) | [Card](https://scryfall.com/docs/api/cards) |
| `ScryfallSet` (named so it doesn't clash with Swift's `Set`) | [Set](https://scryfall.com/docs/api/sets) |
| `Ruling` | [Ruling](https://scryfall.com/docs/api/rulings) |
| `Symbol`, `ManaCost` | [Card Symbol](https://scryfall.com/docs/api/card-symbols) |
| `Catalog` | [Catalog](https://scryfall.com/docs/api/catalogs) |
| `BulkData` | [Bulk Data](https://scryfall.com/docs/api/bulk-data) |
| `Migration` | [Migration](https://scryfall.com/docs/api/migrations) |
| `ManifestEntry` | [Manifest](https://scryfall.com/docs/api/cards/manifest) |
| `ScryfallList<Element>` | [List](https://scryfall.com/docs/api/lists) |

`CardList`, `SetList`, `RulingList`, `SymbolList`, `BulkDataList`, `MigrationList` and `ManifestList`
are type aliases for `ScryfallList` of the matching element.

## Cards

### Get a Card

```swift
Swiftfall.getCard(exact: String, set: String? = nil)      // Exact name
Swiftfall.getCard(fuzzy: String, set: String? = nil)      // Fuzzy name ("jac bele" → Jace Beleren)
Swiftfall.getCard(code: String, number: String, lang: String? = nil)  // Set code + collector number
Swiftfall.getCard(id: String)                             // Scryfall ID
Swiftfall.getCard(multiverse: Int)                        // Gatherer multiverse ID
Swiftfall.getCard(mtgo: Int)                              // Magic Online ID
Swiftfall.getCard(arena: Int)                             // MTG Arena ID
Swiftfall.getCard(tcgplayer: Int)                         // TCGplayer productId
Swiftfall.getCard(cardmarket: Int)                        // Cardmarket idProduct
Swiftfall.getRandomCard(query: String? = nil)             // Random card, optionally filtered
```

Ex.
```swift
import Swiftfall
do {
    let card = try Swiftfall.getCard(exact: "Black Lotus")
    print(card)
    print(card.prices?.usd ?? "no price")
    print(card.imageUris?.normal ?? "no image")
} catch {
    print(error)
}
```
Out.
```
Name: Black Lotus
Cost: {0}
Type Line: Artifact
Oracle Text:
{T}, Sacrifice this artifact: Add three mana of any one color.
```

Collector numbers are strings because they can contain letters or symbols:
```swift
let karn = try Swiftfall.getCard(code: "war", number: "1★", lang: "ja")
```

#### Multiface Cards

Double-faced, split, flip, adventure and similar cards put their per-face data in `cardFaces`.
For double-faced cards, the images are on each face (`card.cardFaces?[0].imageUris`), not on the card.

```swift
let card = try Swiftfall.getCard(exact: "Jace, Vryn's Prodigy")
let front = card.cardFaces![0]
let back = card.cardFaces![1]
print(front)
print(back)
```

Reversible cards have no top-level `oracleId`, `cmc` or `typeLine`; those values are on each face.

### Search

[Full-text search](https://scryfall.com/docs/syntax) returns one page (up to 175 cards) at a time.

```swift
let page = try Swiftfall.searchCards(query: "c:red pow=3",
                                     unique: .prints,      // .cards (default), .art, .prints
                                     order: .cmc,          // .name, .set, .released, .usd, .edhrec, ...
                                     dir: .asc)
print(page.totalCards ?? 0)

let nextPage = try page.getNextPage()   // nil on the last page
let everything = try page.getAllPages() // this page plus every following page
```

### Fetch many cards at once

`getCollection` takes any mix of identifiers. Swiftfall sends them to Scryfall in batches of 75.

```swift
let list = try Swiftfall.getCollection(identifiers: [
    .name("Ancient Tomb"),
    .name("Lightning Bolt", set: "m10"),
    .collectorNumber("150", set: "mrd"),
    .id("683a5707-cddb-494d-9b41-51b4584ded69"),
    .multiverseId(409574),
])
print(list.data)       // the cards found
print(list.notFound)   // identifiers that didn't match
```

### Autocomplete

```swift
let names = try Swiftfall.autocomplete("Thal")   // Catalog of up to 20 names
```

### Manifest

A compact listing of every card (15,000 per page) for keeping a local copy in sync.
Limited to 10 requests per minute.

```swift
let manifest = try Swiftfall.getManifest(lang: "en", order: .imageupdated)
```

## Sets

```swift
Swiftfall.getSet(code: String)
Swiftfall.getSet(id: String)
Swiftfall.getSet(tcgplayer: Int)
Swiftfall.getSetList()
```

Ex.
```swift
let set = try Swiftfall.getSet(code: "KTK")
print(set)
```
Out.
```
Name: Khans of Tarkir
Code: ktk
Block: Khans of Tarkir
Number of Cards: 293
Release Date: 2014-09-26
Set Type: expansion
```

### Get the Cards in a Set

```swift
let set = try Swiftfall.getSet(code: "KTK")
let cards = try set.getAllCards()   // [Card], every page
let pages = set.getCards()          // [CardList?], one entry per page, in order
```

## Rulings

```swift
Swiftfall.getRulingList(code: String, number: String)
Swiftfall.getRulingList(id: String)
Swiftfall.getRulingList(multiverse: Int)
Swiftfall.getRulingList(mtgo: Int)
Swiftfall.getRulingList(arena: Int)
Swiftfall.getRulingList(for: Card)
```

Ex.
```swift
let rulings = try Swiftfall.getRulingList(code: "ima", number: "65")
print(rulings.data[1])
```

## Symbology

```swift
let symbols = try Swiftfall.getSymbols()
let cost = try Swiftfall.parseMana("2ww")   // cost.cost == "{2}{W}{W}", cost.cmc == 4
```

## Catalogs

Catalog objects are provided by the API as aids for building other Magic software and
understanding possible values for a field on Card objects.

```swift
let catalog = try Swiftfall.getCatalog(.landTypes)          // or getCatalog(catalog: "land-types")
for name in Swiftfall.CatalogName.allCases { ... }
```

Shortcuts are available for every catalog: `cardNames()`, `artistNames()`, `wordBank()`,
`supertypes()`, `cardTypes()`, `artifactTypes()`, `battleTypes()`, `creatureTypes()`,
`enchantmentTypes()`, `landTypes()`, `planeswalkerTypes()`, `spellTypes()`, `powers()`,
`toughnesses()`, `loyalties()`, `watermarks()`, `keywordAbilities()`, `keywordActions()`,
`abilityWords()`, `flavorWords()`.

## Bulk Data

Scryfall's daily exports are the right way to work with large amounts of card data.
They are gzipped [JSON Lines](https://jsonlines.org) files; each line decodes as a `Swiftfall.Card`.

```swift
let bulk = try Swiftfall.getBulkData("default_cards")    // by type or ID
print(bulk.jsonlDownloadUri ?? "", bulk.compressedSize ?? 0)
let all = try Swiftfall.getBulkDataList()
```

## Migrations

```swift
let migrations = try Swiftfall.getMigrations(page: 1)
let migration = try Swiftfall.getMigration(id: "...")
```

# Testing

```
$ swift test
```

* `DecodingTests` and `RequestTests` run offline against saved Scryfall responses in `Tests/SwiftfallTests/Fixtures`.
* `LiveAPITests` call the real API. Set `SWIFTFALL_SKIP_LIVE=1` to skip them.
* `BulkDecodeTests` decodes an entire bulk data file through `Swiftfall.Card`. It only runs when
  `SWIFTFALL_BULK_FILE` points at an uncompressed `.jsonl` bulk file:

```
$ curl -L "<jsonl_download_uri for default_cards>" | gunzip > default-cards.jsonl
$ SWIFTFALL_BULK_FILE=default-cards.jsonl swift test -c release --filter BulkDecodeTests
```

If you are interested in checking out a project using Swiftfall you can checkout:

https://github.com/bmbowdish/Test-Swiftfall
