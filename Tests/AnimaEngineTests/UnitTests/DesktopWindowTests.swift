import Testing
import AppKit
@testable import AnimaEngine

@MainActor
@Suite("DesktopWindow Tests")
struct DesktopWindowTests {

    // MARK: - Configuration Tests

    @Test("Window has correct desktop level")
    func windowLevel() {
        guard let screen = NSScreen.main else { return }
        let sut = DesktopWindow(for: screen)
        #expect(sut.level == WindowConfiguration.desktopLevel)
        sut.orderOut(nil)
    }

    @Test("Window is borderless")
    func windowIsBorderless() {
        guard let screen = NSScreen.main else { return }
        let sut = DesktopWindow(for: screen)
        #expect(sut.styleMask.contains(.borderless))
        sut.orderOut(nil)
    }

    @Test("Window is transparent")
    func windowIsTransparent() {
        guard let screen = NSScreen.main else { return }
        let sut = DesktopWindow(for: screen)
        #expect(!sut.isOpaque)
        #expect(sut.backgroundColor == .clear)
        sut.orderOut(nil)
    }

    @Test("Window has no shadow")
    func windowHasNoShadow() {
        guard let screen = NSScreen.main else { return }
        let sut = DesktopWindow(for: screen)
        #expect(!sut.hasShadow)
        sut.orderOut(nil)
    }

    @Test("Window has correct collection behavior")
    func windowCollectionBehavior() {
        guard let screen = NSScreen.main else { return }
        let sut = DesktopWindow(for: screen)
        #expect(sut.collectionBehavior.contains(.canJoinAllSpaces))
        #expect(sut.collectionBehavior.contains(.stationary))
        #expect(sut.collectionBehavior.contains(.ignoresCycle))
        sut.orderOut(nil)
    }

    @Test("Window ignores mouse events by default")
    func windowDefaultIgnoresMouseEvents() {
        guard let screen = NSScreen.main else { return }
        let sut = DesktopWindow(for: screen)
        #expect(sut.ignoresMouseEvents)
        sut.orderOut(nil)
    }

    // MARK: - Setup Tests

    @Test("Setup for screen sets correct frame")
    func setupForScreenSetsCorrectFrame() {
        guard let screen = NSScreen.main else { return }
        let sut = DesktopWindow(for: screen)
        sut.setup(for: screen)
        #expect(sut.frame == screen.frame)
        sut.orderOut(nil)
    }

    // MARK: - Mouse Interaction Tests

    @Test("Enable mouse interaction")
    func setMouseInteractionEnabled() {
        guard let screen = NSScreen.main else { return }
        let sut = DesktopWindow(for: screen)
        sut.setMouseInteractionEnabled(true)
        #expect(sut.mouseInteractionEnabled)
        #expect(!sut.ignoresMouseEvents)
        sut.orderOut(nil)
    }

    @Test("Disable mouse interaction")
    func setMouseInteractionDisabled() {
        guard let screen = NSScreen.main else { return }
        let sut = DesktopWindow(for: screen)
        sut.setMouseInteractionEnabled(true)
        sut.setMouseInteractionEnabled(false)
        #expect(!sut.mouseInteractionEnabled)
        #expect(sut.ignoresMouseEvents)
        sut.orderOut(nil)
    }

    // MARK: - Renderer Tests

    @Test("Attach renderer adds subview")
    func attachRendererAddsSubview() {
        guard let screen = NSScreen.main else { return }
        let sut = DesktopWindow(for: screen)
        let renderer = AVFoundationRenderer()
        sut.attachRenderer(renderer)
        #expect(sut.renderer != nil)
        #expect(sut.contentView?.subviews.count == 1)
        sut.orderOut(nil)
    }

    @Test("Detach renderer removes subview")
    func detachRendererRemovesSubview() {
        guard let screen = NSScreen.main else { return }
        let sut = DesktopWindow(for: screen)
        let renderer = AVFoundationRenderer()
        sut.attachRenderer(renderer)
        sut.detachRenderer()
        #expect(sut.renderer == nil)
        #expect(sut.contentView?.subviews.count == 0)
        sut.orderOut(nil)
    }

    @Test("Attach new renderer replaces old")
    func attachNewRendererReplacesOld() {
        guard let screen = NSScreen.main else { return }
        let sut = DesktopWindow(for: screen)
        let renderer1 = AVFoundationRenderer()
        let renderer2 = AVFoundationRenderer()
        sut.attachRenderer(renderer1)
        sut.attachRenderer(renderer2)
        #expect(sut.renderer === renderer2)
        #expect(sut.contentView?.subviews.count == 1)
        sut.orderOut(nil)
    }

    // MARK: - Mouse Callback Test

    @Test("Mouse down callback fires")
    func onMouseDownCallbackFires() async {
        guard let screen = NSScreen.main else { return }
        let sut = DesktopWindow(for: screen)
        var callbackFired = false

        sut.setMouseInteractionEnabled(true)
        sut.onMouseDown = { _ in
            callbackFired = true
        }

        let event = NSEvent.mouseEvent(
            with: .leftMouseDown,
            location: NSPoint(x: 100, y: 100),
            modifierFlags: [],
            timestamp: 0,
            windowNumber: sut.windowNumber,
            context: nil,
            eventNumber: 0,
            clickCount: 1,
            pressure: 1.0
        )!

        sut.mouseDown(with: event)
        #expect(callbackFired)
        sut.orderOut(nil)
    }
}
