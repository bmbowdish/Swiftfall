import Foundation

extension Swiftfall {

    /// A Magic: The Gathering card.
    /// https://scryfall.com/docs/api/cards
    public struct Card: Codable, CustomStringConvertible {

        // MARK: Nested types

        /// A card closely related to this one (a token it makes, a meld part, etc).
        public struct RelatedCard: Codable, CustomStringConvertible {
            /// An unique ID for this card in Scryfall’s database.
            public let id: String
            /// A content type for this object, always `related_card`.
            public let object: String?
            /// The role this card plays in the relationship: `token`, `meld_part`, `meld_result`, or `combo_piece`.
            public let component: String?
            /// The name of this particular related card.
            public let name: String
            /// The type line of this card.
            public let typeLine: String?
            /// A URI where you can retrieve a full object describing this card on Scryfall’s API.
            public let uri: String

            public var description: String {
                return "Name: \(name)\nURI: \(uri)"
            }
        }

        /// One face of a multiface card.
        public struct Face: Codable, CustomStringConvertible {
            public let object: String?
            public let name: String?
            public let manaCost: String?
            public let typeLine: String?
            public let oracleText: String?
            public let colors: [String]?
            public let colorIndicator: [String]?
            public let power: String?
            public let toughness: String?
            public let loyalty: String?
            public let defense: String?
            public let flavorText: String?
            public let flavorName: String?
            public let artist: String?
            public let artistId: String?
            public let illustrationId: String?
            public let imageUris: ImageUris?
            public let watermark: String?
            public let printedName: String?
            public let printedText: String?
            public let printedTypeLine: String?
            /// Only present on faces of reversible cards.
            public let cmc: Double?
            /// Only present on faces of reversible cards.
            public let layout: String?
            /// Only present on faces of reversible cards.
            public let oracleId: String?

            public var description: String {
                var text = ""
                if let name = name {
                    text += "Name: \(name)\n"
                }
                if let manaCost = manaCost {
                    text += "Cost: \(manaCost)\n"
                }
                if let typeLine = typeLine {
                    text += "Type Line: \(typeLine)\n"
                }
                if let oracleText = oracleText {
                    text += "Oracle Text:\n\(oracleText)\n"
                }
                if let power = power, let toughness = toughness {
                    text += "Power: \(power)\nToughness: \(toughness)\n"
                }
                if let loyalty = loyalty {
                    text += "Loyalty: \(loyalty)\n"
                }
                if let defense = defense {
                    text += "Defense: \(defense)\n"
                }
                return text
            }
        }

        /// Daily price information, as strings. Any value may be `nil`.
        public struct Prices: Codable, CustomStringConvertible {
            public let usd: String?
            public let usdFoil: String?
            public let usdEtched: String?
            public let eur: String?
            public let eurFoil: String?
            public let eurEtched: String?
            public let tix: String?

            public var description: String {
                let pairs: [(String, String?)] = [
                    ("usd", usd), ("usdFoil", usdFoil), ("usdEtched", usdEtched),
                    ("eur", eur), ("eurFoil", eurFoil), ("eurEtched", eurEtched),
                    ("tix", tix),
                ]
                return pairs.compactMap { key, value in value.map { "\(key): \($0)" } }.joined(separator: "\n")
            }
        }

        /// URIs to card imagery. https://scryfall.com/docs/api/images
        public struct ImageUris: Codable {
            public let small: String?
            public let normal: String?
            public let large: String?
            public let png: String?
            public let artCrop: String?
            public let borderCrop: String?
            // Additional sizes Scryfall now returns alongside the documented ones.
            public let thumb: String?
            public let grid: String?
            public let display: String?
            public let crop: String?
            public let art: String?
            public let jpeg: String?

            /// Look up an image URI by its Scryfall name, e.g. `"normal"` or `"art_crop"`.
            public subscript(key: String) -> String? {
                switch key {
                case "small": return small
                case "normal": return normal
                case "large": return large
                case "png": return png
                case "art_crop", "artCrop": return artCrop
                case "border_crop", "borderCrop": return borderCrop
                case "thumb": return thumb
                case "grid": return grid
                case "display": return display
                case "crop": return crop
                case "art": return art
                case "jpeg": return jpeg
                default: return nil
                }
            }
        }

        /// Links to this card on other Magic resources.
        public struct RelatedUris: Codable {
            public let gatherer: String?
            public let tcgplayerInfiniteArticles: String?
            public let tcgplayerInfiniteDecks: String?
            public let edhrec: String?
        }

        /// Information about where this card was previewed.
        public struct Preview: Codable {
            public let previewedAt: String?
            public let sourceUri: String?
            public let source: String?
        }

        // MARK: Core fields

        /// A content type for this object, always `card`.
        public let object: String?
        /// A unique ID for this card in Scryfall’s database.
        public let id: String
        /// A unique ID for this card’s oracle identity. `nil` for `reversible_card` layouts, where it is on each face instead.
        public let oracleId: String?
        /// This card’s Arena ID, if any.
        public let arenaId: Int?
        /// A language code for this printing.
        public let lang: String
        /// This card’s multiverse IDs on Gatherer, if any.
        public let multiverseIds: [Int]?
        /// This card’s Resource ID on Gatherer, if any.
        public let resourceId: String?
        /// This card’s Magic Online ID, if any.
        public let mtgoId: Int?
        /// This card’s foil Magic Online ID, if any.
        public let mtgoFoilId: Int?
        /// This card’s ID on TCGplayer’s API (productId).
        public let tcgplayerId: Int?
        /// This card’s ID on TCGplayer’s API for its etched version, if that is a separate product.
        public let tcgplayerEtchedId: Int?
        /// This card’s ID on Cardmarket’s API (idProduct).
        public let cardmarketId: Int?
        /// A code for this card’s layout. https://scryfall.com/docs/api/layouts
        public let layout: String
        /// A link to where you can begin paginating all re/prints for this card on Scryfall’s API.
        public let printsSearchUri: String
        /// A link to this card’s rulings list on Scryfall’s API.
        public let rulingsUri: String
        /// A link to this card’s permapage on Scryfall’s website.
        public let scryfallUri: String
        /// A link to this card object on Scryfall’s API.
        public let uri: String?

        // MARK: Gameplay fields

        /// Related cards (tokens, meld parts, combo pieces), if any.
        public let allParts: [RelatedCard]?
        /// The faces of this card, if it is multifaced.
        public let cardFaces: [Face]?
        /// The card’s mana value. Absent for reversible cards.
        public let cmc: Double?
        /// This card’s color identity.
        public let colorIdentity: [String]
        /// The colors in this card’s color indicator, if any.
        public let colorIndicator: [String]?
        /// This card’s colors. For multiface cards these may be on the faces instead.
        public let colors: [String]?
        /// This card’s defense, if any (battles).
        public let defense: String?
        /// This card’s overall rank/popularity on EDHREC.
        public let edhrecRank: Int?
        /// True if this card is on the Commander Game Changer list.
        public let gameChanger: Bool?
        /// This card’s hand modifier, if it is a Vanguard card.
        public let handModifier: String?
        /// Keywords this card uses, such as `Flying`.
        public let keywords: [String]
        /// Legality per format: `legal`, `not_legal`, `restricted`, or `banned`.
        public let legalities: [String: String]
        /// This card’s life modifier, if it is a Vanguard card.
        public let lifeModifier: String?
        /// This card’s loyalty, if any.
        public let loyalty: String?
        /// The mana cost for this card. Multiface cards report this on their faces.
        public let manaCost: String?
        /// The name of this card. Multiface names are joined with ` // `.
        public let name: String?
        /// The Oracle text for this card, if any.
        public let oracleText: String?
        /// This card’s rank/popularity on Penny Dreadful.
        public let pennyRank: Int?
        /// This card’s power, if any.
        public let power: String?
        /// Colors of mana this card could produce.
        public let producedMana: [String]?
        /// True if this card is on the Reserved List.
        public let reserved: Bool
        /// This card’s toughness, if any.
        public let toughness: String?
        /// The type line of this card. Absent for reversible cards.
        public let typeLine: String?

        // MARK: Print fields

        /// The illustrator of this card.
        public let artist: String?
        /// The IDs of the artists that illustrated this card.
        public let artistIds: [String]?
        /// The lit Unfinity attraction lights on this card, if any.
        public let attractionLights: [Int]?
        /// Whether this card is found in boosters.
        public let booster: Bool
        /// This card’s border color: `black`, `white`, `borderless`, `yellow`, `silver`, or `gold`.
        public let borderColor: String
        /// The Scryfall ID for the card back design on this card.
        public let cardBackId: String?
        /// This card’s collector number (may contain non-digits).
        public let collectorNumber: String
        /// True if you should consider avoiding use of this print downstream.
        public let contentWarning: Bool?
        /// True if this card was only released in a video game.
        public let digital: Bool
        /// Finishes this card comes in: `foil`, `nonfoil`, `etched`.
        public let finishes: [String]
        /// The just-for-fun name printed on the card, if any.
        public let flavorName: String?
        /// The flavor text, if any.
        public let flavorText: String?
        /// This card’s frame effects, if any.
        public let frameEffects: [String]?
        /// This card’s frame layout.
        public let frame: String
        /// True if this card’s artwork is larger than normal.
        public let fullArt: Bool
        /// Games this print is available in: `paper`, `arena`, `mtgo`, `astral`, `sega`.
        public let games: [String]
        /// True if this card’s imagery is high resolution.
        public let highresImage: Bool
        /// A unique identifier for the artwork that remains consistent across reprints.
        public let illustrationId: String?
        /// The state of this card’s image: `missing`, `placeholder`, `lowres`, or `highres_scan`.
        public let imageStatus: String
        /// When this card’s image was last updated.
        public let imageUpdatedAt: String?
        /// URIs to this card’s imagery. Double-faced cards have these on their faces instead.
        public let imageUris: ImageUris?
        /// True if this card is oversized.
        public let oversized: Bool
        /// Daily price information.
        public let prices: Prices?
        /// The localized name printed on this card, if any.
        public let printedName: String?
        /// The localized text printed on this card, if any.
        public let printedText: String?
        /// The localized type line printed on this card, if any.
        public let printedTypeLine: String?
        /// True if this card is a promotional print.
        public let promo: Bool
        /// Categories of promo this card falls into.
        public let promoTypes: [String]?
        /// URIs to this card’s listing on major marketplaces. Omitted if unpurchaseable.
        public let purchaseUris: [String: String]?
        /// This card’s rarity: `common`, `uncommon`, `rare`, `special`, `mythic`, or `bonus`.
        public let rarity: String
        /// URIs to this card on other Magic resources.
        public let relatedUris: RelatedUris?
        /// The date this card was first released.
        public let releasedAt: String
        /// True if this card is a reprint.
        public let reprint: Bool
        /// A link to this card’s set on Scryfall’s website.
        public let scryfallSetUri: String
        /// This card’s full set name.
        public let setName: String
        /// A link to paginate this card’s set on the Scryfall API.
        public let setSearchUri: String
        /// The type of set this printing is in.
        public let setType: String
        /// A link to this card’s set object on Scryfall’s API.
        public let setUri: String
        /// This card’s set code.
        public let set: String
        /// This card’s Set object UUID.
        public let setId: String
        /// True if this card is a Story Spotlight.
        public let storySpotlight: Bool
        /// True if the card is printed without text.
        public let textless: Bool
        /// Whether this card is a variation of another printing.
        public let variation: Bool
        /// The printing ID of the printing this card is a variation of.
        public let variationOf: String?
        /// The security stamp on this card, if any.
        public let securityStamp: String?
        /// This card’s watermark, if any.
        public let watermark: String?
        /// Preview information, if any.
        public let preview: Preview?

        // MARK: Removed fields (kept for source compatibility)

        @available(*, deprecated, message: "Removed from the Scryfall API; use storySpotlight.")
        public var storySpotlightNumber: Int? { return nil }

        @available(*, deprecated, message: "Removed from the Scryfall API; use storySpotlight.")
        public var storySpotlightUri: String? { return nil }

        // MARK: Description

        public var description: String {
            // if the card has multiple faces, print them
            if let faces = cardFaces {
                return faces.map { $0.description + "\n" }.joined()
            }
            var text = ""
            if let name = name {
                text += "Name: \(name)\n"
            }
            if let manaCost = manaCost {
                text += "Cost: \(manaCost)\n"
            }
            if let typeLine = typeLine {
                text += "Type Line: \(typeLine)\n"
            }
            if let oracleText = oracleText {
                text += "Oracle Text:\n\(oracleText)\n"
            }
            if let power = power, let toughness = toughness {
                text += "Power: \(power)\nToughness: \(toughness)\n"
            }
            if let loyalty = loyalty {
                text += "Loyalty: \(loyalty)\n"
            }
            if let defense = defense {
                text += "Defense: \(defense)\n"
            }
            return text
        }
    }

    /// Identifies a card for `getCollection(identifiers:)`.
    /// https://scryfall.com/docs/api/cards/collection
    public struct CardIdentifier: Codable, Equatable {
        public var id: String?
        public var mtgoId: Int?
        public var multiverseId: Int?
        public var oracleId: String?
        public var illustrationId: String?
        public var name: String?
        public var set: String?
        public var collectorNumber: String?

        public init(id: String? = nil, mtgoId: Int? = nil, multiverseId: Int? = nil,
                    oracleId: String? = nil, illustrationId: String? = nil,
                    name: String? = nil, set: String? = nil, collectorNumber: String? = nil) {
            self.id = id
            self.mtgoId = mtgoId
            self.multiverseId = multiverseId
            self.oracleId = oracleId
            self.illustrationId = illustrationId
            self.name = name
            self.set = set
            self.collectorNumber = collectorNumber
        }

        public static func id(_ id: String) -> CardIdentifier { return CardIdentifier(id: id) }
        public static func mtgoId(_ id: Int) -> CardIdentifier { return CardIdentifier(mtgoId: id) }
        public static func multiverseId(_ id: Int) -> CardIdentifier { return CardIdentifier(multiverseId: id) }
        public static func oracleId(_ id: String) -> CardIdentifier { return CardIdentifier(oracleId: id) }
        public static func illustrationId(_ id: String) -> CardIdentifier { return CardIdentifier(illustrationId: id) }
        public static func name(_ name: String, set: String? = nil) -> CardIdentifier { return CardIdentifier(name: name, set: set) }
        public static func collectorNumber(_ number: String, set: String) -> CardIdentifier {
            return CardIdentifier(set: set, collectorNumber: number)
        }
    }

    /// One entry in the card manifest. https://scryfall.com/docs/api/cards/manifest
    public struct ManifestEntry: Codable {
        public let id: String
        public let oracleId: String?
        public let name: String
        public let setCode: String
        public let collectorNumber: String
        public let lang: String
        public let createdAt: String?
        public let dataUpdatedAt: String?
        public let imageUpdatedAt: String?
    }
}
