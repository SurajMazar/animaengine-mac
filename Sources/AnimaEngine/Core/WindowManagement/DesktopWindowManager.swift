import AppKit
import Combine

/// Singleton manager that supports two window modes:
///   1. **Floating Pet** — a single draggable window on top of all apps.
///   2. **Desktop Mode** — full-screen windows behind desktop icons (original behavior).
@MainActor
final class DesktopWindowManager: ObservableObject {

    // MARK: - Singleton

    static let shared = DesktopWindowManager()

    // MARK: - Published State

    /// Desktop-mode windows (one per screen).
    @Published private(set) var windows: [NSScreen: DesktopWindow] = [:]

    /// The floating pet window (nil when in desktop mode).
    @Published private(set) var petWindow: PetWindow?

    /// Whether any renderer is currently playing.
    @Published private(set) var isRendering: Bool = false

    /// Which mode the app is currently in.
    @Published private(set) var isFloatingMode: Bool = false

    /// Persistent pet window configuration (size, position, preferences).
    @Published var petConfig: PetWindowConfiguration

    /// Click-through toggle (only applies in desktop mode).
    @Published var clickThroughEnabled: Bool = true {
        didSet {
            windows.values.forEach { $0.setMouseInteractionEnabled(!clickThroughEnabled) }
        }
    }

    // MARK: - Properties

    private var screenObserver: Any?
    private(set) var currentAnimationURL: URL?
    private var cancellables = Set<AnyCancellable>()

    /// Callback when a sticker is clicked (for reaction animations).
    var onStickerClicked: ((NSPoint, DesktopWindow) -> Void)?

    // MARK: - Init

    private init() {
        self.petConfig = PetWindowConfiguration()
        self.isFloatingMode = petConfig.isFloatingMode
        observeScreenChanges()
    }

    deinit {
        if let observer = screenObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    // MARK: - Mode Toggle

    /// Switch between floating-pet and desktop modes. Preserves the current animation.
    func toggleMode() {
        if isFloatingMode {
            setupDesktopMode()
        } else {
            setupFloatingPet()
        }
    }

    // MARK: - Floating Pet Mode

    /// Create a single draggable pet window that floats above all apps.
    func setupFloatingPet() {
        AppLog.log("setupFloatingPet: start")
        teardownAll()
        AppLog.log("setupFloatingPet: teardownAll done")
        isFloatingMode = true
        petConfig.isFloatingMode = true
        AppLog.log("setupFloatingPet: creating PetWindow at \(petConfig.windowPosition), size \(petConfig.windowSize)")

        let window = PetWindow(configuration: petConfig)
        AppLog.log("setupFloatingPet: PetWindow created")
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
        petWindow = window

        AppLog.log("setupFloatingPet: done. visible=\(window.isVisible), frame=\(window.frame)")

        // If there's a current animation, load it on the new window.
        if let url = currentAnimationURL {
            loadAnimationOnPetWindow(url: url)
        }
    }

    // MARK: - Desktop Mode (Original Behavior)

    /// Create a `DesktopWindow` for every connected display (behind desktop icons).
    func setupDesktopMode() {
        teardownAll()
        isFloatingMode = false
        petConfig.isFloatingMode = false

        setupWindows()

        // If there's a current animation, load it on all desktop windows.
        if let url = currentAnimationURL {
            loadAnimationOnDesktopWindows(url: url)
        }
    }

    /// Create `DesktopWindow` instances for all screens.
    func setupWindows() {
        for screen in NSScreen.screens {
            let window = DesktopWindow(for: screen)
            window.setMouseInteractionEnabled(!clickThroughEnabled)
            window.onMouseDown = { [weak self] point in
                guard let self else { return }
                self.onStickerClicked?(point, window)
            }
            windows[screen] = window
        }
    }

    // MARK: - Teardown

    /// Remove everything — both desktop windows and pet window.
    func teardownAll() {
        teardownDesktopWindows()
        teardownPetWindow()
        isRendering = false
    }

    /// Legacy name kept for backward compatibility with tests.
    func teardownWindows() {
        teardownAll()
    }

    private func teardownDesktopWindows() {
        for (_, window) in windows {
            window.detachRenderer()
            window.orderOut(nil)
        }
        windows.removeAll()
    }

    private func teardownPetWindow() {
        petWindow?.detachRenderer()
        petWindow?.orderOut(nil)
        petWindow = nil
    }

    // MARK: - Animation Loading

    /// Load and play an animation file on whichever window mode is active.
    func loadAnimation(url: URL) {
        currentAnimationURL = url

        if isFloatingMode {
            loadAnimationOnPetWindow(url: url)
        } else {
            loadAnimationOnDesktopWindows(url: url)
        }
    }

    private func loadAnimationOnPetWindow(url: URL) {
        guard let window = petWindow else {
            print("[AnimaEngine] loadAnimationOnPetWindow: petWindow is nil!")
            return
        }
        print("[AnimaEngine] Loading animation on pet window: \(url.lastPathComponent)")
        let renderer = AVFoundationRenderer()
        window.attachRenderer(renderer)

        Task {
            do {
                try await renderer.load(assetURL: url)
                renderer.setLooping(true)
                renderer.play()
                print("[AnimaEngine] Animation playing on pet window. isPlaying=\(renderer.isPlaying)")
            } catch {
                print("[AnimaEngine] Failed to load animation on pet window: \(error.localizedDescription)")
                // Fallback: load Metal shader instead
                print("[AnimaEngine] Falling back to Metal shader demo...")
                if let metalRenderer = MetalRenderer.create() {
                    window.attachRenderer(metalRenderer)
                    metalRenderer.play()
                }
            }
        }
        isRendering = true
    }

    private func loadAnimationOnDesktopWindows(url: URL) {
        for (_, window) in windows {
            let renderer = AVFoundationRenderer()
            window.attachRenderer(renderer)

            Task {
                do {
                    try await renderer.load(assetURL: url)
                    renderer.setLooping(true)
                    renderer.play()
                } catch {
                    print("[AnimaEngine] Failed to load animation: \(error.localizedDescription)")
                }
            }
        }
        isRendering = true
    }

    /// Load a Metal-based renderer on the active window(s).
    func loadMetalRenderer() {
        if isFloatingMode {
            guard let window = petWindow,
                  let renderer = MetalRenderer.create() else {
                print("[AnimaEngine] Metal not available on this device.")
                return
            }
            window.attachRenderer(renderer)
            renderer.play()
        } else {
            for (_, window) in windows {
                guard let renderer = MetalRenderer.create() else {
                    print("[AnimaEngine] Metal not available on this device.")
                    continue
                }
                window.attachRenderer(renderer)
                renderer.play()
            }
        }
        isRendering = true
    }

    // MARK: - Playback Control

    /// Pause all active renderers.
    func pauseAllRendering() {
        petWindow?.renderer?.pause()
        for (_, window) in windows {
            window.renderer?.pause()
        }
        isRendering = false
    }

    /// Resume all active renderers.
    func resumeAllRendering() {
        petWindow?.renderer?.play()
        for (_, window) in windows {
            window.renderer?.play()
        }
        isRendering = true
    }

    // MARK: - Pet Window Live Updates (from Settings)

    /// Apply a new size from Settings sliders.
    func applyPetSize(_ size: CGSize) {
        petConfig.windowSize = size
        petWindow?.applySize(size)
    }

    /// Center the pet window on the main screen.
    func centerPetWindow() {
        petConfig.centerOnScreen()
        petWindow?.applyPosition(petConfig.windowPosition)
    }

    /// Update shadow visibility.
    func updatePetShadow() {
        petWindow?.updateShadow()
    }

    /// Update corner radius.
    func updatePetCorners() {
        petWindow?.applyCornerRadius()
    }

    // MARK: - Screen Observation (Desktop Mode Only)

    private func observeScreenChanges() {
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.handleScreenChange()
            }
        }
    }

    private func handleScreenChange() {
        // Screen changes only matter in desktop mode.
        guard !isFloatingMode else { return }

        let currentScreens = Set(NSScreen.screens)
        let managedScreens = Set(windows.keys)

        for screen in managedScreens where !currentScreens.contains(screen) {
            windows[screen]?.detachRenderer()
            windows[screen]?.orderOut(nil)
            windows.removeValue(forKey: screen)
        }

        for screen in currentScreens where !managedScreens.contains(screen) {
            let window = DesktopWindow(for: screen)
            window.setMouseInteractionEnabled(!clickThroughEnabled)
            window.onMouseDown = { [weak self] point in
                guard let self else { return }
                self.onStickerClicked?(point, window)
            }
            windows[screen] = window

            if let url = currentAnimationURL {
                let renderer = AVFoundationRenderer()
                window.attachRenderer(renderer)
                Task {
                    try? await renderer.load(assetURL: url)
                    renderer.setLooping(true)
                    renderer.play()
                }
            }
        }

        for screen in currentScreens {
            if let window = windows[screen] {
                window.setup(for: screen)
            }
        }
    }
}
