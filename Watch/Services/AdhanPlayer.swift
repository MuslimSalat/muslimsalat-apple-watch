import AVFoundation
import SalatCore

/// Plays the bundled adhan. The file opens with about nine seconds of silence, so playback starts after it.
@MainActor @Observable
final class AdhanPlayer {
    static let start = 9.2
    static let fullEnd = 210.5
    /// The opening takbir, up to its natural pause.
    static let openingEnd = 27.3

    private(set) var position = 0.0
    private(set) var length = 0.0
    private(set) var offset = 0.0

    private var player: AVAudioPlayer?
    private var chimePlayer: AVAudioPlayer?
    private var timer: Timer?
    private var finished: (() -> Void)?

    private func session() {
        let s = AVAudioSession.sharedInstance()
        try? s.setCategory(.playback, mode: .default)
        try? s.setActive(true)
    }

    func start(length choice: AdhanLength, volume: Double, finished: @escaping () -> Void) {
        stop()
        guard let url = Bundle.main.url(forResource: "adhan", withExtension: "mp3"), let p = try? AVAudioPlayer(contentsOf: url) else { return }
        session()
        let end = choice == .full ? Self.fullEnd : Self.openingEnd
        p.volume = Float(volume)
        p.currentTime = Self.start
        p.play()
        player = p
        length = end - Self.start
        position = 0
        offset = Self.start
        self.finished = finished
        timer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick(end: end) }
        }
    }

    private func tick(end: Double) {
        guard let player else { return }
        offset = player.currentTime
        position = max(0, player.currentTime - Self.start)
        if player.currentTime >= end || (!player.isPlaying && position > 1) {
            let done = finished
            stop()
            done?()
        }
    }

    func setVolume(_ v: Double) { player?.volume = Float(v) }

    func stop() {
        timer?.invalidate()
        timer = nil
        player?.stop()
        player = nil
        finished = nil
    }

    func chime() {
        guard let url = Bundle.main.url(forResource: "chime", withExtension: "caf") else { return }
        session()
        chimePlayer = try? AVAudioPlayer(contentsOf: url)
        chimePlayer?.play()
    }

    /// The words being called at this point of the recording, from the pauses in the file.
    static func words(at second: Double) -> String {
        let marks: [(Double, String)] = [
            (0, "اللَّهُ أَكْبَرُ اللَّهُ أَكْبَرُ"),
            (46.9, "أَشْهَدُ أَنْ لَا إِلَٰهَ إِلَّا اللَّهُ"),
            (82.3, "أَشْهَدُ أَنَّ مُحَمَّدًا رَسُولُ اللَّهِ"),
            (114.2, "حَيَّ عَلَى الصَّلَاةِ"),
            (145.5, "حَيَّ عَلَى الْفَلَاحِ"),
            (174.3, "اللَّهُ أَكْبَرُ اللَّهُ أَكْبَرُ"),
            (190.3, "لَا إِلَٰهَ إِلَّا اللَّهُ"),
        ]
        return marks.last { $0.0 <= second }?.1 ?? marks[0].1
    }
}
