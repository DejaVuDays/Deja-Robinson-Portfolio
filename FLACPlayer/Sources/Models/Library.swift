import Foundation
import AVFoundation
import UIKit

/// Manages the in-memory track library and file importing.
final class Library: ObservableObject {
    static let shared = Library()

    @Published var tracks: [Track] = []
    @Published var isScanning = false

    private let bookmarksKey = "dev.flacplayer.bookmarks"

    private init() {
        restoreBookmarks()
    }

    // MARK: - Computed Collections

    var sortedTracks: [Track] {
        tracks.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
    }

    var artists: [String] {
        Array(Set(tracks.map { $0.albumArtist.isEmpty ? $0.artist : $0.albumArtist }))
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    var albums: [(name: String, artist: String)] {
        let grouped = Dictionary(grouping: tracks, by: { $0.album })
        return grouped
            .map { (name: $0.key, artist: $0.value.first?.albumArtist ?? $0.value.first?.artist ?? "") }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    var genres: [String] {
        Array(Set(tracks.compactMap { $0.genre }))
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    func tracks(forArtist artist: String) -> [Track] {
        tracks
            .filter { ($0.albumArtist.isEmpty ? $0.artist : $0.albumArtist) == artist }
            .sorted { ($0.discNumber ?? 1, $0.trackNumber ?? 0) < ($1.discNumber ?? 1, $1.trackNumber ?? 0) }
    }

    func tracks(forAlbum album: String) -> [Track] {
        tracks
            .filter { $0.album == album }
            .sorted { ($0.discNumber ?? 1, $0.trackNumber ?? 0) < ($1.discNumber ?? 1, $1.trackNumber ?? 0) }
    }

    func tracks(forGenre genre: String) -> [Track] {
        tracks.filter { $0.genre == genre }
            .sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
    }

    func albumsForArtist(_ artist: String) -> [String] {
        Array(Set(tracks(forArtist: artist).map { $0.album }))
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    // MARK: - Import

    func importFiles(urls: [URL]) {
        isScanning = true
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            var newTracks: [Track] = []
            for url in urls {
                let accessing = url.startAccessingSecurityScopedResource()
                if let track = self.loadTrack(from: url) {
                    newTracks.append(track)
                }
                if accessing { url.stopAccessingSecurityScopedResource() }
                self.persistBookmark(for: url)
            }
            DispatchQueue.main.async {
                let existingURLs = Set(self.tracks.map { $0.url.absoluteString })
                let unique = newTracks.filter { !existingURLs.contains($0.url.absoluteString) }
                self.tracks.append(contentsOf: unique)
                self.isScanning = false
            }
        }
    }

    func removeTrack(_ track: Track) {
        tracks.removeAll { $0.id == track.id }
    }

    // MARK: - Metadata Loading

    private func loadTrack(from url: URL) -> Track? {
        let ext = url.pathExtension.lowercased()
        guard ["flac", "mp3", "aac", "m4a", "wav", "aiff", "alac", "ogg"].contains(ext) else { return nil }

        let asset = AVAsset(url: url)
        let commonMeta = asset.commonMetadata

        func value(for key: AVMetadataKey) -> String? {
            AVMetadataItem.metadataItems(from: commonMeta, withKey: key, keySpace: .common).first?.stringValue
        }

        let title = value(for: .commonKeyTitle)
            ?? url.deletingPathExtension().lastPathComponent
        let artist = value(for: .commonKeyArtist) ?? "Unknown Artist"
        let album  = value(for: .commonKeyAlbumName) ?? "Unknown Album"
        let genre  = value(for: .commonKeyType)
        let year   = value(for: .commonKeyCreationDate)

        // Album artist: check ID3 TPE2 tag
        let id3Meta = asset.metadata(forFormat: .id3Metadata)
        let albumArtist = AVMetadataItem.metadataItems(from: id3Meta, withKey: "TPE2", keySpace: .id3).first?.stringValue ?? artist

        // Track / disc numbers from ID3
        let trackStr = AVMetadataItem.metadataItems(from: id3Meta, withKey: "TRCK", keySpace: .id3).first?.stringValue ?? ""
        let discStr  = AVMetadataItem.metadataItems(from: id3Meta, withKey: "TPOS", keySpace: .id3).first?.stringValue ?? ""
        let trackNumber = Int(trackStr.components(separatedBy: "/").first ?? "")
        let discNumber  = Int(discStr.components(separatedBy: "/").first ?? "")

        // Artwork
        var artwork: UIImage?
        if let item = AVMetadataItem.metadataItems(from: commonMeta, withKey: AVMetadataKey.commonKeyArtwork, keySpace: .common).first,
           let data = item.dataValue {
            artwork = UIImage(data: data)
        }

        // Duration (synchronous load on a background thread is fine here)
        let semaphore = DispatchSemaphore(value: 0)
        var duration: TimeInterval = 0
        asset.loadValuesAsynchronously(forKeys: ["duration"]) {
            duration = CMTimeGetSeconds(asset.duration)
            semaphore.signal()
        }
        semaphore.wait()

        return Track(
            id: UUID(),
            url: url,
            title: title,
            artist: artist,
            album: album,
            albumArtist: albumArtist,
            trackNumber: trackNumber,
            discNumber: discNumber,
            duration: duration,
            artwork: artwork,
            genre: genre,
            year: year
        )
    }

    // MARK: - Security-Scoped Bookmark Persistence

    private func persistBookmark(for url: URL) {
        guard let data = try? url.bookmarkData(
            options: .minimalBookmark,
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        ) else { return }
        var saved = UserDefaults.standard.array(forKey: bookmarksKey) as? [Data] ?? []
        saved.append(data)
        UserDefaults.standard.set(saved, forKey: bookmarksKey)
    }

    private func restoreBookmarks() {
        guard let saved = UserDefaults.standard.array(forKey: bookmarksKey) as? [Data] else { return }
        var urls: [URL] = []
        var validBookmarks: [Data] = []
        for bookmark in saved {
            var stale = false
            if let url = try? URL(
                resolvingBookmarkData: bookmark,
                options: .withoutUI,
                relativeTo: nil,
                bookmarkDataIsStale: &stale
            ) {
                urls.append(url)
                if !stale { validBookmarks.append(bookmark) }
            }
        }
        // Prune stale bookmarks
        UserDefaults.standard.set(validBookmarks, forKey: bookmarksKey)
        if !urls.isEmpty { importFiles(urls: urls) }
    }
}
