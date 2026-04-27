import XCTest
@testable import ptkw

final class AzureVisionClientTests: XCTestCase {
    func testParsesFixtureIntoWordsWithNormalizedPolygons() throws {
        let data = try fixture("vision_read_sample")
        let result = try AzureVisionClient.parse(body: data, imageSize: CGSize(width: 1000, height: 500))

        XCTAssertEqual(result.words.count, 4)
        XCTAssertEqual(result.words.map(\.text), ["Obrigado", "amigo", "bom", "dia"])

        // First word: (100,50)..(300,100) normalized against 1000x500 → (0.1,0.1)..(0.3,0.2)
        let first = result.words[0].polygon
        XCTAssertEqual(first[0].x, 0.1, accuracy: 1e-6)
        XCTAssertEqual(first[0].y, 0.1, accuracy: 1e-6)
        XCTAssertEqual(first[2].x, 0.3, accuracy: 1e-6)
        XCTAssertEqual(first[2].y, 0.2, accuracy: 1e-6)
    }

    func testAssignsLineIDsPerLine() throws {
        let data = try fixture("vision_read_sample")
        let result = try AzureVisionClient.parse(body: data, imageSize: CGSize(width: 1000, height: 500))

        XCTAssertEqual(result.words[0].lineID, 0) // "Obrigado"
        XCTAssertEqual(result.words[1].lineID, 0) // "amigo"
        XCTAssertEqual(result.words[2].lineID, 1) // "bom"
        XCTAssertEqual(result.words[3].lineID, 1) // "dia"
    }

    func testZeroSizedImageThrows() throws {
        let data = try fixture("vision_read_sample")
        XCTAssertThrowsError(try AzureVisionClient.parse(body: data, imageSize: .zero))
    }

    private func fixture(_ name: String) throws -> Data {
        let url = Bundle(for: Self.self).url(forResource: name, withExtension: "json")
        return try Data(contentsOf: try XCTUnwrap(url))
    }
}
