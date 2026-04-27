import Foundation

enum SSMLBuilder {
    static func build(text: String, voice: VoiceOption, rate: Double) -> String {
        let escaped = escape(text)
        let ratePercent = Int((rate - 1.0) * 100)
        let rateAttr = ratePercent >= 0 ? "+\(ratePercent)%" : "\(ratePercent)%"
        return """
        <speak version="1.0" xmlns="http://www.w3.org/2001/10/synthesis" xml:lang="\(voice.locale.rawValue)">
          <voice name="\(voice.voiceName)">
            <prosody rate="\(rateAttr)">\(escaped)</prosody>
          </voice>
        </speak>
        """
    }

    static func escape(_ text: String) -> String {
        text
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&apos;")
    }
}
