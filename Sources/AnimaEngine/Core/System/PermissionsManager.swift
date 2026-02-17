import AppKit
import ScreenCaptureKit

/// Manages system permissions required by Anima Engine.
/// Currently handles Screen Recording permission (for fullscreen app detection via CGWindowList).
@MainActor
final class PermissionsManager: ObservableObject {

    // MARK: - Singleton

    static let shared = PermissionsManager()

    // MARK: - Published State

    @Published private(set) var screenRecordingGranted: Bool = false

    // MARK: - Init

    private init() {
        checkPermissions()
    }

    // MARK: - Permission Checks

    /// Check if screen recording permission has been granted.
    /// This permission is needed for CGWindowListCopyWindowInfo to return info about other apps' windows.
    func checkPermissions() {
        // A lightweight test: try to get the window list.
        // If Screen Recording permission is not granted, the list will only contain
        // windows owned by our app.
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        if let windowList = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] {
            let otherApps = windowList.filter { dict in
                let ownerName = dict[kCGWindowOwnerName as String] as? String ?? ""
                return ownerName != "Anima Engine" && ownerName != "Window Server"
            }
            screenRecordingGranted = !otherApps.isEmpty
        } else {
            screenRecordingGranted = false
        }
    }

    /// Prompt the user to grant Screen Recording permission.
    func requestScreenRecordingPermission() {
        // Open System Settings to the Screen Recording section.
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
            NSWorkspace.shared.open(url)
        }
    }
}
