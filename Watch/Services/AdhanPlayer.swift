import AVFoundation
import SalatCore

/// Plays the bundled adhan. Each recording has its own lead-in silence, so playback starts after it.
@MainActor @Observable
final class AdhanPlayer {
    /// One bundled recording and where in it the call begins and ends.
    struct Track {
        let resource: String
        let start: Double
        let fullEnd: Double
        /// The opening takbir, up to its natural pause.
        let openingEnd: Double
        /// Whether the words are known for each pause (the Fajr recording's are not marked).
        let hasWords: Bool

        /// The standard adhan: about nine seconds of silence first.
        static let standard = Track(resource: "adhan", start: 9.2, fullEnd: 210.5, openingEnd: 27.3, hasWords: true)
        /// The Fajr adhan, with "as-salatu khayrun min an-nawm". About 1.7 s of lead-in; it plays to the end of the file.
        static let fajr = Track(resource: "adhan-fajr", start: 1.7, fullEnd: 242.3, openingEnd: 16.4, hasWords: false)

        static func `for`(_ moment: Moment) -> Track { moment == .fajr ? .fajr : .standard }
    }

    private(set) var track = Track.standard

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

    func start(_ moment: Moment, length choice: AdhanLength, volume: Double, finished: @escaping () -> Void) {
        stop()
        let t = Track.for(moment)
        guard let url = Bundle.main.url(forResource: t.resource, withExtension: "mp3"), let p = try? AVAudioPlayer(contentsOf: url) else { return }
        session()
        track = t
        let end = choice == .full ? t.fullEnd : t.openingEnd
        p.volume = Float(volume)
        p.currentTime = t.start
        p.play()
        player = p
        length = end - t.start
        position = 0
        offset = t.start
        self.finished = finished
        timer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick(end: end) }
        }
    }

    private func tick(end: Double) {
        guard let player else { return }
        offset = player.currentTime
        position = max(0, player.currentTime - track.start)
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
    func words(at second: Double) -> String {
        guard track.hasWords else { return "" }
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
