import AVFoundation


/// The purr and the munch. Quiet, mixed with whatever else is playing, and silent when the phone's ringer is off
/// (the ambient sound category), like a game's sound effects. Turned off with the Purring setting.
@MainActor
enum CatSounds {
    private static var players: [String: AVAudioPlayer] = [:]
    private static var configured = false

    static func purr(loop: Bool = false) { play("purr", volume: 0.7, loops: loop ? -1 : 0) }
    static func stopPurr() { players["purr"]?.stop() }
    static func crunch() { play("crunch", volume: 0.6) }

    private static func play(_ name: String, volume: Float, loops: Int = 0) {
        if !configured {
            configured = true
            try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        }
        let player: AVAudioPlayer
        if let existing = players[name] {
            player = existing
        } else {
            guard let url = Bundle.main.url(forResource: name, withExtension: "wav"),
                  let made = try? AVAudioPlayer(contentsOf: url) else {
                Log.app.error("Missing sound \(name, privacy: .public)")
                return
            }
            made.prepareToPlay()
            players[name] = made
            player = made
        }
        player.volume = volume
        player.numberOfLoops = loops
        if !player.isPlaying { player.currentTime = 0; player.play() }
    }
}
