import XCTest
import Foundation
@testable import Swiftfall

/// Decodes every card in a Scryfall bulk data file (JSON Lines) through `Swiftfall.Card`.
///
/// Skipped unless `SWIFTFALL_BULK_FILE` points at an uncompressed `.jsonl` bulk file, e.g.
///     curl -L <jsonl_download_uri of default_cards> | gunzip > default-cards.jsonl
///     SWIFTFALL_BULK_FILE=default-cards.jsonl swift test --filter BulkDecodeTests
final class BulkDecodeTests: XCTestCase {

    func testDecodeEveryCardInBulkFile() throws {
        guard let path = ProcessInfo.processInfo.environment["SWIFTFALL_BULK_FILE"] else {
            throw XCTSkip("Set SWIFTFALL_BULK_FILE to a bulk .jsonl file to run this test.")
        }
        let contents = try String(contentsOfFile: path, encoding: .utf8)
        let decoder = Swiftfall.makeDecoder()
        var decoded = 0
        var failures: [String] = []
        for line in contents.split(separator: "\n") {
            do {
                _ = try decoder.decode(Swiftfall.Card.self, from: Data(line.utf8))
                decoded += 1
            } catch {
                if failures.count < 20 {
                    failures.append("\(line.prefix(120))…\n  \(error)")
                }
            }
        }
        print("Decoded \(decoded) cards")
        XCTAssert(failures.isEmpty, failures.joined(separator: "\n"))
        XCTAssertGreaterThan(decoded, 0)
    }
}
