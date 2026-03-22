# FLACPlayer — iPod Classic for iOS

A high-fidelity iOS audio player for FLAC and lossless audio files, styled after the iPod Classic.

## Features

- **FLAC Playback** — Native lossless FLAC support via AVFoundation (iOS 11+), zero transcoding
- **iPod Classic UI** — Full iPod shell with click wheel, menu navigation, and black-on-blue selection highlight
- **Click Wheel** — Rotate to scroll through lists; tap four cardinal zones for Menu / ▶II / |◀◀ / ▶▶|; center button to select
- **Library Browser** — Artists → Albums → Tracks, Albums, Songs, Genres
- **Now Playing** — Album art, marquee song title, scrubable progress bar, elapsed/remaining time
- **Lock Screen Controls** — Full `MPNowPlayingInfoCenter` + `MPRemoteCommandCenter` integration (AirPods, Control Center, Lock Screen)
- **Background Audio** — Keeps playing when the screen is off or the app is backgrounded
- **Shuffle & Repeat** — Shuffle (true-random playlist), Repeat Off / All / One
- **Supported Formats** — FLAC · MP3 · AAC · M4A · ALAC · WAV · AIFF

---

## Project Setup (Xcode)

### Requirements
- Xcode 15+
- iOS 16.0+ deployment target
- Swift 5.9+

### Steps

1. **Create a new Xcode project**
   - File → New → Project → iOS → App
   - Product Name: `FLACPlayer`
   - Bundle Identifier: `dev.flacplayer.app` (or your own)
   - Interface: **SwiftUI**
   - Language: **Swift**
   - Minimum Deployment: **iOS 16.0**

2. **Add source files**
   - Delete the default `ContentView.swift` Xcode creates
   - Drag the entire `Sources/` folder into your Xcode project (check "Copy items if needed")

3. **Replace Info.plist**
   - Open your project's `Info.plist`
   - Add the keys from `FLACPlayer-Info.plist` (background modes, document types, etc.)
   - Or replace the file entirely

4. **Enable Background Audio capability**
   - Project → Signing & Capabilities → + Capability → Background Modes
   - Check **Audio, AirPlay, and Picture in Picture**

5. **Build & Run**
   - Select a real device (AVAudioPlayer works in Simulator but volume/hardware controls won't)

---

## Adding Music

### Method 1 — In-app Import (recommended)
1. Open the app → tap "Add Music" in the main menu
2. Tap "Browse Files…" → choose FLAC files from Files app
3. Tracks are parsed for metadata and appear instantly in your library

### Method 2 — "Open in FLACPlayer" from Files app
- Long-press any supported audio file in Files → Share → Open with FLACPlayer

### Method 3 — iTunes File Sharing
- Connect iPhone via USB → Finder (macOS) or iTunes (Windows)
- Select your device → Files → FLACPlayer → drag files in

---

## Architecture

```
FLACPlayer/
├── Sources/
│   ├── App/
│   │   └── FLACPlayerApp.swift          # @main, environment object injection
│   ├── Models/
│   │   ├── Track.swift                  # Value type for a single track
│   │   ├── Library.swift                # ObservableObject, file scanning, bookmark persistence
│   │   └── NavigationState.swift        # Screen stack + click-wheel scroll accumulation
│   ├── Engine/
│   │   └── AudioEngine.swift            # AVAudioPlayer wrapper, lock screen, remote commands
│   └── Views/
│       ├── ContentView.swift            # Root — sizes the iPod shell
│       ├── Shell/
│       │   ├── iPodShellView.swift      # Physical iPod body, button routing
│       │   ├── iPodScreenView.swift     # Screen content router
│       │   └── ClickWheelView.swift     # Rotary gesture + 4-zone tap detection
│       └── Screens/
│           ├── MenuListView.swift       # Generic iPod-style list
│           ├── TrackListView.swift      # Track rows with now-playing indicator
│           ├── NowPlayingView.swift     # Album art, progress, marquee title
│           ├── ImportView.swift         # UIDocumentPicker wrapper
│           └── SettingsView.swift       # Shuffle, repeat, volume
```

### Key design decisions

| Decision | Rationale |
|---|---|
| `AVAudioPlayer` over `AVPlayer` | Lower latency, simpler API, native FLAC decode |
| Security-scoped bookmarks | Persist access to user-picked files across app launches |
| `NavigationState` accumulates scroll delta | Click-wheel feel: smooth rotation → integer row steps |
| SwiftUI + `UIDocumentPickerViewController` bridge | Best of both worlds — SwiftUI layout, UIKit picker |
| Lock screen via `MPNowPlayingInfoCenter` | Enables AirPods gestures and Control Center scrubbing |

---

## License

MIT — use, modify, and distribute freely.
