import XCTest
@testable import ptkw

final class AzureOpenAIClientTests: XCTestCase {
    func testExtractContentPullsInnerJSON() throws {
        let envelope = #"""
        {
          "choices": [
            { "message": { "content": "{\"trivia\":\"hello\"}" } }
          ]
        }
        """#.data(using: .utf8)!
        let inner = try AzureOpenAIClient.extractContent(from: envelope)
        let trivia = try AzureOpenAIClient.parseTrivia(json: inner)
        XCTAssertEqual(trivia, "hello")
    }

    func testExtractContentRejectsEmptyChoices() {
        let envelope = #"{ "choices": [] }"#.data(using: .utf8)!
        XCTAssertThrowsError(try AzureOpenAIClient.extractContent(from: envelope)) { err in
            guard case AzureError.decoding = err else {
                XCTFail("expected .decoding, got \(err)")
                return
            }
        }
    }

    func testParseGlossesReturnsMap() throws {
        let json = #"""
        {
          "glosses": {
            "obrigado": "thanks",
            "pela": "for the",
            "ajuda": "help"
          }
        }
        """#.data(using: .utf8)!
        let glosses = try AzureOpenAIClient.parseGlosses(json: json)
        XCTAssertEqual(glosses["obrigado"], "thanks")
        XCTAssertEqual(glosses["pela"], "for the")
        XCTAssertEqual(glosses["ajuda"], "help")
    }

    func testParseTriviaRejectsMissingField() {
        let json = #"{ "other": "stuff" }"#.data(using: .utf8)!
        XCTAssertThrowsError(try AzureOpenAIClient.parseTrivia(json: json)) { err in
            guard case AzureError.decoding = err else {
                XCTFail("expected .decoding, got \(err)")
                return
            }
        }
    }
}
