import SwiftUI

/// Displays a list of tracks in iPod style.
struct TrackListView: View {
    let tracks: [Track]
    let selectedIndex: Int

    private let rowHeight: CGFloat = 22

    var body: some View {
        GeometryReader { _ in
            if tracks.isEmpty {
                emptyState
            } else {
                ScrollViewReader { proxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(tracks.enumerated()), id: \.element.id) { idx, track in
                                TrackRowView(track: track, isSelected: idx == selectedIndex)
                                    .frame(height: rowHeight)
                                    .id(idx)
                                Divider()
                                    .background(Color(white: 0.2))
                            }
                        }
                    }
                    .onChange(of: selectedIndex) { newIdx in
                        withAnimation(.linear(duration: 0.05)) {
                            proxy.scrollTo(newIdx, anchor: .center)
                        }
                    }
                }
            }
        }
    }

    private var emptyState: some View {
        VStack {
            Spacer()
            Text("No tracks")
                .font(.system(size: 11))
                .foregroundColor(.white.opacity(0.4))
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Track Row

private struct TrackRowView: View {
    @EnvironmentObject private var engine: AudioEngine
    let track: Track
    let isSelected: Bool

    var isCurrentTrack: Bool {
        engine.currentTrack?.id == track.id
    }

    var body: some View {
        HStack(spacing: 4) {
            // Now-playing indicator
            if isCurrentTrack {
                Image(systemName: engine.isPlaying ? "waveform" : "pause.fill")
                    .font(.system(size: 8))
                    .foregroundColor(isSelected ? .black : Color(red: 0.3, green: 0.6, blue: 1.0))
                    .frame(width: 12)
            } else {
                // Track number or spacer
                if let num = track.trackNumber {
                    Text("\(num)")
                        .font(.system(size: 8))
                        .foregroundColor(isSelected ? .black.opacity(0.6) : .white.opacity(0.35))
                        .frame(width: 12)
                } else {
                    Spacer().frame(width: 12)
                }
            }

            Text(track.title)
                .font(.system(size: 11, weight: isSelected ? .semibold : .regular))
                .foregroundColor(isSelected ? .black : .white)
                .lineLimit(1)
                .truncationMode(.tail)

            Spacer(minLength: 2)

            Text(track.durationString)
                .font(.system(size: 9))
                .foregroundColor(isSelected ? .black.opacity(0.6) : .white.opacity(0.45))
        }
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(
            isSelected
                ? LinearGradient(
                    colors: [Color(red: 0.25, green: 0.47, blue: 0.99), Color(red: 0.13, green: 0.30, blue: 0.92)],
                    startPoint: .top,
                    endPoint: .bottom
                  )
                : LinearGradient(
                    colors: [Color.black, Color.black],
                    startPoint: .top,
                    endPoint: .bottom
                  )
        )
    }
}
