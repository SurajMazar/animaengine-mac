import AppKit
import AVFoundation

/// Errors that can occur during rendering operations.
enum RenderError: LocalizedError {
    case noAlphaChannel
    case unsupportedFormat
    case assetLoadingFailed(String)
    case metalNotAvailable
    case shaderCompilationFailed(String)

    var errorDescription: String? {
        switch self {
        case .noAlphaChannel:
            return "Video asset does not contain an alpha channel."
        case .unsupportedFormat:
            return "Video format is not supported. Use HEVC with Alpha or ProRes 4444."
        case .assetLoadingFailed(let reason):
            return "Failed to load asset: \(reason)"
        case .metalNotAvailable:
            return "Metal is not available on this device."
        case .shaderCompilationFailed(let reason):
            return "Metal shader compilation failed: \(reason)"
        }
    }
}

/// Protocol for render engines that can display animated content in a desktop window.
/// Implementations include `AVFoundationRenderer` for video playback and `MetalRenderer` for GPU shaders.
protocol RenderEngine: AnyObject {
    /// Load an animation asset from a local file URL.
    func load(assetURL: URL) async throws

    /// Start or resume playback.
    func play()

    /// Pause playback.
    func pause()

    /// Enable or disable continuous looping.
    func setLooping(_ enabled: Bool)

    /// The NSView that displays the rendered content. Attach this to a window's content view.
    var view: NSView { get }

    /// Whether the engine is currently playing.
    var isPlaying: Bool { get }
}
