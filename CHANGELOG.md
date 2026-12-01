# Changelog

## 2.0.0

Updated for the current Scryfall API.

### Required by Scryfall
* Every request now sends a `User-Agent` (`Swiftfall.userAgent`, defaults to `Swiftfall/2.0`) and an `Accept` header, which Scryfall requires.
* Requests are spaced out to stay under Scryfall's [rate limits](https://scryfall.com/docs/api/rate-limits). After an HTTP 429, all requests wait out the 30-second penalty. Turn this off with `Swiftfall.rateLimitingEnabled = false`.

### New endpoints
* `searchCards(query:unique:order:dir:includeExtras:includeMultilingual:includeVariations:page:)`
* `getCollection(identifiers:)` with `CardIdentifier`, batched automatically in groups of 75
* `getCard(id:)`, `getCard(multiverse:)`, `getCard(mtgo:)`, `getCard(tcgplayer:)`, `getCard(cardmarket:)`
* `getCard(code:number:lang:)` with `String` collector numbers and optional language
* `set:` parameter on `getCard(exact:)` and `getCard(fuzzy:)`; `query:` on `getRandomCard`; `includeExtras:` on `autocomplete`
* `getManifest(lang:order:page:)`
* `getRulingList(id:)`, `getRulingList(multiverse:)`, `getRulingList(mtgo:)`, `getRulingList(arena:)`, `getRulingList(for:)`
* `getSet(id:)`, `getSet(tcgplayer:)`
* `parseMana(_:)`
* `getBulkDataList()`, `getBulkData(_:)`
* `getMigrations(page:)`, `getMigration(id:)`
* Catalogs: `CatalogName` enum plus `artistNames()`, `supertypes()`, `cardTypes()`, `battleTypes()`, `enchantmentTypes()`, `keywordAbilities()`, `keywordActions()`, `abilityWords()`, `flavorWords()`
* Pagination helpers on every list: `getNextPage()` and `getAllPages()`; `ScryfallSet.getAllCards()`
* `async` versions of every function

### Updated models
* `Card`: added all current fields, including `lang`, `collectorNumber`, `colorIdentity`, `keywords`, `finishes`, `games`, `producedMana`, `defense`, `gameChanger`, `pennyRank`, `promoTypes`, `frameEffects`, `securityStamp`, `tcgplayerId`, `cardmarketId`, `arenaId`, `setId`, `releasedAt`, `imageStatus`, `preview`, `relatedUris`, and more.
* `Card.Face`: added `defense`, `colorIndicator`, `artist`, `artistId`, `printedName`/`printedText`/`printedTypeLine`, `watermark`, and the reversible-card fields `cmc`, `layout`, `oracleId`.
* `Card.RelatedCard`: properties are now public; added `component` and `typeLine`.
* `Card.Prices`: added `usdEtched`, `eurFoil`, `eurEtched`.
* `ScryfallSet`: added `id`, `mtgoCode` (the old `mtgo` field had been renamed by Scryfall and always decoded as `nil`), `arenaCode`, `tcgplayerId`, `parentSetCode`, `printedSize`, `nonfoilOnly`.
* `Symbol`: added `svgUri`, `manaValue`, `hybrid`, `phyrexian`, `gathererAlternates`.
* `Ruling`: added `oracleId`.
* New `ManaCost`, `BulkData`, `Migration`, `ManifestEntry`, `CardIdentifier`, `JSONValue`.
* All list types are now `ScryfallList<Element>`, with `totalCards`, `warnings` and `notFound`. The old names remain as type aliases.
* Verified by decoding every card in Scryfall's Default Cards bulk file (120,278 cards).

### Fixes
* Cards with the `reversible_card` layout no longer fail to decode. They have no top-level `oracle_id`, `cmc` or `type_line`.
* Scryfall errors without a `type` field no longer fail to decode. `ScryfallError` is now public and includes `warnings`.
* A network failure no longer hangs the caller forever.
* `ScryfallSet.getCards()` now returns pages in order (it used to return them reversed).
* `autocomplete` and all other query values are properly percent-encoded (`'`, `+`, `&`, `/`, unicode).
* Removed the debug `print(url)` on every request.

### Breaking changes
* Requires Swift 5.5+ and macOS 10.15 / iOS 13 / tvOS 13 / watchOS 6.
* `getCardList()` and `getCardList(page:)` are deprecated and throw `SwiftfallError.endpointRemoved`, because Scryfall removed `/cards`. Use `searchCards`, `getManifest`, or bulk data instead.
* `Card.oracleId`, `Card.multiverseIds` and `Card.purchaseUris` are now optional, matching the API.
* `Card.imageUris` and `Card.Face.imageUris` are now an `ImageUris` struct rather than `[String: String]`. Subscripting by name (`imageUris?["normal"]`, `imageUris?["art_crop"]`) still works.
* Decoding errors are wrapped in `SwiftfallError.decoding`.
* `Card.storySpotlightNumber`/`storySpotlightUri`, `ScryfallSet.mtgo` and `Catalog.totalItems` are deprecated (Scryfall removed or renamed them).
* `Tests/LinuxMain.swift` and `Tests/Info.plist` were removed. Tests live in `Tests/SwiftfallTests`.
