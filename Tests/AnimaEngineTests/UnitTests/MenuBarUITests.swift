import Testing
import AppKit
@testable import AnimaEngine

@MainActor
@Suite("MenuBar UI Tests")
struct MenuBarUITests {

    // MARK: - MenuBarView Construction Tests

    @Test("MenuBarView creates without crash")
    func menuBarViewCreatesWithoutCrash() {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("AnimaUITest_\(UUID().uuidString)")
        try? FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let manager = DesktopWindowManager.shared
        let library = AnimationLibrary(directory: tempDir)
        let monitor = SystemMonitor()

        let view = MenuBarView(
            windowManager: manager,
            animationLibrary: library,
            systemMonitor: monitor
        )
        #expect(view != nil)
        monitor.stopMonitoring()
    }

    // MARK: - Click-Through Toggle

    @Test("Click-through toggle updates state")
    func clickThroughToggleState() {
        let manager = DesktopWindowManager.shared
        #expect(manager.clickThroughEnabled)
        manager.clickThroughEnabled = false
        #expect(!manager.clickThroughEnabled)
        manager.clickThroughEnabled = true
        #expect(manager.clickThroughEnabled)
    }

    // MARK: - Battery Optimization Toggle

    @Test("Battery optimization toggle updates state")
    func batteryOptimizationToggleState() {
        let monitor = SystemMonitor()
        #expect(monitor.batteryOptimizationEnabled)
        monitor.batteryOptimizationEnabled = false
        #expect(!monitor.batteryOptimizationEnabled)
        monitor.stopMonitoring()
    }

    // MARK: - Animation Selection

    @Test("Animation selection updates")
    func animationSelectionUpdates() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("AnimaSelect_\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let movURL = tempDir.appendingPathComponent("test.mov")
        try "data".write(to: movURL, atomically: true, encoding: .utf8)

        let library = AnimationLibrary(directory: tempDir)
        library.scanForAnimations()

        #expect(library.animations.count == 1)
        #expect(library.selectedAnimation == nil)

        library.selectedAnimation = library.animations.first
        #expect(library.selectedAnimation != nil)
    }

    // MARK: - Rendering Status

    @Test("Rendering status reflects manager state")
    func renderingStatusReflectsManagerState() {
        let manager = DesktopWindowManager.shared
        manager.setupWindows()
        manager.pauseAllRendering()
        #expect(!manager.isRendering)

        manager.resumeAllRendering()
        #expect(manager.isRendering)
        manager.teardownWindows()
    }

    // MARK: - Display Count

    @Test("Display count matches NSScreen count")
    func displayCountMatchesScreens() {
        let manager = DesktopWindowManager.shared
        manager.setupWindows()
        #expect(manager.windows.count == NSScreen.screens.count)
        manager.teardownWindows()
    }

    // MARK: - Settings View

    @Test("SettingsView creates without crash")
    func settingsViewCreatesWithoutCrash() {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("AnimaSettings_\(UUID().uuidString)")
        try? FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let view = SettingsView(
            windowManager: DesktopWindowManager.shared,
            systemMonitor: SystemMonitor(),
            animationLibrary: AnimationLibrary(directory: tempDir)
        )
        #expect(view != nil)
    }
}
