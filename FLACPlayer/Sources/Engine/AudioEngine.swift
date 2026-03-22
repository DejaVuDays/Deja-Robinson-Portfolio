import AVFoundation
import MediaPlayer
import Combine

// MARK: - Repeat Mode

enum RepeatMode: String, CaseIterable {
    case off, one, all

    var next: RepeatMode {
        switch self {
        case .off: return .all
        case .all: return .one
        case .one: return .off
        }
    }

    var systemImageName: String {
        switch self {
        case .off: return "repeat"
        case .one: return "repeat.1"
        case .all: return "repeat"
        }
    }
}

// MARK: - AudioEngine

/// Central playback engine. Wraps AVAudioPlayer, manages a playlist,
/// exposes playback state as @Published properties, and hooks into
/// MPNowPlayingInfoCenter + MPRemoteCommandCenter for lock-screen / AirPods control.
final class AudioEngine: NSObject, ObservableObject {
    static let shared = AudioEngine()

    // MARK: Published State
    @Published var currentTrack: Track?
    @Published var isPlaying = false
    @Published var currentTime: TimeInterval = 0
    @Published var duration: TimeInterval = 0
    @Published var shuffleEnabled = false
    @Published var repeatMode: RepeatMode = .off
    @Published var volume: Float = 0.8 {
        didSet { player?.volume = volume }
    }

    // MARK: Private
    private var player: AVAudioPlayer?
    private var progressTimer: Timer?
    private(set) var playlist: [Track] = []
    private var originalPlaylist: [Track] = []   // used when shuffle is on
    private(set) var currentIndex: Int = 0

    private override init() {
        super.init()
        configureAudioSession()
        configureRemoteCommandCenter()
    }

    // MARK: - Public API

    /// Load a playlist and start playing the given track.
    func load(track: Track, in playlist: [Track]) {
        originalPlaylist = playlist
        if shuffleEnabled {
            self.playlist = playlist.shuffled()
        } else {
            self.playlist = playlist
        }
        currentIndex = self.playlist.firstIndex(of: track) ?? 0
        startPlayback(at: currentIndex)
    }

    func togglePlayPause() {
        isPlaying ? pause() : play()
    }

    func play() {
        guard player != nil else { return }
        player?.play()
        isPlaying = true
        startProgressTimer()
        updateNowPlayingInfo()
    }

    func pause() {
        player?.pause()
        isPlaying = false
        progressTimer?.invalidate()
        updateNowPlayingInfo()
    }

    func skipForward() {
        let next: Int
        if shuffleEnabled && repeatMode != .one {
            next = Int.random(in: 0 ..< max(1, playlist.count))
        } else {
            next = (currentIndex + 1) % max(1, playlist.count)
        }
        startPlayback(at: next)
    }

    func skipBackward() {
        if currentTime > 3 {
            seek(to: 0)
        } else {
            let prev = max(0, currentIndex - 1)
            startPlayback(at: prev)
        }
    }

    func seek(to time: TimeInterval) {
        let clamped = max(0, min(time, duration))
        player?.currentTime = clamped
        currentTime = clamped
        updateNowPlayingInfo()
    }

    func toggleShuffle() {
        shuffleEnabled.toggle()
        if shuffleEnabled {
            let current = playlist[safe: currentIndex]
            playlist = originalPlaylist.shuffled()
            if let current, let newIndex = playlist.firstIndex(of: current) {
                currentIndex = newIndex
            }
        } else {
            let current = playlist[safe: currentIndex]
            playlist = originalPlaylist
            if let current, let newIndex = playlist.firstIndex(of: current) {
                currentIndex = newIndex
            }
        }
    }

    func cycleRepeat() {
        repeatMode = repeatMode.next
    }

    // MARK: - Internal

    private func startPlayback(at index: Int) {
        guard !playlist.isEmpty else { return }
        currentIndex = index % playlist.count
        let track = playlist[currentIndex]
        currentTrack = track

        progressTimer?.invalidate()
        player?.stop()

        let accessing = track.url.startAccessingSecurityScopedResource()
        do {
            player = try AVAudioPlayer(contentsOf: track.url)
            player?.delegate = self
            player?.volume = volume
            player?.prepareToPlay()
            duration = player?.duration ?? 0
            currentTime = 0
            play()
        } catch {
            print("[AudioEngine] Failed to load \(track.url.lastPathComponent): \(error)")
        }
        if accessing { track.url.stopAccessingSecurityScopedResource() }
        updateNowPlayingInfo()
    }

    private func startProgressTimer() {
        progressTimer?.invalidate()
        progressTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            guard let self, let player = self.player else { return }
            self.currentTime = player.currentTime
        }
    }

    // MARK: - Audio Session

    private func configureAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [])
            try session.setActive(true)
        } catch {
            print("[AudioEngine] AVAudioSession error: \(error)")
        }
    }

    // MARK: - Lock Screen / Remote Controls

    private func configureRemoteCommandCenter() {
        let center = MPRemoteCommandCenter.shared()

        center.playCommand.addTarget { [weak self] _ in
            self?.play(); return .success
        }
        center.pauseCommand.addTarget { [weak self] _ in
            self?.pause(); return .success
        }
        center.togglePlayPauseCommand.addTarget { [weak self] _ in
            self?.togglePlayPause(); return .success
        }
        center.nextTrackCommand.addTarget { [weak self] _ in
            self?.skipForward(); return .success
        }
        center.previousTrackCommand.addTarget { [weak self] _ in
            self?.skipBackward(); return .success
        }
        center.changePlaybackPositionCommand.isEnabled = true
        center.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let e = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
            self?.seek(to: e.positionTime)
            return .success
        }
    }

    private func updateNowPlayingInfo() {
        guard let track = currentTrack else {
            MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
            return
        }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle:            track.title,
            MPMediaItemPropertyArtist:           track.artist,
            MPMediaItemPropertyAlbumTitle:       track.album,
            MPMediaItemPropertyPlaybackDuration: duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: currentTime,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0,
        ]
        if let image = track.artwork {
            info[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }
}

// MARK: - AVAudioPlayerDelegate

extension AudioEngine: AVAudioPlayerDelegate {
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        guard flag else { return }
        switch repeatMode {
        case .one:
            startPlayback(at: currentIndex)
        case .all:
            skipForward()
        case .off:
            if currentIndex < playlist.count - 1 {
                skipForward()
            } else {
                isPlaying = false
                currentTime = 0
                progressTimer?.invalidate()
                updateNowPlayingInfo()
            }
        }
    }
}

// MARK: - Helpers

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
