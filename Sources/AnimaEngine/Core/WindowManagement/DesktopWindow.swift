import AppKit
import Combine

/// A custom `NSWindow` subclass configured to sit between the desktop wallpaper and Finder icons.
/// It is borderless, fully transparent, and invisible to the user's normal workflow.
final class DesktopWindow: NSWindow {

    // MARK: - Properties

    /// The renderer responsible for displaying content in this window.
    var renderer: (any RenderEngine)?

    /// Callback invoked when the user clicks on the window (when mouse events are enabled).
    var onMouseDown: ((NSPoint) -> Void)?

    /// Whether mouse interaction is currently enabled.
    private(set) var mouseInteractionEnabled: Bool = false

    // MARK: - Initialization

    /// Creates a new desktop window for the given screen.
    convenience init(for screen: NSScreen) {
        self.init(
            contentRect: screen.frame,
            styleMask: WindowConfiguration.styleMask,
            backing: .buffered,
            defer: false
        )
        configureWindow()
        setup(for: screen)
    }

    // MARK: - Configuration

    private func configureWindow() {
        level = WindowConfiguration.desktopLevel
        collectionBehavior = WindowConfiguration.collectionBehavior
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        ignoresMouseEvents = true
        isReleasedWhenClosed = false
        animationBehavior = .none

        contentView?.wantsLayer = true
        contentView?.layer?.backgroundColor = NSColor.clear.cgColor
    }

    /// Position and size the window for the specified display.
    func setup(for screen: NSScreen) {
        setFrame(screen.frame, display: true)
        orderFrontRegardless()
    }

    // MARK: - Mouse Interaction

    /// Toggle whether the window receives mouse events.
    /// When enabled, clicks on the window are captured instead of passing through to Finder.
    func setMouseInteractionEnabled(_ enabled: Bool) {
        mouseInteractionEnabled = enabled
        ignoresMouseEvents = !enabled
    }

    override func mouseDown(with event: NSEvent) {
        guard mouseInteractionEnabled else {
            super.mouseDown(with: event)
            return
        }
        let locationInWindow = event.locationInWindow
        onMouseDown?(locationInWindow)
    }

    // MARK: - Renderer Management

    /// Attach a render engine to this window, replacing any existing content view.
    func attachRenderer(_ engine: any RenderEngine) {
        renderer = engine
        let renderView = engine.view
        renderView.frame = contentView?.bounds ?? .zero
        renderView.autoresizingMask = [.width, .height]
        contentView?.subviews.forEach { $0.removeFromSuperview() }
        contentView?.addSubview(renderView)
    }

    /// Remove the current renderer and clear the window.
    func detachRenderer() {
        renderer?.pause()
        contentView?.subviews.forEach { $0.removeFromSuperview() }
        renderer = nil
    }
}
