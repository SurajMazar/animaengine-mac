import Testing
import AppKit
@testable import AnimaEngine

@MainActor
@Suite("Window Lifecycle Integration Tests")
struct WindowLifecycleTests {

    init() {
        DesktopWindowManager.shared.teardownWindows()
    }

    // MARK: - Full Lifecycle Test

    @Test("Complete window setup and teardown")
    func completeWindowSetupAndTeardown() {
        let manager = DesktopWindowManager.shared
        manager.setupWindows()
        #expect(manager.windows.count > 0)

        for (screen, window) in manager.windows {
            #expect(window.isVisible)
            #expect(window.frame == screen.frame)
            #expect(window.level == WindowConfiguration.desktopLevel)
        }

        manager.teardownWindows()
        #expect(manager.windows.count == 0)
        #expect(!manager.isRendering)
    }

    // MARK: - Renderer Attachment Flow

    @Test("Attach AVFoundation renderer to window")
    func attachAVFoundationRendererToWindow() {
        let manager = DesktopWindowManager.shared
        manager.setupWindows()

        guard let (_, window) = manager.windows.first else {
            Issue.record("No windows available.")
            return
        }

        let renderer = AVFoundationRenderer()
        window.attachRenderer(renderer)
        #expect(window.renderer != nil)
        #expect(window.contentView?.subviews.count == 1)
        manager.teardownWindows()
    }

    @Test("Attach Metal renderer to window")
    func attachMetalRendererToWindow() {
        let manager = DesktopWindowManager.shared
        manager.setupWindows()

        guard let (_, window) = manager.windows.first else {
            Issue.record("No windows available.")
            return
        }

        guard let renderer = MetalRenderer.create() else {
            print("[Test] Metal not available, skipping.")
            manager.teardownWindows()
            return
        }

        window.attachRenderer(renderer)
        #expect(window.renderer != nil)
        manager.teardownWindows()
    }

    // MARK: - Pause/Resume Flow

    @Test("Pause and resume flow")
    func pauseAndResumeFlow() {
        let manager = DesktopWindowManager.shared
        manager.setupWindows()

        for (_, window) in manager.windows {
            let renderer = AVFoundationRenderer()
            window.attachRenderer(renderer)
        }

        manager.pauseAllRendering()
        #expect(!manager.isRendering)
        for (_, window) in manager.windows {
            #expect(!(window.renderer?.isPlaying ?? true))
        }

        manager.resumeAllRendering()
        #expect(manager.isRendering)
        manager.teardownWindows()
    }

    // MARK: - Click-Through Integration

    @Test("Click-through toggle propagates to all windows")
    func clickThroughIntegration() {
        let manager = DesktopWindowManager.shared
        manager.setupWindows()

        #expect(manager.clickThroughEnabled)
        for (_, window) in manager.windows {
            #expect(window.ignoresMouseEvents)
        }

        manager.clickThroughEnabled = false
        for (_, window) in manager.windows {
            #expect(!window.ignoresMouseEvents)
            #expect(window.mouseInteractionEnabled)
        }

        manager.clickThroughEnabled = true
        for (_, window) in manager.windows {
            #expect(window.ignoresMouseEvents)
        }

        manager.teardownWindows()
    }

    // MARK: - Multiple Setup Cycles

    @Test("Multiple setup and teardown cycles")
    func multipleSetupTeardownCycles() {
        let manager = DesktopWindowManager.shared

        for _ in 0..<5 {
            manager.setupWindows()
            #expect(manager.windows.count > 0)
            manager.teardownWindows()
            #expect(manager.windows.count == 0)
        }
    }

    // MARK: - Metal Renderer Load

    @Test("Load Metal renderer on all windows")
    func loadMetalRendererOnAllWindows() {
        let manager = DesktopWindowManager.shared
        manager.setupWindows()
        manager.loadMetalRenderer()

        for (_, window) in manager.windows {
            if window.renderer != nil {
                #expect(manager.isRendering)
            }
        }
        manager.teardownWindows()
    }
}
