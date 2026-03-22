import Foundation
import UIKit

/// A single audio track with its metadata.
struct Track: Identifiable, Equatable, Hashable {
    let id: UUID
    let url: URL

    // Metadata
    let title: String
    let artist: String
    let album: String
    let albumArtist: String
    let trackNumber: Int?
    let discNumber: Int?
    let duration: TimeInterval
    let artwork: UIImage?
    let genre: String?
    let year: String?

    static func == (lhs: Track, rhs: Track) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    /// e.g. "3:47"
    var durationString: String {
        let m = Int(duration) / 60
        let s = Int(duration) % 60
        return String(format: "%d:%02d", m, s)
    }
}
