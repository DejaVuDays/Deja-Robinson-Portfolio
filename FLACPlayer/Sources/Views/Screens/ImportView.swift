import SwiftUI
import UniformTypeIdentifiers

/// Lets the user import FLAC and other audio files from the Files app.
struct ImportView: View {
    @EnvironmentObject private var library: Library
    @State private var showPicker = false
    @State private var importCount = 0

    var body: some View {
        VStack(spacing: 0) {
            // Top action row
            Button(action: { showPicker = true }) {
                HStack {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 13))
                        .foregroundColor(Color(red: 0.3, green: 0.6, blue: 1.0))
                    Text("Browse Files…")
                        .font(.system(size: 11))
                        .foregroundColor(.white)
                    Spacer()
                }
                .padding(.horizontal, 8)
                .frame(height: 28)
                .background(Color(white: 0.12))
            }

            Divider().background(Color(white: 0.22))

            // Library count
            HStack {
                Image(systemName: "music.note.list")
                    .font(.system(size: 10))
                    .foregroundColor(.white.opacity(0.5))
                Text("\(library.tracks.count) track\(library.tracks.count == 1 ? "" : "s")")
                    .font(.system(size: 10))
                    .foregroundColor(.white.opacity(0.5))
                Spacer()
            }
            .padding(.horizontal, 8)
            .frame(height: 22)

            Divider().background(Color(white: 0.22))

            // Supported formats
            VStack(alignment: .leading, spacing: 3) {
                Text("Supported Formats")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundColor(.white.opacity(0.45))
                Text("FLAC · MP3 · AAC · M4A · ALAC · WAV · AIFF")
                    .font(.system(size: 9))
                    .foregroundColor(.white.opacity(0.3))
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 8)
            .padding(.top, 6)

            if library.isScanning {
                HStack {
                    ProgressView()
                        .scaleEffect(0.5)
                        .tint(.white)
                    Text("Importing…")
                        .font(.system(size: 10))
                        .foregroundColor(.white.opacity(0.6))
                }
                .padding(.top, 8)
            }

            Spacer()
        }
        .background(Color.black)
        .sheet(isPresented: $showPicker) {
            DocumentPickerView(allowedTypes: audioUTTypes) { urls in
                library.importFiles(urls: urls)
                importCount += urls.count
            }
        }
    }

    private var audioUTTypes: [UTType] {
        [
            .audio,
            UTType(filenameExtension: "flac") ?? .audio,
            UTType(filenameExtension: "aiff") ?? .audio,
            UTType(filenameExtension: "alac") ?? .audio,
        ]
    }
}

// MARK: - UIDocumentPickerViewController wrapper

struct DocumentPickerView: UIViewControllerRepresentable {
    let allowedTypes: [UTType]
    let onPick: ([URL]) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick) }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: allowedTypes, asCopy: false)
        picker.allowsMultipleSelection = true
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let onPick: ([URL]) -> Void
        init(onPick: @escaping ([URL]) -> Void) { self.onPick = onPick }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            onPick(urls)
        }
    }
}
