import Testing
import AppKit
@testable import AnimaEngine

@MainActor
@Suite("SystemMonitor Tests")
struct SystemMonitorTests {

    // MARK: - Singleton Tests

    @Test("Shared instance is consistent")
    func sharedInstance() {
        let instance1 = SystemMonitor.shared
        let instance2 = SystemMonitor.shared
        #expect(instance1 === instance2)
    }

    // MARK: - Default State Tests

    @Test("Battery optimization defaults to true")
    func batteryOptimizationDefaultsToTrue() {
        let sut = SystemMonitor()
        #expect(sut.batteryOptimizationEnabled)
        sut.stopMonitoring()
    }

    @Test("Display is not asleep by default")
    func displayNotAsleepByDefault() {
        let sut = SystemMonitor()
        #expect(!sut.isDisplayAsleep)
        sut.stopMonitoring()
    }

    // MARK: - shouldPauseRendering Tests

    @Test("Should not pause when battery optimization disabled")
    func shouldNotPauseWhenOptimizationDisabled() {
        let sut = SystemMonitor()
        sut.batteryOptimizationEnabled = false
        sut.simulateFullscreenApp()
        #expect(!sut.shouldPauseRendering)
        sut.stopMonitoring()
    }

    @Test("Should pause when fullscreen app active")
    func shouldPauseWhenFullscreen() {
        let sut = SystemMonitor()
        sut.batteryOptimizationEnabled = true
        sut.simulateFullscreenApp()
        #expect(sut.shouldPauseRendering)
        sut.stopMonitoring()
    }

    @Test("Should resume after exiting fullscreen")
    func shouldResumeWhenExitFullscreen() {
        let sut = SystemMonitor()
        sut.batteryOptimizationEnabled = true
        sut.simulateFullscreenApp()
        sut.simulateExitFullscreen()
        if !sut.isLowPowerMode && !sut.isDisplayAsleep {
            #expect(!sut.shouldPauseRendering)
        }
        sut.stopMonitoring()
    }

    // MARK: - Simulation Tests

    @Test("Simulate fullscreen sets state")
    func simulateFullscreen() {
        let sut = SystemMonitor()
        sut.simulateFullscreenApp()
        #expect(sut.isFullscreenAppActive)
        sut.stopMonitoring()
    }

    @Test("Simulate exit fullscreen clears state")
    func simulateExitFullscreen() {
        let sut = SystemMonitor()
        sut.simulateFullscreenApp()
        sut.simulateExitFullscreen()
        #expect(!sut.isFullscreenAppActive)
        sut.stopMonitoring()
    }

    // MARK: - Display Sleep Tests

    @Test("Display sleep notification updates state")
    func displaySleepNotification() async {
        let sut = SystemMonitor()

        NSWorkspace.shared.notificationCenter.post(
            name: NSWorkspace.screensDidSleepNotification,
            object: nil
        )

        // Allow notification to propagate
        try? await Task.sleep(nanoseconds: 200_000_000)

        #expect(sut.isDisplayAsleep)
        sut.stopMonitoring()
    }

    @Test("Display wake notification updates state")
    func displayWakeNotification() async {
        let sut = SystemMonitor()

        NSWorkspace.shared.notificationCenter.post(
            name: NSWorkspace.screensDidSleepNotification,
            object: nil
        )
        try? await Task.sleep(nanoseconds: 100_000_000)

        NSWorkspace.shared.notificationCenter.post(
            name: NSWorkspace.screensDidWakeNotification,
            object: nil
        )
        try? await Task.sleep(nanoseconds: 200_000_000)

        #expect(!sut.isDisplayAsleep)
        sut.stopMonitoring()
    }

    // MARK: - Callback Tests

    @Test("Rendering state changed callback fires on fullscreen")
    func callbackFiresOnFullscreen() async {
        let sut = SystemMonitor()
        var receivedShouldPause: Bool?

        sut.onRenderingStateChanged = { shouldPause in
            receivedShouldPause = shouldPause
        }

        sut.simulateFullscreenApp()
        try? await Task.sleep(nanoseconds: 100_000_000)

        #expect(receivedShouldPause == true)
        sut.stopMonitoring()
    }
}
