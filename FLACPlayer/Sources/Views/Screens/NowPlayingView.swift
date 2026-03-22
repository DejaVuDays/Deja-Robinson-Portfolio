import SwiftUI

/// Full iPod Now Playing screen — album art, metadata, progress, transport controls.
struct NowPlayingView: View {
    @EnvironmentObject private var engine: AudioEngine

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            VStack(spacing: 0) {
                if let track = engine.currentTrack {
                    // ── Album art ──────────────────────────────────────────
                    AlbumArtView(image: track.artwork)
                        .frame(width: w * 0.58, height: w * 0.58)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                        .shadow(color: .black.opacity(0.6), radius: 6, x: 0, y: 3)
                        .padding(.top, h * 0.03)

                    // ── Track info ─────────────────────────────────────────
                    VStack(spacing: 1) {
                        MarqueeText(text: track.title, font: .system(size: 11, weight: .semibold))
                            .frame(height: 14)
                            .padding(.horizontal, 8)

                        Text(track.artist)
                            .font(.system(size: 9))
                            .foregroundColor(.white.opacity(0.7))
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .padding(.horizontal, 8)

                        Text(track.album)
                            .font(.system(size: 9))
                            .foregroundColor(.white.opacity(0.45))
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .padding(.horizontal, 8)
                    }
                    .padding(.top, 6)

                    // ── Progress bar ───────────────────────────────────────
                    ProgressBarView()
                        .padding(.horizontal, 8)
                        .padding(.top, 4)

                    // ── Time labels ────────────────────────────────────────
                    HStack {
                        Text(timeString(engine.currentTime))
                        Spacer()
                        Text("-" + timeString(max(0, engine.duration - engine.currentTime)))
                    }
                    .font(.system(size: 8, weight: .medium, design: .monospaced))
                    .foregroundColor(.white.opacity(0.6))
                    .padding(.horizontal, 8)

                    // ── Shuffle / Repeat icons ──────────────────────────────
                    HStack(spacing: 16) {
                        Image(systemName: "shuffle")
                            .font(.system(size: 10))
                            .foregroundColor(engine.shuffleEnabled ? .white : .white.opacity(0.3))
                        Image(systemName: engine.repeatMode.systemImageName)
                            .font(.system(size: 10))
                            .foregroundColor(engine.repeatMode != .off ? .white : .white.opacity(0.3))
                    }
                    .padding(.top, 4)

                } else {
                    // Nothing playing
                    Spacer()
                    Image(systemName: "music.note")
                        .font(.system(size: 28))
                        .foregroundColor(.white.opacity(0.2))
                    Text("Not Playing")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.35))
                        .padding(.top, 6)
                    Spacer()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.black)
        }
    }

    private func timeString(_ t: TimeInterval) -> String {
        let m = Int(t) / 60
        let s = Int(t) % 60
        return String(format: "%d:%02d", m, s)
    }
}

// MARK: - Progress Bar

private struct ProgressBarView: View {
    @EnvironmentObject private var engine: AudioEngine

    var body: some View {
        GeometryReader { geo in
            let progress = engine.duration > 0 ? engine.currentTime / engine.duration : 0

            ZStack(alignment: .leading) {
                // Track
                Capsule()
                    .fill(Color(white: 0.28))
                    .frame(height: 3)

                // Fill
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.3, green: 0.6, blue: 1.0), Color(red: 0.2, green: 0.45, blue: 0.95)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: geo.size.width * CGFloat(progress), height: 3)

                // Thumb
                Circle()
                    .fill(Color.white)
                    .frame(width: 7, height: 7)
                    .offset(x: geo.size.width * CGFloat(progress) - 3.5)
            }
            .frame(height: 7)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let ratio = max(0, min(1, value.location.x / geo.size.width))
                        engine.seek(to: engine.duration * Double(ratio))
                    }
            )
        }
        .frame(height: 7)
    }
}

// MARK: - Album Art

struct AlbumArtView: View {
    let image: UIImage?

    var body: some View {
        ZStack {
            if let uiImage = image {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
            } else {
                LinearGradient(
                    colors: [Color(white: 0.18), Color(white: 0.10)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                Image(systemName: "music.note")
                    .font(.system(size: 36))
                    .foregroundColor(.white.opacity(0.2))
            }
        }
    }
}

// MARK: - Marquee Text (scrolling for long titles)

struct MarqueeText: View {
    let text: String
    let font: Font

    @State private var offset: CGFloat = 0
    @State private var textWidth: CGFloat = 0
    @State private var containerWidth: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            let cw = geo.size.width
            ZStack(alignment: .leading) {
                Text(text)
                    .font(font)
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .fixedSize()
                    .background(
                        GeometryReader { tgeo in
                            Color.clear.onAppear {
                                textWidth = tgeo.size.width
                                containerWidth = cw
                                startMarqueeIfNeeded()
                            }
                        }
                    )
                    .offset(x: offset)
            }
            .clipped()
        }
    }

    private func startMarqueeIfNeeded() {
        guard textWidth > containerWidth else { return }
        let scrollDistance = textWidth - containerWidth + 8
        withAnimation(
            .linear(duration: Double(scrollDistance) / 30)
            .delay(1.5)
            .repeatForever(autoreverses: true)
        ) {
            offset = -scrollDistance
        }
    }
}
