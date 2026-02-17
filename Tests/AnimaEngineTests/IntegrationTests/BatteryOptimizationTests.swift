import Testing
import AppKit
@testable import AnimaEngine

@MainActor
@Suite("Battery Optimization Integration Tests")
struct BatteryOptimizationTests {

    init() {
        DesktopWindowManager.shared.teardownWindows()
    }

    // MARK: - Fullscreen Pause/Resume Flow

    @Test("Fullscreen triggers rendering pause")
    func fullscreenTriggersPause() async {
        let monitor = SystemMonitor()
        let manager = DesktopWindowManager.shared

        manager.setupWindows()
        for (_, window) in manager.windows {
            let renderer = AVFoundationRenderer()
            window.attachRenderer(renderer)
            renderer.play()
        }
        manager.resumeAllRendering()

        monitor.onRenderingStateChanged = { shouldPause in
            Task { @MainActor in
                if shouldPause {
                    manager.pauseAllRendering()
                } else {
                    manager.resumeAllRendering()
                }
            }
        }

        monitor.simulateFullscreenApp()
        try? await Task.sleep(nanoseconds: 500_000_000)

        #expect(!manager.isRendering)
        manager.teardownWindows()
        monitor.stopMonitoring()
    }

    @Test("Exit fullscreen resumes rendering")
    func exitFullscreenResumesRendering() async {
        let monitor = SystemMonitor()
        let manager = DesktopWindowManager.shared

        manager.setupWindows()
        for (_, window) in manager.windows {
            let renderer = AVFoundationRenderer()
            window.attachRenderer(renderer)
        }

        monitor.onRenderingStateChanged = { shouldPause in
            Task { @MainActor in
                if shouldPause {
                    manager.pauseAllRendering()
                } else {
                    manager.resumeAllRendering()
                }
            }
        }

        monitor.simulateFullscreenApp()
        monitor.simulateExitFullscreen()
        try? await Task.sleep(nanoseconds: 500_000_000)

        if !monitor.isLowPowerMode && !monitor.isDisplayAsleep {
            #expect(manager.isRendering)
        }

        manager.teardownWindows()
        monitor.stopMonitoring()
    }

    // MARK: - Battery Optimization Toggle

    @Test("Disabling optimization prevents auto-pause")
    func disablingOptimizationPreventsAutoPause() {
        let monitor = SystemMonitor()
        let manager = DesktopWindowManager.shared

        manager.setupWindows()
        manager.resumeAllRendering()

        monitor.batteryOptimizationEnabled = false
        monitor.simulateFullscreenApp()

        #expect(!monitor.shouldPauseRendering)
        manager.teardownWindows()
        monitor.stopMonitoring()
    }

    // MARK: - Display Sleep Flow

    @Test("Display sleep updates monitor state")
    func displaySleepPausesRendering() async {
        let monitor = SystemMonitor()
        let manager = DesktopWindowManager.shared

        manager.setupWindows()
        manager.resumeAllRendering()

        monitor.onRenderingStateChanged = { shouldPause in
            Task { @MainActor in
                if shouldPause {
                    manager.pauseAllRendering()
                }
            }
        }

        NSWorkspace.shared.notificationCenter.post(
            name: NSWorkspace.screensDidSleepNotification,
            object: nil
        )

        try? await Task.sleep(nanoseconds: 500_000_000)
        #expect(monitor.isDisplayAsleep)

        manager.teardownWindows()
        monitor.stopMonitoring()
    }

    // MARK: - Combined Conditions

    @Test("Multiple conditions require all clear to resume")
    func multipleConditionsRequireAllClearToResume() async {
        let monitor = SystemMonitor()
        monitor.batteryOptimizationEnabled = true
        monitor.simulateFullscreenApp()
        #expect(monitor.shouldPauseRendering)

        monitor.simulateExitFullscreen()
        NSWorkspace.shared.notificationCenter.post(
            name: NSWorkspace.screensDidSleepNotification,
            object: nil
        )

        try? await Task.sleep(nanoseconds: 300_000_000)
        #expect(monitor.shouldPauseRendering)

        monitor.stopMonitoring()
    }
}
