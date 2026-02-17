import SwiftUI
import ServiceManagement

/// Settings/Preferences view for Anima Engine.
struct SettingsView: View {
    @ObservedObject var windowManager: DesktopWindowManager
    @ObservedObject var systemMonitor: SystemMonitor
    @ObservedObject var animationLibrary: AnimationLibrary

    @AppStorage("launchAtLogin") private var launchAtLogin = false
    @AppStorage("preferredBitrate") private var preferredBitrate: Double = 0
    @AppStorage("maxFPS") private var maxFPS: Double = 60

    var body: some View {
        TabView {
            petModeTab
                .tabItem {
                    Label("Pet Mode", systemImage: "pawprint.fill")
                }

            generalTab
                .tabItem {
                    Label("General", systemImage: "gear")
                }

            performanceTab
                .tabItem {
                    Label("Performance", systemImage: "speedometer")
                }

            aboutTab
                .tabItem {
                    Label("About", systemImage: "info.circle")
                }
        }
        .frame(width: 450, height: 400)
        .padding()
    }

    // MARK: - Pet Mode Tab

    private var petModeTab: some View {
        Form {
            Section("Window Mode") {
                Toggle("Floating Pet Mode (Always On Top)", isOn: Binding(
                    get: { windowManager.petConfig.isFloatingMode },
                    set: { newValue in
                        windowManager.petConfig.isFloatingMode = newValue
                        windowManager.toggleMode()
                    }
                ))

                Text(windowManager.isFloatingMode
                     ? "The animation floats above all windows as a draggable pet."
                     : "The animation plays behind desktop icons on all displays.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section("Pet Size") {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Width:")
                        Spacer()
                        Text("\(Int(windowManager.petConfig.windowSize.width)) px")
                            .monospacedDigit()
                            .foregroundColor(.secondary)
                    }
                    Slider(
                        value: Binding(
                            get: { windowManager.petConfig.windowSize.width },
                            set: { newWidth in
                                let size = CGSize(width: newWidth, height: windowManager.petConfig.windowSize.height)
                                windowManager.applyPetSize(size)
                            }
                        ),
                        in: 100...1200,
                        step: 25
                    )

                    HStack {
                        Text("Height:")
                        Spacer()
                        Text("\(Int(windowManager.petConfig.windowSize.height)) px")
                            .monospacedDigit()
                            .foregroundColor(.secondary)
                    }
                    Slider(
                        value: Binding(
                            get: { windowManager.petConfig.windowSize.height },
                            set: { newHeight in
                                let size = CGSize(width: windowManager.petConfig.windowSize.width, height: newHeight)
                                windowManager.applyPetSize(size)
                            }
                        ),
                        in: 100...1200,
                        step: 25
                    )
                }

                Button("Reset to Default (400 x 400)") {
                    windowManager.applyPetSize(PetWindowConfiguration.defaultSize)
                }
            }
            .disabled(!windowManager.isFloatingMode)

            Section("Position") {
                Button("Center on Screen") {
                    windowManager.centerPetWindow()
                }

                Text("You can also drag the pet window to reposition it anywhere.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .disabled(!windowManager.isFloatingMode)

            Section("Appearance") {
                Toggle("Show window shadow", isOn: Binding(
                    get: { windowManager.petConfig.showShadow },
                    set: { newValue in
                        windowManager.petConfig.showShadow = newValue
                        windowManager.updatePetShadow()
                    }
                ))

                Toggle("Rounded corners", isOn: Binding(
                    get: { windowManager.petConfig.roundedCorners },
                    set: { newValue in
                        windowManager.petConfig.roundedCorners = newValue
                        windowManager.updatePetCorners()
                    }
                ))
            }
            .disabled(!windowManager.isFloatingMode)
        }
    }

    // MARK: - General Tab

    private var generalTab: some View {
        Form {
            Section("Startup") {
                Toggle("Launch at Login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, newValue in
                        setLaunchAtLogin(newValue)
                    }
            }

            Section("Animations") {
                HStack {
                    Text("Library Path:")
                    Text(animationLibrary.animationsDirectory.path)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Spacer()
                    Button("Open") {
                        NSWorkspace.shared.open(animationLibrary.animationsDirectory)
                    }
                }

                HStack {
                    Text("Animations found:")
                    Spacer()
                    Text("\(animationLibrary.animations.count)")
                        .foregroundColor(.secondary)
                }
            }

            Section("Interaction") {
                Toggle("Click-Through Mode", isOn: $windowManager.clickThroughEnabled)
                    .disabled(windowManager.isFloatingMode)
                Text("When enabled, clicks pass through to Finder and desktop icons. (Desktop mode only)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }

    // MARK: - Performance Tab

    private var performanceTab: some View {
        Form {
            Section("Battery") {
                Toggle("Enable Battery Optimization", isOn: .init(
                    get: { systemMonitor.batteryOptimizationEnabled },
                    set: { systemMonitor.batteryOptimizationEnabled = $0 }
                ))
                Text("Automatically pauses rendering when a fullscreen app is active or Low Power Mode is enabled.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section("Video Quality") {
                VStack(alignment: .leading) {
                    Text("Preferred Peak Bitrate: \(preferredBitrate == 0 ? "Unlimited" : "\(Int(preferredBitrate / 1_000_000)) Mbps")")
                    Slider(value: $preferredBitrate, in: 0...100_000_000, step: 5_000_000)
                }

                VStack(alignment: .leading) {
                    Text("Max FPS: \(Int(maxFPS))")
                    Slider(value: $maxFPS, in: 15...120, step: 15)
                }
            }

            Section("Status") {
                HStack {
                    Text("Mode:")
                    Spacer()
                    Text(windowManager.isFloatingMode ? "Floating Pet" : "Desktop")
                }

                HStack {
                    Text("Rendering:")
                    Spacer()
                    HStack(spacing: 4) {
                        Circle()
                            .fill(windowManager.isRendering ? Color.green : Color.red)
                            .frame(width: 8, height: 8)
                        Text(windowManager.isRendering ? "Active" : "Paused")
                    }
                }

                if !windowManager.isFloatingMode {
                    HStack {
                        Text("Displays:")
                        Spacer()
                        Text("\(windowManager.windows.count)")
                    }
                }

                HStack {
                    Text("Low Power Mode:")
                    Spacer()
                    Text(systemMonitor.isLowPowerMode ? "Active" : "Inactive")
                        .foregroundColor(systemMonitor.isLowPowerMode ? .orange : .secondary)
                }
            }
        }
    }

    // MARK: - About Tab

    private var aboutTab: some View {
        VStack(spacing: 16) {
            Image(systemName: "sparkles")
                .font(.system(size: 48))
                .foregroundColor(.accentColor)

            Text("Anima Engine")
                .font(.title)
                .bold()

            Text("Version 1.0")
                .font(.subheadline)
                .foregroundColor(.secondary)

            Text("Desktop Animation Engine for macOS")
                .font(.body)
                .foregroundColor(.secondary)

            Spacer()

            Text("Built with SwiftUI, AVFoundation & Metal")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Launch at Login

    private func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            print("[AnimaEngine] Failed to \(enabled ? "register" : "unregister") launch at login: \(error)")
        }
    }
}

// MARK: - Settings Window Controller

/// Manages the Settings window as a standalone NSWindow (since MenuBarExtra apps don't have a main window).
@MainActor
final class SettingsWindowController {
    static let shared = SettingsWindowController()

    private var window: NSWindow?

    func showWindow() {
        if let existing = window {
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let settingsView = SettingsView(
            windowManager: DesktopWindowManager.shared,
            systemMonitor: SystemMonitor.shared,
            animationLibrary: AnimationLibrary.shared
        )

        let hostingController = NSHostingController(rootView: settingsView)

        let newWindow = NSWindow(contentViewController: hostingController)
        newWindow.title = "Anima Engine Preferences"
        newWindow.styleMask = [.titled, .closable, .miniaturizable]
        newWindow.center()
        newWindow.setFrameAutosaveName("AnimaEngineSettings")
        newWindow.isReleasedWhenClosed = false
        newWindow.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        window = newWindow
    }
}
