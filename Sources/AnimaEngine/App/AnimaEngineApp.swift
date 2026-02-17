import SwiftUI
import AppKit

/// Simple file logger since print() doesn't flush in backgrounded GUI apps.
enum AppLog {
    private static let logURL = URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("AnimaEngine.log")

    static func log(_ message: String) {
        let line = "[\(ISO8601DateFormatter().string(from: Date()))] \(message)\n"
        print(line, terminator: "") // also attempt stdout
        if let data = line.data(using: .utf8) {
            if FileManager.default.fileExists(atPath: logURL.path) {
                if let handle = try? FileHandle(forWritingTo: logURL) {
                    handle.seekToEndOfFile()
                    handle.write(data)
                    handle.closeFile()
                }
            } else {
                try? data.write(to: logURL)
            }
        }
    }

    static func clear() {
        try? FileManager.default.removeItem(at: logURL)
    }
}

/// Main entry point for the Anima Engine application.
/// Runs as a menu bar app using `MenuBarExtra` with no Dock icon.
@main
struct AnimaEngineApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    @StateObject private var windowManager = DesktopWindowManager.shared
    @StateObject private var animationLibrary = AnimationLibrary.shared
    @StateObject private var systemMonitor = SystemMonitor.shared

    var body: some Scene {
        MenuBarExtra("Anima Engine", systemImage: "sparkles") {
            MenuBarView(
                windowManager: windowManager,
                animationLibrary: animationLibrary,
                systemMonitor: systemMonitor
            )
        }
        .menuBarExtraStyle(.window)
    }
}

// MARK: - Shared Instances

extension AnimationLibrary {
    @MainActor static let shared = AnimationLibrary()
}

// MARK: - App Delegate

/// AppDelegate handles lifecycle events, ensures the app stays running as a menu-bar agent,
/// wires the SystemMonitor, and generates/loads the default animation on first launch.
/// Supports both floating-pet and desktop window modes.
final class AppDelegate: NSObject, NSApplicationDelegate {

    func applicationDidFinishLaunching(_ notification: Notification) {
        AppLog.clear()
        AppLog.log("Application launched.")

        // Set as accessory app (menu bar only, no Dock icon).
        NSApp.setActivationPolicy(.accessory)

        // Prevent automatic termination.
        ProcessInfo.processInfo.disableSuddenTermination()
        ProcessInfo.processInfo.disableAutomaticTermination("AnimaEngine is running as a desktop animation engine.")

        Task { @MainActor in
            let manager = DesktopWindowManager.shared
            AppLog.log("petConfig.isFloatingMode = \(manager.petConfig.isFloatingMode)")

            // Set up the appropriate window mode based on saved preference.
            if manager.petConfig.isFloatingMode {
                manager.setupFloatingPet()
                AppLog.log("Started in Floating Pet mode. petWindow=\(String(describing: manager.petWindow)), visible=\(manager.petWindow?.isVisible ?? false)")
            } else {
                manager.setupDesktopMode()
                AppLog.log("Started in Desktop mode. \(manager.windows.count) display(s) detected.")
            }

            // Wire the SystemMonitor to control rendering.
            SystemMonitor.shared.onRenderingStateChanged = { [weak manager] shouldPause in
                Task { @MainActor in
                    if shouldPause {
                        manager?.pauseAllRendering()
                    } else {
                        manager?.resumeAllRendering()
                    }
                }
            }

            // Check permissions.
            PermissionsManager.shared.checkPermissions()

            // Generate and load the default animation if no animations exist.
            await loadDefaultAnimationIfNeeded()
            AppLog.log("Init complete. isRendering=\(manager.isRendering), isFloatingMode=\(manager.isFloatingMode)")
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        Task { @MainActor in
            DesktopWindowManager.shared.teardownWindows()
            SystemMonitor.shared.stopMonitoring()
        }
        print("[AnimaEngine] Application terminated.")
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        return true
    }

    // MARK: - Default Animation

    @MainActor
    private func loadDefaultAnimationIfNeeded() async {
        let library = AnimationLibrary.shared
        library.scanForAnimations()

        // If there are already animations, load the first one.
        if let first = library.animations.first {
            library.selectedAnimation = first
            DesktopWindowManager.shared.loadAnimation(url: first.fileURL)
            print("[AnimaEngine] Loaded existing animation: \(first.metadata.name)")
            return
        }

        // No animations found — generate the default one.
        print("[AnimaEngine] No animations found. Generating default animation...")

        let defaultURL = library.animationsDirectory.appendingPathComponent("default_particles.mov")
        let metadataURL = library.animationsDirectory.appendingPathComponent("default_particles.json")

        // Write metadata JSON.
        let metadata = """
        {
          "name": "Cosmic Particles",
          "author": "Anima Engine",
          "format": "prores_4444",
          "duration": 6.0,
          "thumbnail": null
        }
        """
        try? metadata.write(to: metadataURL, atomically: true, encoding: .utf8)

        // Generate the video.
        if await DefaultAnimationGenerator.generate(at: defaultURL) != nil {
            library.scanForAnimations()
            if let entry = library.animations.first {
                library.selectedAnimation = entry
                DesktopWindowManager.shared.loadAnimation(url: entry.fileURL)
                print("[AnimaEngine] Default animation loaded successfully.")
            }
        } else {
            // Fallback: use the Metal shader demo if video generation fails.
            print("[AnimaEngine] Video generation failed. Loading Metal shader demo...")
            DesktopWindowManager.shared.loadMetalRenderer()
        }
    }
}
