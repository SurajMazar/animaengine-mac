import AppKit

enum WindowConfiguration {
    /// Window level that sits between the desktop wallpaper and desktop icons.
    /// `kCGDesktopWindowLevel + 1` places our content above the wallpaper but below Finder icons.
    static let desktopLevel = NSWindow.Level(
        Int(CGWindowLevelForKey(.desktopWindow)) + 1
    )

    /// Reference level for desktop icons (used for validation).
    static let iconLevel = Int(CGWindowLevelForKey(.desktopIconWindow))

    /// Default window style: borderless, transparent, no shadow.
    static let styleMask: NSWindow.StyleMask = .borderless

    /// Collection behaviors that keep the window on all Spaces and prevent it from moving.
    static let collectionBehavior: NSWindow.CollectionBehavior = [
        .canJoinAllSpaces,
        .stationary,
        .ignoresCycle
    ]

    // MARK: - Floating Pet Mode

    /// Window level that floats above all normal application windows.
    static let floatingPetLevel = NSWindow.Level.floating

    /// Pet window style: borderless but resizable via programmatic resize handles.
    static let petStyleMask: NSWindow.StyleMask = [
        .borderless,
        .resizable
    ]

    /// Pet collection behavior: visible on all spaces, survives fullscreen.
    /// Note: `.canJoinAllSpaces` and `.moveToActiveSpace` are mutually exclusive.
    static let petCollectionBehavior: NSWindow.CollectionBehavior = [
        .canJoinAllSpaces,
        .fullScreenAuxiliary
    ]
}
