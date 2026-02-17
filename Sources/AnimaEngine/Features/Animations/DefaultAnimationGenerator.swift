import AVFoundation
import CoreGraphics
import CoreImage
import AppKit

/// Generates a built-in default animation (.mov with transparency) so the app has
/// something to display on first launch without requiring the user to supply assets.
/// Creates an animated particle/orb scene rendered via Core Graphics into a ProRes 4444 movie.
final class DefaultAnimationGenerator {

    struct Config {
        var width: Int = 640
        var height: Int = 640
        var fps: Int = 30
        var durationSeconds: Double = 6.0
        var particleCount: Int = 10
    }

    // MARK: - Public

    /// Generate the default animation file at the given URL.
    /// Returns the URL on success, nil on failure.
    static func generate(at url: URL, config: Config = Config()) async -> URL? {
        let generator = DefaultAnimationGenerator(config: config)
        do {
            try await generator.write(to: url)
            print("[AnimaEngine] Default animation generated at: \(url.path)")
            return url
        } catch {
            print("[AnimaEngine] Failed to generate default animation: \(error)")
            return nil
        }
    }

    // MARK: - Private

    private let config: Config

    private init(config: Config) {
        self.config = config
    }

    private func write(to url: URL) async throws {
        // Remove existing file.
        try? FileManager.default.removeItem(at: url)

        let writer = try AVAssetWriter(outputURL: url, fileType: .mov)

        let videoSettings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.proRes4444,
            AVVideoWidthKey: config.width,
            AVVideoHeightKey: config.height
        ]

        let writerInput = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
        writerInput.expectsMediaDataInRealTime = false

        let sourcePixelAttributes: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: config.width,
            kCVPixelBufferHeightKey as String: config.height
        ]

        let adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: writerInput,
            sourcePixelBufferAttributes: sourcePixelAttributes
        )

        writer.add(writerInput)
        writer.startWriting()
        writer.startSession(atSourceTime: .zero)

        let totalFrames = Int(config.durationSeconds * Double(config.fps))

        for frameIndex in 0..<totalFrames {
            while !writerInput.isReadyForMoreMediaData {
                try await Task.sleep(nanoseconds: 10_000_000) // 10ms
            }

            let presentationTime = CMTime(value: CMTimeValue(frameIndex), timescale: CMTimeScale(config.fps))

            guard let pixelBuffer = createFrame(
                index: frameIndex,
                totalFrames: totalFrames,
                pool: adaptor.pixelBufferPool
            ) else {
                continue
            }

            adaptor.append(pixelBuffer, withPresentationTime: presentationTime)
        }

        writerInput.markAsFinished()
        await writer.finishWriting()

        if writer.status == .failed {
            throw writer.error ?? RenderError.assetLoadingFailed("Unknown writer error")
        }
    }

    // MARK: - Frame Rendering

    private func createFrame(index: Int, totalFrames: Int, pool: CVPixelBufferPool?) -> CVPixelBuffer? {
        var pixelBuffer: CVPixelBuffer?

        if let pool = pool {
            CVPixelBufferPoolCreatePixelBuffer(nil, pool, &pixelBuffer)
        } else {
            let attrs: [String: Any] = [
                kCVPixelBufferCGImageCompatibilityKey as String: true,
                kCVPixelBufferCGBitmapContextCompatibilityKey as String: true
            ]
            CVPixelBufferCreate(
                nil,
                config.width, config.height,
                kCVPixelFormatType_32BGRA,
                attrs as CFDictionary,
                &pixelBuffer
            )
        }

        guard let buffer = pixelBuffer else { return nil }

        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }

        guard let baseAddress = CVPixelBufferGetBaseAddress(buffer) else { return nil }
        let bytesPerRow = CVPixelBufferGetBytesPerRow(buffer)

        guard let context = CGContext(
            data: baseAddress,
            width: config.width,
            height: config.height,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        ) else { return nil }

        drawFrame(in: context, frameIndex: index, totalFrames: totalFrames)

        return buffer
    }

    private func drawFrame(in ctx: CGContext, frameIndex: Int, totalFrames: Int) {
        let w = CGFloat(config.width)
        let h = CGFloat(config.height)
        let t = CGFloat(frameIndex) / CGFloat(totalFrames) * 2.0 * .pi

        // Clear to fully transparent.
        ctx.clear(CGRect(x: 0, y: 0, width: w, height: h))

        // Draw animated glowing orbs.
        for i in 0..<config.particleCount {
            let fi = CGFloat(i)
            let phase = fi * 2.0 * .pi / CGFloat(config.particleCount)

            let speed = 0.6 + fi * 0.08
            let cx = w * 0.5 + w * 0.3 * cos(t * speed + phase)
            let cy = h * 0.5 + h * 0.3 * sin(t * speed * 0.7 + phase * 1.3)

            let baseRadius: CGFloat = 20 + 10 * sin(t * 2 + fi)
            let hue = fmod(fi / CGFloat(config.particleCount) + CGFloat(frameIndex) / CGFloat(totalFrames) * 0.3, 1.0)

            let color = NSColor(hue: hue, saturation: 0.8, brightness: 1.0, alpha: 1.0)
            let components = color.cgColor.components ?? [1, 1, 1, 1]
            let r = components.count > 0 ? components[0] : 1
            let g = components.count > 1 ? components[1] : 1
            let b = components.count > 2 ? components[2] : 1

            // Outer glow (large, faint).
            drawGlow(ctx: ctx, cx: cx, cy: cy, radius: baseRadius * 3.0,
                     r: r, g: g, b: b, alpha: 0.08)

            // Mid glow.
            drawGlow(ctx: ctx, cx: cx, cy: cy, radius: baseRadius * 1.8,
                     r: r, g: g, b: b, alpha: 0.2)

            // Core orb.
            drawGlow(ctx: ctx, cx: cx, cy: cy, radius: baseRadius,
                     r: r, g: g, b: b, alpha: 0.7)

            // Bright center.
            drawGlow(ctx: ctx, cx: cx, cy: cy, radius: baseRadius * 0.3,
                     r: 1, g: 1, b: 1, alpha: 0.9)
        }

        // Draw connecting lines between nearby orbs.
        ctx.setLineCap(.round)
        for i in 0..<config.particleCount {
            for j in (i + 1)..<config.particleCount {
                let fi = CGFloat(i), fj = CGFloat(j)
                let phaseI = fi * 2.0 * .pi / CGFloat(config.particleCount)
                let phaseJ = fj * 2.0 * .pi / CGFloat(config.particleCount)

                let speedI = 0.6 + fi * 0.08
                let speedJ = 0.6 + fj * 0.08

                let x1 = w * 0.5 + w * 0.3 * cos(t * speedI + phaseI)
                let y1 = h * 0.5 + h * 0.3 * sin(t * speedI * 0.7 + phaseI * 1.3)
                let x2 = w * 0.5 + w * 0.3 * cos(t * speedJ + phaseJ)
                let y2 = h * 0.5 + h * 0.3 * sin(t * speedJ * 0.7 + phaseJ * 1.3)

                let dist = hypot(x2 - x1, y2 - y1)
                let maxDist = w * 0.35

                if dist < maxDist {
                    let alpha = (1.0 - dist / maxDist) * 0.15
                    let hue = fmod((fi + fj) / CGFloat(config.particleCount * 2), 1.0)
                    let lineColor = NSColor(hue: hue, saturation: 0.6, brightness: 1.0, alpha: alpha)

                    ctx.setStrokeColor(lineColor.cgColor)
                    ctx.setLineWidth(1.5)
                    ctx.move(to: CGPoint(x: x1, y: y1))
                    ctx.addLine(to: CGPoint(x: x2, y: y2))
                    ctx.strokePath()
                }
            }
        }
    }

    private func drawGlow(ctx: CGContext, cx: CGFloat, cy: CGFloat, radius: CGFloat,
                          r: CGFloat, g: CGFloat, b: CGFloat, alpha: CGFloat) {
        let colors = [
            CGColor(red: r, green: g, blue: b, alpha: alpha),
            CGColor(red: r, green: g, blue: b, alpha: 0)
        ]
        guard let gradient = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: colors as CFArray,
            locations: [0, 1]
        ) else { return }

        ctx.drawRadialGradient(
            gradient,
            startCenter: CGPoint(x: cx, y: cy), startRadius: 0,
            endCenter: CGPoint(x: cx, y: cy), endRadius: radius,
            options: []
        )
    }
}
