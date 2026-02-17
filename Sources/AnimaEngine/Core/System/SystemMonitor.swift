import AppKit
import Combine

/// Monitors system conditions to optimize battery and performance.
/// Detects fullscreen apps, Low Power Mode, and display sleep to pause rendering.
@MainActor
final class SystemMonitor: ObservableObject {

    // MARK: - Singleton

    static let shared = SystemMonitor()

    // MARK: - Published State

    @Published private(set) var isLowPowerMode: Bool = false
    @Published private(set) var isFullscreenAppActive: Bool = false
    @Published private(set) var isDisplayAsleep: Bool = false
    @Published var batteryOptimizationEnabled: Bool = true

    /// Whether rendering should be paused based on system conditions.
    var shouldPauseRendering: Bool {
        guard batteryOptimizationEnabled else { return false }
        return isLowPowerMode || isFullscreenAppActive || isDisplayAsleep
    }

    // MARK: - Properties

    private var observers: [Any] = []
    private var cancellables = Set<AnyCancellable>()
    private var fullscreenCheckTimer: Timer?

    /// Callback invoked when the pause/resume state changes.
    var onRenderingStateChanged: ((Bool) -> Void)?

    // MARK: - Init

    init() {
        setupObservers()
        checkInitialState()
    }

    deinit {
        for observer in observers {
            NotificationCenter.default.removeObserver(observer)
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
        }
        fullscreenCheckTimer?.invalidate()
    }

    // MARK: - Setup

    private func setupObservers() {
        // Low Power Mode
        let powerObserver = NotificationCenter.default.addObserver(
            forName: Notification.Name.NSProcessInfoPowerStateDidChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.updateLowPowerMode()
            }
        }
        observers.append(powerObserver)

        // Active Space Changed (fullscreen detection)
        let spaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.checkFullscreenApp()
            }
        }
        observers.append(spaceObserver)

        // Frontmost App Changed
        let appObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.checkFullscreenApp()
            }
        }
        observers.append(appObserver)

        // Display Sleep
        let sleepObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.screensDidSleepNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.isDisplayAsleep = true
                self?.evaluateState()
            }
        }
        observers.append(sleepObserver)

        // Display Wake
        let wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.screensDidWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.isDisplayAsleep = false
                self?.evaluateState()
            }
        }
        observers.append(wakeObserver)

        // Periodic fullscreen check (fallback for edge cases)
        fullscreenCheckTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.checkFullscreenApp()
            }
        }
    }

    private func checkInitialState() {
        updateLowPowerMode()
        checkFullscreenApp()
    }

    // MARK: - Low Power Mode

    private func updateLowPowerMode() {
        let wasLowPower = isLowPowerMode
        isLowPowerMode = ProcessInfo.processInfo.isLowPowerModeEnabled
        if wasLowPower != isLowPowerMode {
            evaluateState()
        }
    }

    // MARK: - Fullscreen Detection

    private func checkFullscreenApp() {
        let wasFullscreen = isFullscreenAppActive

        // Check if any window on the current space is fullscreen.
        // Use the CGWindowList API to detect fullscreen windows.
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let windowList = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
            isFullscreenAppActive = false
            return
        }

        let mainScreen = NSScreen.main
        let screenWidth = mainScreen?.frame.width ?? 0
        let screenHeight = mainScreen?.frame.height ?? 0

        var fullscreenDetected = false

        for window in windowList {
            guard let boundsDict = window[kCGWindowBounds as String] as? [String: CGFloat],
                  let windowLayer = window[kCGWindowLayer as String] as? Int,
                  windowLayer == 0 else {
                continue
            }

            let windowWidth = boundsDict["Width"] ?? 0
            let windowHeight = boundsDict["Height"] ?? 0

            // A fullscreen window covers the entire screen.
            if windowWidth >= screenWidth && windowHeight >= screenHeight {
                let ownerName = window[kCGWindowOwnerName as String] as? String ?? ""
                // Don't count Finder or our own app as fullscreen.
                if ownerName != "Finder" && ownerName != "Anima Engine" && ownerName != "Window Server" {
                    fullscreenDetected = true
                    break
                }
            }
        }

        isFullscreenAppActive = fullscreenDetected
        if wasFullscreen != isFullscreenAppActive {
            evaluateState()
        }
    }

    // MARK: - State Evaluation

    private func evaluateState() {
        let shouldPause = shouldPauseRendering
        onRenderingStateChanged?(shouldPause)

        if shouldPause {
            print("[AnimaEngine] System monitor: Pausing rendering (lowPower=\(isLowPowerMode), fullscreen=\(isFullscreenAppActive), displaySleep=\(isDisplayAsleep))")
        } else {
            print("[AnimaEngine] System monitor: Resuming rendering")
        }
    }

    // MARK: - Testing Helpers

    /// Simulate a fullscreen app being active (for testing).
    func simulateFullscreenApp() {
        isFullscreenAppActive = true
        evaluateState()
    }

    /// Simulate exiting fullscreen (for testing).
    func simulateExitFullscreen() {
        isFullscreenAppActive = false
        evaluateState()
    }

    // MARK: - Cleanup

    func stopMonitoring() {
        for observer in observers {
            NotificationCenter.default.removeObserver(observer)
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
        }
        observers.removeAll()
        fullscreenCheckTimer?.invalidate()
        fullscreenCheckTimer = nil
    }
}
