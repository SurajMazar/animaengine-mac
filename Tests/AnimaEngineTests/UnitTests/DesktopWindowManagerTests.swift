import Testing
import AppKit
@testable import AnimaEngine

@MainActor
@Suite("DesktopWindowManager Tests")
struct DesktopWindowManagerTests {

    init() {
        DesktopWindowManager.shared.teardownWindows()
    }

    // MARK: - Singleton Tests

    @Test("Singleton returns the same instance")
    func singletonInstance() {
        let instance1 = DesktopWindowManager.shared
        let instance2 = DesktopWindowManager.shared
        #expect(instance1 === instance2)
    }

    // MARK: - Window Setup Tests

    @Test("Setup creates a window for each screen")
    func setupWindowsCreatesWindowForEachScreen() {
        let sut = DesktopWindowManager.shared
        sut.setupWindows()
        let screenCount = NSScreen.screens.count
        #expect(sut.windows.count == screenCount)
        sut.teardownWindows()
    }

    @Test("Setup windows are visible")
    func setupWindowsAreVisible() {
        let sut = DesktopWindowManager.shared
        sut.setupWindows()
        for (_, window) in sut.windows {
            #expect(window.isVisible)
        }
        sut.teardownWindows()
    }

    @Test("Windows have correct desktop level")
    func setupWindowsHaveCorrectLevel() {
        let sut = DesktopWindowManager.shared
        sut.setupWindows()
        let expectedLevel = WindowConfiguration.desktopLevel
        for (_, window) in sut.windows {
            #expect(window.level == expectedLevel)
        }
        sut.teardownWindows()
    }

    @Test("Windows are borderless")
    func setupWindowsAreBorderless() {
        let sut = DesktopWindowManager.shared
        sut.setupWindows()
        for (_, window) in sut.windows {
            #expect(window.styleMask.contains(.borderless))
        }
        sut.teardownWindows()
    }

    @Test("Windows are transparent")
    func setupWindowsAreTransparent() {
        let sut = DesktopWindowManager.shared
        sut.setupWindows()
        for (_, window) in sut.windows {
            #expect(!window.isOpaque)
            #expect(window.backgroundColor == .clear)
            #expect(!window.hasShadow)
        }
        sut.teardownWindows()
    }

    @Test("Windows have correct collection behavior")
    func setupWindowsHaveCorrectCollectionBehavior() {
        let sut = DesktopWindowManager.shared
        sut.setupWindows()
        for (_, window) in sut.windows {
            #expect(window.collectionBehavior.contains(.canJoinAllSpaces))
            #expect(window.collectionBehavior.contains(.stationary))
        }
        sut.teardownWindows()
    }

    @Test("Windows match their screen frame")
    func setupWindowsMatchScreenFrame() {
        let sut = DesktopWindowManager.shared
        sut.setupWindows()
        for (screen, window) in sut.windows {
            #expect(window.frame == screen.frame)
        }
        sut.teardownWindows()
    }

    // MARK: - Teardown Tests

    @Test("Teardown removes all windows")
    func teardownRemovesAllWindows() {
        let sut = DesktopWindowManager.shared
        sut.setupWindows()
        #expect(sut.windows.count > 0)
        sut.teardownWindows()
        #expect(sut.windows.count == 0)
    }

    @Test("Teardown sets isRendering to false")
    func teardownSetsRenderingFalse() {
        let sut = DesktopWindowManager.shared
        sut.setupWindows()
        sut.teardownWindows()
        #expect(!sut.isRendering)
    }

    // MARK: - Playback Control Tests

    @Test("Pause sets isRendering to false")
    func pauseAllRenderingSetsStateFalse() {
        let sut = DesktopWindowManager.shared
        sut.setupWindows()
        sut.pauseAllRendering()
        #expect(!sut.isRendering)
        sut.teardownWindows()
    }

    @Test("Resume sets isRendering to true")
    func resumeAllRenderingSetsStateTrue() {
        let sut = DesktopWindowManager.shared
        sut.setupWindows()
        sut.pauseAllRendering()
        sut.resumeAllRendering()
        #expect(sut.isRendering)
        sut.teardownWindows()
    }

    // MARK: - Click-Through Tests

    @Test("Click-through defaults to true")
    func clickThroughDefaultsToTrue() {
        let sut = DesktopWindowManager.shared
        #expect(sut.clickThroughEnabled)
    }

    @Test("Toggle click-through updates windows")
    func toggleClickThroughUpdatesWindows() {
        let sut = DesktopWindowManager.shared
        sut.setupWindows()
        sut.clickThroughEnabled = false

        for (_, window) in sut.windows {
            #expect(window.mouseInteractionEnabled)
        }

        sut.clickThroughEnabled = true
        for (_, window) in sut.windows {
            #expect(!window.mouseInteractionEnabled)
        }
        sut.teardownWindows()
    }

    // MARK: - Multiple Setup Tests

    @Test("Multiple setups replace previous windows")
    func multipleSetupsReplacePreviousWindows() {
        let sut = DesktopWindowManager.shared
        sut.setupWindows()
        let firstCount = sut.windows.count
        sut.setupWindows()
        #expect(sut.windows.count == firstCount)
        sut.teardownWindows()
    }
}
