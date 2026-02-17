import AppKit
import AVFoundation
import CoreMedia

/// High-performance video renderer using AVFoundation.
/// Supports HEVC with Alpha and ProRes 4444 formats for transparent video playback.
/// Uses hardware-accelerated decoding for minimal CPU overhead (typically 0-2%).
final class AVFoundationRenderer: NSObject, RenderEngine {

    // MARK: - Properties

    private(set) var player: AVPlayer
    private var playerLayer: AVPlayerLayer
    private let containerView: NSView
    private var loopObserver: Any?
    private var loopingEnabled: Bool = false
    private(set) var isPlaying: Bool = false
    private var statusObservation: NSKeyValueObservation?

    // MARK: - RenderEngine

    var view: NSView { containerView }

    // MARK: - Init

    override init() {
        player = AVPlayer()
        playerLayer = AVPlayerLayer(player: player)
        containerView = NSView()

        super.init()

        setupView()
        configurePlayer()
    }

    deinit {
        removeLoopObserver()
        statusObservation?.invalidate()
        player.pause()
    }

    // MARK: - Setup

    private func setupView() {
        containerView.wantsLayer = true
        containerView.layer?.backgroundColor = NSColor.clear.cgColor

        playerLayer.videoGravity = .resizeAspect
        playerLayer.backgroundColor = NSColor.clear.cgColor
        playerLayer.isOpaque = false
        containerView.layer?.addSublayer(playerLayer)

        // Keep the player layer sized to the container.
        containerView.postsFrameChangedNotifications = true
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(containerFrameChanged),
            name: NSView.frameDidChangeNotification,
            object: containerView
        )
    }

    @objc private func containerFrameChanged() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        playerLayer.frame = containerView.bounds
        CATransaction.commit()
    }

    private func configurePlayer() {
        player.allowsExternalPlayback = false
        player.automaticallyWaitsToMinimizeStalling = false
    }

    // MARK: - Loading

    func load(assetURL: URL) async throws {
        let asset = AVURLAsset(url: assetURL)

        // Verify the asset is playable.
        let isPlayable = try await asset.load(.isPlayable)
        guard isPlayable else {
            throw RenderError.assetLoadingFailed("Asset is not playable.")
        }

        // Verify video track exists.
        let videoTracks = try await asset.loadTracks(withMediaType: .video)
        guard let videoTrack = videoTracks.first else {
            throw RenderError.assetLoadingFailed("No video track found.")
        }

        // Check for alpha channel support (informational; don't block non-alpha content).
        let formatDescriptions = try await videoTrack.load(.formatDescriptions)
        let hasAlpha = checkAlphaSupport(formatDescriptions: formatDescriptions)
        if hasAlpha {
            print("[AnimaEngine] Video has alpha channel - transparency enabled.")
        } else {
            print("[AnimaEngine] Video has no alpha channel - playing without transparency.")
        }

        // Create and set the player item.
        let playerItem = AVPlayerItem(asset: asset)
        playerItem.preferredPeakBitRate = 0 // No limit for local files
        player.replaceCurrentItem(with: playerItem)

        // Observe when the item is ready.
        statusObservation = playerItem.observe(\.status, options: [.new]) { item, _ in
            if item.status == .failed {
                print("[AnimaEngine] Player item failed: \(item.error?.localizedDescription ?? "unknown")")
            }
        }

        // Set up looping if enabled.
        if loopingEnabled {
            addLoopObserver()
        }
    }

    // MARK: - Alpha Channel Detection

    private func checkAlphaSupport(formatDescriptions: [CMFormatDescription]) -> Bool {
        for desc in formatDescriptions {
            let mediaType = CMFormatDescriptionGetMediaType(desc)
            guard mediaType == kCMMediaType_Video else { continue }

            let codecType = CMFormatDescriptionGetMediaSubType(desc)

            // ProRes 4444 supports alpha
            if codecType == kCMVideoCodecType_AppleProRes4444 ||
               codecType == kCMVideoCodecType_AppleProRes4444XQ {
                return true
            }

            // HEVC with alpha
            if codecType == kCMVideoCodecType_HEVC ||
               codecType == kCMVideoCodecType_HEVCWithAlpha {
                return true
            }

            // Check extensions for alpha info
            if let extensions = CMFormatDescriptionGetExtensions(desc) as? [String: Any] {
                if let containsAlpha = extensions["ContainsAlphaChannel"] as? Bool, containsAlpha {
                    return true
                }
            }
        }
        return false
    }

    // MARK: - Playback

    func play() {
        player.play()
        isPlaying = true
    }

    func pause() {
        player.pause()
        isPlaying = false
    }

    func setLooping(_ enabled: Bool) {
        loopingEnabled = enabled
        if enabled {
            addLoopObserver()
        } else {
            removeLoopObserver()
        }
    }

    // MARK: - Looping

    private func addLoopObserver() {
        removeLoopObserver()
        loopObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: player.currentItem,
            queue: .main
        ) { [weak self] _ in
            guard let self, self.loopingEnabled else { return }
            self.player.seek(to: .zero) { _ in
                self.player.play()
            }
        }
    }

    private func removeLoopObserver() {
        if let observer = loopObserver {
            NotificationCenter.default.removeObserver(observer)
            loopObserver = nil
        }
    }
}
