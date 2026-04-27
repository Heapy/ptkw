import AVFoundation
import Foundation

@MainActor
final class AudioPlayer {
    private var player: AVAudioPlayer?

    func play(_ data: Data, rate: Float = 1.0) throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playback, mode: .spokenAudio, options: [])
        try session.setActive(true, options: [])

        let player = try AVAudioPlayer(data: data)
        player.enableRate = true
        player.rate = rate
        player.prepareToPlay()
        player.play()
        self.player = player
    }

    func stop() {
        player?.stop()
        player = nil
    }
}
