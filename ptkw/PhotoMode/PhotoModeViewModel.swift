import Foundation
import Observation
import UIKit

@MainActor
@Observable
final class PhotoModeViewModel {
    var image: UIImage?
    var words: [OCRWord] = []
    var imageSize: CGSize = .zero
    var selectedWordIDs: Set<OCRWord.ID> = []
    var pendingSession: PhraseSession?
    var error: String?
    var isAnalyzing = false

    private let speech: SpeechClient
    private let vision: VisionClient
    private let translator: TranslatorClient
    private let assist: AssistClient
    private let audio: AudioPlayer
    private let store: HistoryStore
    var prefs: LanguagePreferences

    init(speech: SpeechClient,
         vision: VisionClient,
         translator: TranslatorClient,
         assist: AssistClient,
         audio: AudioPlayer,
         store: HistoryStore,
         prefs: LanguagePreferences) {
        self.speech = speech
        self.vision = vision
        self.translator = translator
        self.assist = assist
        self.audio = audio
        self.store = store
        self.prefs = prefs
    }

    var selectedPhrase: String {
        let chosen = words.filter { selectedWordIDs.contains($0.id) }
        let sorted = chosen.sorted { lhs, rhs in
            if lhs.lineID != rhs.lineID { return lhs.lineID < rhs.lineID }
            let lx = lhs.polygon.first?.x ?? 0
            let rx = rhs.polygon.first?.x ?? 0
            return lx < rx
        }
        return sorted.map(\.text).joined(separator: " ")
    }

    func setImage(_ img: UIImage) async {
        let normalized = img.normalizedOrientation()
        image = normalized
        words = []
        selectedWordIDs = []
        error = nil
        imageSize = normalized.size

        isAnalyzing = true
        defer { isAnalyzing = false }

        do {
            let result = try await vision.read(image: normalized)
            words = result.words
            imageSize = result.imageSize
            if words.isEmpty { error = AzureError.ocrEmpty.errorDescription }
        } catch {
            self.error = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    func toggleSelection(_ word: OCRWord) {
        if selectedWordIDs.contains(word.id) {
            selectedWordIDs.remove(word.id)
        } else {
            selectedWordIDs.insert(word.id)
        }
    }

    func setSelection(_ ids: Set<OCRWord.ID>) {
        selectedWordIDs = ids
    }

    func selectLine(_ lineID: Int) {
        let ids = words.filter { $0.lineID == lineID }.map(\.id)
        selectedWordIDs = Set(ids)
    }

    func clearSelection() {
        selectedWordIDs = []
    }

    func openDetailFromSelection() {
        let phrase = selectedPhrase
        guard !phrase.isEmpty else { return }
        pendingSession = makeSession(phrase: phrase)
    }

    func makeSession(phrase: String) -> PhraseSession {
        PhraseSession(
            phrase: phrase,
            locale: prefs.portugueseLocale,
            voiceName: prefs.currentVoice.voiceName,
            rate: 1.0,
            source: .ocr,
            speech: speech,
            translator: translator,
            assist: assist,
            audio: audio,
            store: store,
            prefs: prefs
        )
    }
}
