import XCTest
import UIKit
@testable import ptkw

@MainActor
final class PhotoModeViewModelTests: XCTestCase {
    func testToggleSelectionAddsAndRemoves() throws {
        let (vm, _, _) = try makeViewModel()
        let word = OCRWord(text: "comer", polygon: unitSquare, lineID: 0)
        vm.words = [word]

        vm.toggleSelection(word)
        XCTAssertEqual(vm.selectedWordIDs, [word.id])

        vm.toggleSelection(word)
        XCTAssertTrue(vm.selectedWordIDs.isEmpty)
    }

    func testSelectedPhraseOrdersByLineThenX() throws {
        let (vm, _, _) = try makeViewModel()
        let one = wordAt(text: "uma", x: 0.10, lineID: 0)
        let two = wordAt(text: "vez", x: 0.30, lineID: 0)
        let three = wordAt(text: "havia", x: 0.05, lineID: 1)
        vm.words = [three, two, one] // intentionally jumbled
        vm.selectedWordIDs = [one.id, two.id, three.id]

        XCTAssertEqual(vm.selectedPhrase, "uma vez havia")
    }

    func testSelectLineSelectsAllWordsOnLine() throws {
        let (vm, _, _) = try makeViewModel()
        let a = wordAt(text: "bom", x: 0.1, lineID: 0)
        let b = wordAt(text: "dia", x: 0.3, lineID: 0)
        let c = wordAt(text: "amigos", x: 0.1, lineID: 1)
        vm.words = [a, b, c]

        vm.selectLine(0)
        XCTAssertEqual(vm.selectedWordIDs, [a.id, b.id])
        XCTAssertFalse(vm.selectedWordIDs.contains(c.id))
    }

    func testOpenDetailFromSelectionBuildsSession() throws {
        let (vm, _, _) = try makeViewModel()
        let one = wordAt(text: "olá", x: 0.1, lineID: 0)
        vm.words = [one]
        vm.toggleSelection(one)

        vm.openDetailFromSelection()
        let session = try XCTUnwrap(vm.pendingSession)
        XCTAssertEqual(session.phrase, "olá")
    }

    func testOpenDetailFromEmptySelectionIsNoOp() throws {
        let (vm, _, _) = try makeViewModel()
        vm.openDetailFromSelection()
        XCTAssertNil(vm.pendingSession)
    }

    private func wordAt(text: String, x: CGFloat, lineID: Int) -> OCRWord {
        OCRWord(
            text: text,
            polygon: [
                CGPoint(x: x, y: 0), CGPoint(x: x + 0.05, y: 0),
                CGPoint(x: x + 0.05, y: 0.1), CGPoint(x: x, y: 0.1)
            ],
            lineID: lineID
        )
    }

    private var unitSquare: [CGPoint] {
        [CGPoint(x: 0, y: 0), CGPoint(x: 1, y: 0),
         CGPoint(x: 1, y: 1), CGPoint(x: 0, y: 1)]
    }

    private func makeViewModel() throws -> (PhotoModeViewModel, StubSpeechClient, StubTranslatorClient) {
        let speech = StubSpeechClient()
        let translator = StubTranslatorClient()
        let assist = StubAssistClient()
        let vision = StubVisionClient()
        let audio = AudioPlayer()
        let store = try HistoryStore(inMemory: true)
        let name = "ptkwTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        let prefs = LanguagePreferences(defaults: defaults)
        prefs.targets = [.pt, .ru, .en]

        let vm = PhotoModeViewModel(
            speech: speech, vision: vision, translator: translator,
            assist: assist, audio: audio, store: store, prefs: prefs
        )
        return (vm, speech, translator)
    }
}

final class StubVisionClient: VisionClient, @unchecked Sendable {
    var readCount = 0
    func read(image: UIImage) async throws -> OCRResult {
        readCount += 1
        return OCRResult(words: [], imageSize: image.size)
    }
}
