import SwiftUI
import AppKit

/// SwiftUI wrapper for any `RenderEngine` view.
/// Uses `NSViewRepresentable` to bridge AppKit rendering into SwiftUI.
struct VideoPlayerView: NSViewRepresentable {
    let renderer: any RenderEngine

    func makeNSView(context: Context) -> NSView {
        let renderView = renderer.view
        renderView.wantsLayer = true
        renderView.layer?.backgroundColor = NSColor.clear.cgColor
        return renderView
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        // Layout updates are handled by autoresizing masks.
    }
}

/// A preview-friendly wrapper that creates an AVFoundation renderer.
struct VideoPreviewView: NSViewRepresentable {
    let url: URL

    func makeNSView(context: Context) -> NSView {
        let renderer = AVFoundationRenderer()
        let containerView = renderer.view
        containerView.wantsLayer = true

        Task {
            try? await renderer.load(assetURL: url)
            renderer.setLooping(true)
            renderer.play()
        }

        return containerView
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}
