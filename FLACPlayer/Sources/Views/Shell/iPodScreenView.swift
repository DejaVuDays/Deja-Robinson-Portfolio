import SwiftUI

/// Routes to the correct screen based on NavigationState.
struct iPodScreenView: View {
    @EnvironmentObject private var navState: NavigationState
    @EnvironmentObject private var engine:   AudioEngine
    @EnvironmentObject private var library:  Library

    var body: some View {
        ZStack {
            Color.black

            VStack(spacing: 0) {
                // ── Status bar ───────────────────────────────────────────────
                StatusBarView()
                    .frame(height: 18)

                // ── Screen title bar ─────────────────────────────────────────
                if navState.current != .nowPlaying {
                    ScreenTitleBar(title: navState.current.title)
                        .frame(height: 20)
                }

                // ── Content ──────────────────────────────────────────────────
                Group {
                    switch navState.current {
                    case .mainMenu:
                        MenuListView(
                            items: mainMenuItems,
                            selectedIndex: navState.selectedIndex
                        )
                    case .artists:
                        MenuListView(
                            items: library.artists.map { MenuItem(label: $0, detail: nil, chevron: true) },
                            selectedIndex: navState.selectedIndex
                        )
                    case .albumsForArtist(let artist):
                        MenuListView(
                            items: library.albumsForArtist(artist).map { MenuItem(label: $0, detail: nil, chevron: true) },
                            selectedIndex: navState.selectedIndex
                        )
                    case .tracksForArtist(let artist):
                        TrackListView(
                            tracks: library.tracks(forArtist: artist),
                            selectedIndex: navState.selectedIndex
                        )
                    case .albums:
                        MenuListView(
                            items: library.albums.map { MenuItem(label: $0.name, detail: $0.artist, chevron: true) },
                            selectedIndex: navState.selectedIndex
                        )
                    case .tracksForAlbum(let album):
                        TrackListView(
                            tracks: library.tracks(forAlbum: album),
                            selectedIndex: navState.selectedIndex
                        )
                    case .songs:
                        TrackListView(
                            tracks: library.sortedTracks,
                            selectedIndex: navState.selectedIndex
                        )
                    case .genres:
                        MenuListView(
                            items: library.genres.map { MenuItem(label: $0, detail: nil, chevron: true) },
                            selectedIndex: navState.selectedIndex
                        )
                    case .tracksForGenre(let genre):
                        TrackListView(
                            tracks: library.tracks(forGenre: genre),
                            selectedIndex: navState.selectedIndex
                        )
                    case .nowPlaying:
                        NowPlayingView()
                    case .settings:
                        SettingsView()
                    case .importFiles:
                        ImportView()
                    }
                }
            }
        }
        .foregroundColor(.white)
    }

    // MARK: - Main Menu

    private var mainMenuItems: [MenuItem] {
        [
            MenuItem(label: "Artists",    detail: nil, chevron: true),
            MenuItem(label: "Albums",     detail: nil, chevron: true),
            MenuItem(label: "Songs",      detail: nil, chevron: true),
            MenuItem(label: "Genres",     detail: nil, chevron: true),
            MenuItem(label: "Now Playing",detail: nil, chevron: true),
            MenuItem(label: "Add Music",  detail: nil, chevron: true),
            MenuItem(label: "Settings",   detail: nil, chevron: true),
        ]
    }
}

// MARK: - Status Bar

private struct StatusBarView: View {
    @EnvironmentObject private var engine: AudioEngine

    var body: some View {
        HStack {
            // Clock
            Text(Date(), style: .time)
                .font(.system(size: 9, weight: .medium))
                .foregroundColor(.white.opacity(0.8))
                .padding(.leading, 6)

            Spacer()

            // Shuffle / Repeat icons
            if engine.shuffleEnabled {
                Image(systemName: "shuffle")
                    .font(.system(size: 8))
                    .foregroundColor(.white.opacity(0.7))
            }
            if engine.repeatMode != .off {
                Image(systemName: engine.repeatMode == .one ? "repeat.1" : "repeat")
                    .font(.system(size: 8))
                    .foregroundColor(.white.opacity(0.7))
            }

            // Battery (decorative)
            HStack(spacing: 2) {
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(Color.green)
                    .frame(width: 16, height: 8)
                    .overlay(RoundedRectangle(cornerRadius: 1.5).stroke(Color.white.opacity(0.5), lineWidth: 0.5))
                RoundedRectangle(cornerRadius: 1)
                    .fill(Color.white.opacity(0.5))
                    .frame(width: 2, height: 4)
            }
            .padding(.trailing, 6)
        }
        .background(Color(white: 0.12))
    }
}

// MARK: - Screen Title Bar

private struct ScreenTitleBar: View {
    let title: String

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(white: 0.3), Color(white: 0.16)],
                startPoint: .top,
                endPoint: .bottom
            )
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.white)
        }
    }
}
