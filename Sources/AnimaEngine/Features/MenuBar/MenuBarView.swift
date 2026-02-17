import SwiftUI

/// The main menu bar interface for Anima Engine.
/// Displays as a status bar icon with controls for animation selection, mode toggle, and settings.
struct MenuBarView: View {
    @ObservedObject var windowManager: DesktopWindowManager
    @ObservedObject var animationLibrary: AnimationLibrary
    @ObservedObject var systemMonitor: SystemMonitor

    @State private var showingSettings = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            headerSection
            Divider()
            modeSection
            Divider()
            animationsSection
            Divider()
            controlsSection
            Divider()
            statusSection
            Divider()
            footerSection
        }
        .frame(width: 280)
        .padding(.vertical, 4)
    }

    // MARK: - Sections

    private var headerSection: some View {
        HStack {
            Image(systemName: "sparkles")
                .foregroundColor(.accentColor)
            Text("Anima Engine")
                .font(.headline)
            Spacer()
            Text("v1.0")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
    }

    private var modeSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Button(action: {
                windowManager.toggleMode()
            }) {
                HStack {
                    Image(systemName: windowManager.isFloatingMode ? "pin.fill" : "pin.slash")
                        .foregroundColor(.accentColor)
                    Text(windowManager.isFloatingMode ? "Switch to Desktop Mode" : "Switch to Floating Pet")
                    Spacer()
                    Text(windowManager.isFloatingMode ? "Floating" : "Desktop")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 12)
            .padding(.vertical, 2)

            if windowManager.isFloatingMode {
                HStack(spacing: 8) {
                    Button("Center") {
                        windowManager.centerPetWindow()
                    }
                    .font(.caption)

                    Button("Reset Size") {
                        windowManager.applyPetSize(PetWindowConfiguration.defaultSize)
                    }
                    .font(.caption)
                }
                .padding(.horizontal, 12)
            }
        }
    }

    private var animationsSection: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Animations")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.horizontal, 12)

            if animationLibrary.animations.isEmpty {
                Text("No animations found")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)

                Button("Open Animations Folder...") {
                    NSWorkspace.shared.open(animationLibrary.animationsDirectory)
                }
                .padding(.horizontal, 12)
            } else {
                ForEach(animationLibrary.animations) { entry in
                    Button(action: {
                        selectAnimation(entry)
                    }) {
                        HStack {
                            Image(systemName: isSelected(entry) ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(isSelected(entry) ? .accentColor : .secondary)
                            VStack(alignment: .leading) {
                                Text(entry.metadata.name)
                                    .font(.body)
                                Text(entry.metadata.animationFormat.displayName)
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                        }
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 2)
                }
            }

            Button("Import Animation...") {
                importAnimation()
            }
            .padding(.horizontal, 12)
            .padding(.top, 4)
        }
    }

    private var controlsSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            if !windowManager.isFloatingMode {
                Toggle(isOn: $windowManager.clickThroughEnabled) {
                    HStack {
                        Image(systemName: windowManager.clickThroughEnabled ? "cursorarrow.click.2" : "cursorarrow.slash")
                        Text("Click-Through")
                    }
                }
                .toggleStyle(.switch)
                .padding(.horizontal, 12)
            }

            Toggle(isOn: .init(
                get: { systemMonitor.batteryOptimizationEnabled },
                set: { systemMonitor.batteryOptimizationEnabled = $0 }
            )) {
                HStack {
                    Image(systemName: "battery.100.bolt")
                    Text("Battery Optimization")
                }
            }
            .toggleStyle(.switch)
            .padding(.horizontal, 12)

            Button(action: {
                if windowManager.isRendering {
                    windowManager.pauseAllRendering()
                } else {
                    windowManager.resumeAllRendering()
                }
            }) {
                HStack {
                    Image(systemName: windowManager.isRendering ? "pause.fill" : "play.fill")
                    Text(windowManager.isRendering ? "Pause" : "Resume")
                }
            }
            .padding(.horizontal, 12)

            Button("Use Metal Shader Demo") {
                windowManager.loadMetalRenderer()
            }
            .padding(.horizontal, 12)
        }
    }

    private var statusSection: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Status")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.horizontal, 12)

            HStack {
                Circle()
                    .fill(windowManager.isRendering ? Color.green : Color.red)
                    .frame(width: 8, height: 8)
                Text(windowManager.isRendering ? "Rendering" : "Paused")
                    .font(.caption)
            }
            .padding(.horizontal, 12)

            HStack {
                Image(systemName: windowManager.isFloatingMode ? "pin.fill" : "display")
                    .font(.caption)
                Text(windowManager.isFloatingMode
                     ? "Floating Pet (\(Int(windowManager.petConfig.windowSize.width))x\(Int(windowManager.petConfig.windowSize.height)))"
                     : "\(windowManager.windows.count) display(s)")
                    .font(.caption)
            }
            .padding(.horizontal, 12)

            if systemMonitor.isLowPowerMode {
                HStack {
                    Image(systemName: "battery.25")
                        .foregroundColor(.orange)
                        .font(.caption)
                    Text("Low Power Mode active")
                        .font(.caption)
                        .foregroundColor(.orange)
                }
                .padding(.horizontal, 12)
            }

            if systemMonitor.isFullscreenAppActive {
                HStack {
                    Image(systemName: "rectangle.fill")
                        .font(.caption)
                    Text("Fullscreen app detected")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 12)
            }
        }
    }

    private var footerSection: some View {
        VStack(spacing: 4) {
            Button("Preferences...") {
                showingSettings = true
                SettingsWindowController.shared.showWindow()
            }
            .padding(.horizontal, 12)

            Button("Refresh Library") {
                animationLibrary.scanForAnimations()
            }
            .padding(.horizontal, 12)

            Divider()

            Button("Quit Anima Engine") {
                windowManager.teardownWindows()
                NSApplication.shared.terminate(nil)
            }
            .padding(.horizontal, 12)
        }
    }

    // MARK: - Helpers

    private func isSelected(_ entry: AnimationEntry) -> Bool {
        animationLibrary.selectedAnimation?.fileURL == entry.fileURL
    }

    private func selectAnimation(_ entry: AnimationEntry) {
        animationLibrary.selectedAnimation = entry
        windowManager.loadAnimation(url: entry.fileURL)
    }

    private func importAnimation() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.movie, .quickTimeMovie, .mpeg4Movie]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false

        if panel.runModal() == .OK, let url = panel.url {
            do {
                let entry = try animationLibrary.importAnimation(from: url)
                selectAnimation(entry)
            } catch {
                print("[AnimaEngine] Failed to import: \(error)")
            }
        }
    }
}
