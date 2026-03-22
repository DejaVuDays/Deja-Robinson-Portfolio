import SwiftUI

/// The outer iPod Classic body — screen on top, click wheel on bottom.
struct iPodShellView: View {
    @EnvironmentObject private var navState: NavigationState
    @EnvironmentObject private var engine:   AudioEngine

    // Subtle press feedback for the shell
    @State private var wheelPressed = false

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack {
                // ── Shell body ──────────────────────────────────────────────
                RoundedRectangle(cornerRadius: w * 0.1)
                    .fill(
                        LinearGradient(
                            colors: [Color(white: 0.18), Color(white: 0.10)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: w * 0.1)
                            .stroke(Color(white: 0.30), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.7), radius: 20, x: 0, y: 8)

                VStack(spacing: 0) {
                    // ── Hold switch ──────────────────────────────────────────
                    HoldSwitchView()
                        .frame(height: h * 0.025)
                        .padding(.top, h * 0.025)

                    // ── Screen bezel ────────────────────────────────────────
                    ScreenBezelView()
                        .frame(height: h * 0.44)
                        .padding(.horizontal, w * 0.07)
                        .padding(.top, h * 0.015)

                    Spacer()

                    // ── Click wheel ──────────────────────────────────────────
                    ClickWheelView(
                        onMenu:      { handleMenu() },
                        onForward:   { engine.skipForward() },
                        onBackward:  { engine.skipBackward() },
                        onPlayPause: { engine.togglePlayPause() },
                        onCenter:    { handleCenter() },
                        onScroll:    { delta in
                            let rowCount = rowCountForCurrentScreen()
                            navState.receiveScrollDelta(delta, rowCount: rowCount)
                        }
                    )
                    .frame(width: w * 0.72, height: w * 0.72)
                    .padding(.bottom, h * 0.04)
                }
            }
        }
    }

    // MARK: - Button Actions

    private func handleMenu() {
        if navState.current == .mainMenu {
            // Already at root — toggle now-playing if something's playing
            if engine.currentTrack != nil {
                navState.push(.nowPlaying)
            }
        } else {
            navState.pop()
        }
    }

    private func handleCenter() {
        switch navState.current {
        case .mainMenu:
            selectMainMenuItem(navState.selectedIndex)
        case .artists:
            let artists = Library.shared.artists
            guard navState.selectedIndex < artists.count else { return }
            navState.push(.albumsForArtist(artists[navState.selectedIndex]))
        case .albumsForArtist(let artist):
            let albums = Library.shared.albumsForArtist(artist)
            guard navState.selectedIndex < albums.count else { return }
            navState.push(.tracksForAlbum(albums[navState.selectedIndex]))
        case .albums:
            let albums = Library.shared.albums
            guard navState.selectedIndex < albums.count else { return }
            navState.push(.tracksForAlbum(albums[navState.selectedIndex].name))
        case .songs:
            let tracks = Library.shared.sortedTracks
            guard navState.selectedIndex < tracks.count else { return }
            engine.load(track: tracks[navState.selectedIndex], in: tracks)
            navState.push(.nowPlaying)
        case .tracksForAlbum(let album):
            let tracks = Library.shared.tracks(forAlbum: album)
            guard navState.selectedIndex < tracks.count else { return }
            engine.load(track: tracks[navState.selectedIndex], in: tracks)
            navState.push(.nowPlaying)
        case .tracksForArtist(let artist):
            let tracks = Library.shared.tracks(forArtist: artist)
            guard navState.selectedIndex < tracks.count else { return }
            engine.load(track: tracks[navState.selectedIndex], in: tracks)
            navState.push(.nowPlaying)
        case .tracksForGenre(let genre):
            let tracks = Library.shared.tracks(forGenre: genre)
            guard navState.selectedIndex < tracks.count else { return }
            engine.load(track: tracks[navState.selectedIndex], in: tracks)
            navState.push(.nowPlaying)
        case .genres:
            let genres = Library.shared.genres
            guard navState.selectedIndex < genres.count else { return }
            navState.push(.tracksForGenre(genres[navState.selectedIndex]))
        case .nowPlaying:
            break   // center does nothing on now-playing (already handled by wheel)
        case .settings, .importFiles:
            break
        }
    }

    private func selectMainMenuItem(_ index: Int) {
        let items: [Screen] = [.artists, .albums, .songs, .genres, .nowPlaying, .importFiles, .settings]
        guard index < items.count else { return }
        navState.push(items[index])
    }

    private func rowCountForCurrentScreen() -> Int {
        switch navState.current {
        case .mainMenu:      return 7
        case .artists:       return Library.shared.artists.count
        case .albumsForArtist(let a): return Library.shared.albumsForArtist(a).count
        case .tracksForArtist(let a): return Library.shared.tracks(forArtist: a).count
        case .albums:        return Library.shared.albums.count
        case .tracksForAlbum(let a):  return Library.shared.tracks(forAlbum: a).count
        case .songs:         return Library.shared.sortedTracks.count
        case .genres:        return Library.shared.genres.count
        case .tracksForGenre(let g):  return Library.shared.tracks(forGenre: g).count
        case .nowPlaying:    return 0
        case .settings:      return 3
        case .importFiles:   return 0
        }
    }
}

// MARK: - Hold Switch

private struct HoldSwitchView: View {
    var body: some View {
        HStack {
            Spacer()
            RoundedRectangle(cornerRadius: 3)
                .fill(Color(white: 0.28))
                .frame(width: 28, height: 10)
                .overlay(
                    RoundedRectangle(cornerRadius: 3)
                        .stroke(Color(white: 0.4), lineWidth: 0.5)
                )
            Spacer().frame(width: 20)
        }
    }
}

// MARK: - Screen Bezel

private struct ScreenBezelView: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 8)
            .fill(Color.black)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color(white: 0.22), lineWidth: 1.5)
            )
            .overlay(
                iPodScreenView()
                    .clipShape(RoundedRectangle(cornerRadius: 7))
            )
            .shadow(color: .black.opacity(0.8), radius: 4, x: 0, y: 2)
    }
}
