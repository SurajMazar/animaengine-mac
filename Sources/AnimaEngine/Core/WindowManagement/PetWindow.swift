import AppKit

/// A draggable, resizable floating window that displays an animation on top of all apps.
/// The user can click and drag to reposition it. Size is controlled via Settings sliders
/// or by dragging edges/corners. Position and size persist across launches.
final class PetWindow: NSWindow {

    // MARK: - Properties

    private let config: PetWindowConfiguration
    var renderer: (any RenderEngine)?

    // MARK: - Init

    init(configuration: PetWindowConfiguration) {
        self.config = configuration

        let rect = NSRect(origin: configuration.windowPosition, size: configuration.windowSize)
        AppLog.log("PetWindow.init: rect=\(rect)")

        super.init(
            contentRect: rect,
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )
        AppLog.log("PetWindow.init: super.init done")

        configurePetWindow()
        AppLog.log("PetWindow.init: configurePetWindow done")
    }

    // MARK: - Configuration

    private func configurePetWindow() {
        AppLog.log("configurePetWindow: setting level")
        level = WindowConfiguration.floatingPetLevel
        AppLog.log("configurePetWindow: setting collectionBehavior")
        collectionBehavior = WindowConfiguration.petCollectionBehavior
        AppLog.log("configurePetWindow: setting appearance")
        backgroundColor = .clear
        isOpaque = false
        hasShadow = config.showShadow
        isReleasedWhenClosed = false
        animationBehavior = .none
        AppLog.log("configurePetWindow: setting interaction")
        isMovableByWindowBackground = true
        ignoresMouseEvents = false
        AppLog.log("configurePetWindow: setting size constraints")
        minSize = PetWindowConfiguration.minSize
        maxSize = PetWindowConfiguration.maxSize

        AppLog.log("configurePetWindow: setting up content view")
        let container = NSView(frame: NSRect(origin: .zero, size: config.windowSize))
        container.wantsLayer = true
        container.layer?.backgroundColor = NSColor.clear.cgColor
        contentView = container

        AppLog.log("configurePetWindow: applying corner radius")
        applyCornerRadius()

        AppLog.log("configurePetWindow: adding observers")
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(windowDidResize),
            name: NSWindow.didResizeNotification,
            object: self
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(windowDidMove),
            name: NSWindow.didMoveNotification,
            object: self
        )

        AppLog.log("configurePetWindow: done. frame=\(frame)")
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - Appearance

    func applyCornerRadius() {
        contentView?.layer?.cornerRadius = config.roundedCorners ? 16 : 0
        contentView?.layer?.masksToBounds = config.roundedCorners
    }

    func updateShadow() {
        hasShadow = config.showShadow
    }

    // MARK: - Size / Position Updates from Settings

    /// Apply a new size, keeping the window centered on its current position.
    func applySize(_ newSize: CGSize) {
        let currentCenter = NSPoint(x: frame.midX, y: frame.midY)
        let newOrigin = NSPoint(
            x: currentCenter.x - newSize.width / 2,
            y: currentCenter.y - newSize.height / 2
        )
        setFrame(NSRect(origin: newOrigin, size: newSize), display: true, animate: true)
    }

    /// Move the window to a specific origin point.
    func applyPosition(_ newOrigin: NSPoint) {
        setFrameOrigin(newOrigin)
    }

    // MARK: - Frame Persistence

    @objc private func windowDidResize(_ notification: Notification) {
        config.windowSize = frame.size
    }

    @objc private func windowDidMove(_ notification: Notification) {
        config.windowPosition = frame.origin
    }

    // MARK: - Renderer Management

    func attachRenderer(_ engine: any RenderEngine) {
        renderer = engine
        let renderView = engine.view
        renderView.frame = contentView?.bounds ?? .zero
        renderView.autoresizingMask = [.width, .height]
        contentView?.subviews.forEach { $0.removeFromSuperview() }
        contentView?.addSubview(renderView)
        print("[AnimaEngine] Renderer attached to PetWindow. Subviews: \(contentView?.subviews.count ?? 0)")
    }

    func detachRenderer() {
        renderer?.pause()
        contentView?.subviews.forEach { $0.removeFromSuperview() }
        renderer = nil
    }

    // MARK: - Make Window Accept Key/Main

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}
