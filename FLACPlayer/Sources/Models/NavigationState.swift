import Foundation

// MARK: - Screen

/// Every possible screen the iPod can display.
enum Screen: Equatable {
    // Top-level menu
    case mainMenu

    // Library sub-menus
    case artists
    case albumsForArtist(String)
    case tracksForArtist(String)
    case albums
    case tracksForAlbum(String)
    case songs
    case genres
    case tracksForGenre(String)

    // Playback
    case nowPlaying

    // Settings
    case settings

    // Import
    case importFiles

    var title: String {
        switch self {
        case .mainMenu:            return "iPod"
        case .artists:             return "Artists"
        case .albumsForArtist(let a): return a
        case .tracksForArtist(let a): return a
        case .albums:              return "Albums"
        case .tracksForAlbum(let a):  return a
        case .songs:               return "Songs"
        case .genres:              return "Genres"
        case .tracksForGenre(let g):  return g
        case .nowPlaying:          return "Now Playing"
        case .settings:            return "Settings"
        case .importFiles:         return "Add Music"
        }
    }
}

// MARK: - NavigationState

/// Manages the iPod screen stack and scroll-position for each screen.
final class NavigationState: ObservableObject {
    @Published private(set) var stack: [Screen] = [.mainMenu]
    @Published var selectedIndex: Int = 0  // currently highlighted row
    @Published var scrollOffset: CGFloat = 0

    var current: Screen { stack.last ?? .mainMenu }

    // MARK: Navigation

    func push(_ screen: Screen) {
        stack.append(screen)
        selectedIndex = 0
    }

    func pop() {
        guard stack.count > 1 else { return }
        stack.removeLast()
        selectedIndex = 0
    }

    func popToRoot() {
        stack = [.mainMenu]
        selectedIndex = 0
    }

    // MARK: Click-Wheel Scroll

    /// Rotate delta (radians) → move selected index.
    /// One full rotation (~2π) = ~20 steps.
    private var accumulatedDelta: CGFloat = 0
    private let stepsPerRotation: CGFloat = 20
    private let radiansPerStep: CGFloat = 2 * .pi / 20

    func receiveScrollDelta(_ delta: CGFloat, rowCount: Int) {
        guard rowCount > 0 else { return }
        accumulatedDelta += delta
        let steps = Int(accumulatedDelta / radiansPerStep)
        if steps != 0 {
            accumulatedDelta -= CGFloat(steps) * radiansPerStep
            selectedIndex = max(0, min(selectedIndex + steps, rowCount - 1))
        }
    }

    func resetScroll() {
        accumulatedDelta = 0
    }
}
