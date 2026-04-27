import XCTest
@testable import ptkw

final class AzureTranslatorClientTests: XCTestCase {
    func testParsesMultiTargetTranslate() throws {
        let data = try fixture("translate_multi")
        let response = HTTPURLResponse(url: URL(string: "https://x")!,
                                       statusCode: 200, httpVersion: nil, headerFields: nil)!
        let parsed = try AzureTranslatorClient.parseTranslate(body: data, response: response)
        XCTAssertEqual(parsed[.ru], "спасибо")
        XCTAssertEqual(parsed[.en], "thanks")
    }

    func testHttpErrorIsPropagated() throws {
        let response = HTTPURLResponse(url: URL(string: "https://x")!,
                                       statusCode: 401, httpVersion: nil, headerFields: nil)!
        let body = Data("unauthorized".utf8)
        XCTAssertThrowsError(try AzureTranslatorClient.parseTranslate(body: body, response: response)) { err in
            guard case AzureError.http(let status, _) = err else { return XCTFail() }
            XCTAssertEqual(status, 401)
        }
    }

    func testDictionaryLookupSortsAndTruncates() throws {
        let data = try fixture("dictionary_lookup")
        let response = HTTPURLResponse(url: URL(string: "https://x")!,
                                       statusCode: 200, httpVersion: nil, headerFields: nil)!
        let entries = try AzureTranslatorClient.parseDictionaryLookup(
            body: data, response: response, target: .en
        )
        XCTAssertEqual(entries.count, 5)
        XCTAssertEqual(entries.map(\.normalizedTarget), ["to eat", "eat", "dine", "consume", "feed"])
        XCTAssertEqual(entries[0].target, .en)
        XCTAssertEqual(entries[0].partOfSpeech, "VERB")
        XCTAssertEqual(entries[0].confidence, 0.85, accuracy: 1e-9)
    }

    private func fixture(_ name: String) throws -> Data {
        let url = Bundle(for: Self.self).url(forResource: name, withExtension: "json")
        return try Data(contentsOf: try XCTUnwrap(url))
    }
}
