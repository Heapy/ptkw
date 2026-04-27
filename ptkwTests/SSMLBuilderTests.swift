import XCTest
@testable import ptkw

final class SSMLBuilderTests: XCTestCase {
    func testEscapesXmlSpecialCharacters() {
        let escaped = SSMLBuilder.escape("A & B < C > D \"E\" 'F'")
        XCTAssertEqual(escaped, "A &amp; B &lt; C &gt; D &quot;E&quot; &apos;F&apos;")
    }

    func testSSMLContainsVoiceAndProsody() {
        let voice = VoiceOption.default(for: .ptPT)
        let ssml = SSMLBuilder.build(text: "olá", voice: voice, rate: 1.0)
        XCTAssertTrue(ssml.contains("xml:lang=\"pt-PT\""))
        XCTAssertTrue(ssml.contains("name=\"pt-PT-RaquelNeural\""))
        XCTAssertTrue(ssml.contains("rate=\"+0%\""))
        XCTAssertTrue(ssml.contains(">olá<"))
    }

    func testSSMLRateEncoding() {
        let voice = VoiceOption.default(for: .ptBR)
        let slow = SSMLBuilder.build(text: "x", voice: voice, rate: 0.75)
        XCTAssertTrue(slow.contains("rate=\"-25%\""))
        let fast = SSMLBuilder.build(text: "x", voice: voice, rate: 1.25)
        XCTAssertTrue(fast.contains("rate=\"+25%\""))
    }

    func testSSMLEscapesTextBody() {
        let voice = VoiceOption.default(for: .ptPT)
        let ssml = SSMLBuilder.build(text: "A&B", voice: voice, rate: 1.0)
        XCTAssertTrue(ssml.contains("A&amp;B"))
        XCTAssertFalse(ssml.contains("A&B<"))
    }
}
