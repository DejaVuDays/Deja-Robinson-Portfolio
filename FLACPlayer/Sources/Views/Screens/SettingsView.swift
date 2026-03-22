import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var engine: AudioEngine
    @EnvironmentObject private var library: Library

    var body: some View {
        VStack(spacing: 0) {
            // Shuffle
            SettingsToggleRow(
                label: "Shuffle",
                icon: "shuffle",
                isOn: engine.shuffleEnabled
            ) {
                engine.toggleShuffle()
            }

            Divider().background(Color(white: 0.22))

            // Repeat
            SettingsActionRow(
                label: "Repeat",
                icon: engine.repeatMode == .one ? "repeat.1" : "repeat",
                value: engine.repeatMode.rawValue.capitalized
            ) {
                engine.cycleRepeat()
            }

            Divider().background(Color(white: 0.22))

            // Volume
            VStack(spacing: 0) {
                HStack {
                    Image(systemName: "speaker.fill")
                        .font(.system(size: 9))
                        .foregroundColor(.white.opacity(0.5))
                        .frame(width: 16)
                    Text("Volume")
                        .font(.system(size: 11))
                        .foregroundColor(.white)
                    Spacer()
                    Text("\(Int(engine.volume * 100))%")
                        .font(.system(size: 9))
                        .foregroundColor(.white.opacity(0.5))
                }
                .padding(.horizontal, 8)
                .frame(height: 26)

                Slider(value: Binding(
                    get: { Double(engine.volume) },
                    set: { engine.volume = Float($0) }
                ), in: 0...1)
                .tint(Color(red: 0.3, green: 0.6, blue: 1.0))
                .padding(.horizontal, 8)
                .padding(.bottom, 6)
            }

            Divider().background(Color(white: 0.22))

            // Library info
            HStack {
                Image(systemName: "internaldrive")
                    .font(.system(size: 9))
                    .foregroundColor(.white.opacity(0.5))
                    .frame(width: 16)
                Text("Library: \(library.tracks.count) tracks")
                    .font(.system(size: 11))
                    .foregroundColor(.white)
                Spacer()
            }
            .padding(.horizontal, 8)
            .frame(height: 26)

            Spacer()
        }
        .background(Color.black)
    }
}

// MARK: - Row helpers

private struct SettingsToggleRow: View {
    let label: String
    let icon: String
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 9))
                    .foregroundColor(.white.opacity(0.5))
                    .frame(width: 16)
                Text(label)
                    .font(.system(size: 11))
                    .foregroundColor(.white)
                Spacer()
                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 11))
                    .foregroundColor(isOn ? Color(red: 0.3, green: 0.6, blue: 1.0) : .white.opacity(0.3))
            }
            .padding(.horizontal, 8)
            .frame(height: 26)
        }
    }
}

private struct SettingsActionRow: View {
    let label: String
    let icon: String
    let value: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 9))
                    .foregroundColor(.white.opacity(0.5))
                    .frame(width: 16)
                Text(label)
                    .font(.system(size: 11))
                    .foregroundColor(.white)
                Spacer()
                Text(value)
                    .font(.system(size: 9))
                    .foregroundColor(.white.opacity(0.5))
            }
            .padding(.horizontal, 8)
            .frame(height: 26)
        }
    }
}
