import AppKit
import Combine

/// Persisted configuration for the floating pet window: position, size, and appearance.
/// Saves to UserDefaults so the pet remembers where it was across app launches.
@MainActor
final class PetWindowConfiguration: ObservableObject {

    // MARK: - Published State

    @Published var windowSize: CGSize {
        didSet { save() }
    }

    @Published var windowPosition: CGPoint {
        didSet { save() }
    }

    @Published var isFloatingMode: Bool {
        didSet { save() }
    }

    @Published var showShadow: Bool {
        didSet { save() }
    }

    @Published var roundedCorners: Bool {
        didSet { save() }
    }

    // MARK: - Constants

    static let defaultSize = CGSize(width: 400, height: 400)
    static let minSize = CGSize(width: 100, height: 100)
    static let maxSize = CGSize(width: 1600, height: 1600)

    // MARK: - Storage Keys

    private enum Keys {
        static let width = "petWindowWidth"
        static let height = "petWindowHeight"
        static let x = "petWindowX"
        static let y = "petWindowY"
        static let floatingMode = "petFloatingMode"
        static let shadow = "petShowShadow"
        static let corners = "petRoundedCorners"
        static let hasLaunchedBefore = "petHasLaunchedBefore"
    }

    private let defaults = UserDefaults.standard

    // MARK: - Init

    init() {
        let hasLaunched = UserDefaults.standard.bool(forKey: Keys.hasLaunchedBefore)

        let w = UserDefaults.standard.double(forKey: Keys.width)
        let h = UserDefaults.standard.double(forKey: Keys.height)
        self.windowSize = CGSize(
            width: w > 0 ? w : Self.defaultSize.width,
            height: h > 0 ? h : Self.defaultSize.height
        )

        let x = UserDefaults.standard.double(forKey: Keys.x)
        let y = UserDefaults.standard.double(forKey: Keys.y)
        if hasLaunched && (x != 0 || y != 0) {
            self.windowPosition = CGPoint(x: x, y: y)
        } else {
            self.windowPosition = Self.centerPosition(for: CGSize(
                width: w > 0 ? w : Self.defaultSize.width,
                height: h > 0 ? h : Self.defaultSize.height
            ))
        }

        // Default to floating pet mode on first launch.
        self.isFloatingMode = hasLaunched
            ? UserDefaults.standard.bool(forKey: Keys.floatingMode)
            : true

        self.showShadow = hasLaunched
            ? UserDefaults.standard.bool(forKey: Keys.shadow)
            : true

        self.roundedCorners = hasLaunched
            ? UserDefaults.standard.bool(forKey: Keys.corners)
            : true

        if !hasLaunched {
            UserDefaults.standard.set(true, forKey: Keys.hasLaunchedBefore)
            save()
        }
    }

    // MARK: - Persistence

    func save() {
        defaults.set(windowSize.width, forKey: Keys.width)
        defaults.set(windowSize.height, forKey: Keys.height)
        defaults.set(windowPosition.x, forKey: Keys.x)
        defaults.set(windowPosition.y, forKey: Keys.y)
        defaults.set(isFloatingMode, forKey: Keys.floatingMode)
        defaults.set(showShadow, forKey: Keys.shadow)
        defaults.set(roundedCorners, forKey: Keys.corners)
    }

    // MARK: - Helpers

    /// Reset size to 400x400 defaults.
    func resetSize() {
        windowSize = Self.defaultSize
    }

    /// Move the window to the center of the main screen.
    func centerOnScreen() {
        windowPosition = Self.centerPosition(for: windowSize)
    }

    /// Calculate a centered position for the given size on the main screen.
    static func centerPosition(for size: CGSize) -> CGPoint {
        guard let screen = NSScreen.main else {
            return CGPoint(x: 200, y: 200)
        }
        return CGPoint(
            x: screen.frame.midX - size.width / 2,
            y: screen.frame.midY - size.height / 2
        )
    }
}
