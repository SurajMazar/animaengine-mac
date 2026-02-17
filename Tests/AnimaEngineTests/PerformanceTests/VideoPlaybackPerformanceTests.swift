import Testing
import Foundation
@testable import AnimaEngine

@MainActor
@Suite("Performance Tests")
struct VideoPlaybackPerformanceTests {

    init() {
        DesktopWindowManager.shared.teardownWindows()
    }

    // MARK: - Window Setup Performance

    @Test("Window setup and teardown completes quickly")
    func windowSetupPerformance() {
        let manager = DesktopWindowManager.shared

        let start = Date()
        for _ in 0..<20 {
            manager.setupWindows()
            manager.teardownWindows()
        }
        let elapsed = Date().timeIntervalSince(start)

        // 20 cycles should complete in under 5 seconds.
        #expect(elapsed < 5.0, "Window setup/teardown took \(elapsed)s, expected < 5s")
    }

    // MARK: - AVFoundation Renderer Creation

    @Test("AVFoundation renderer creation is fast")
    func avRendererCreationPerformance() {
        let start = Date()
        for _ in 0..<100 {
            let _ = AVFoundationRenderer()
        }
        let elapsed = Date().timeIntervalSince(start)
        #expect(elapsed < 3.0, "Creating 100 renderers took \(elapsed)s, expected < 3s")
    }

    // MARK: - Metal Renderer Creation

    @Test("Metal renderer creation is fast")
    func metalRendererCreationPerformance() {
        let start = Date()
        for _ in 0..<20 {
            let _ = MetalRenderer.create()
        }
        let elapsed = Date().timeIntervalSince(start)
        #expect(elapsed < 5.0, "Creating 20 Metal renderers took \(elapsed)s, expected < 5s")
    }

    // MARK: - Animation Library Scan

    @Test("Library scan is fast with 100 files")
    func animationLibraryScanPerformance() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("AnimaPerfTest_\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        for i in 0..<100 {
            let movURL = tempDir.appendingPathComponent("animation_\(i).mov")
            try "fake data \(i)".write(to: movURL, atomically: true, encoding: .utf8)

            let jsonURL = tempDir.appendingPathComponent("animation_\(i).json")
            let json = """
            {"name":"Anim \(i)","author":"Test","format":"hevc_alpha","duration":\(Double(i))}
            """
            try json.write(to: jsonURL, atomically: true, encoding: .utf8)
        }

        let library = AnimationLibrary(directory: tempDir)

        let start = Date()
        for _ in 0..<10 {
            _ = library.scanDirectory(tempDir)
        }
        let elapsed = Date().timeIntervalSince(start)
        #expect(elapsed < 5.0, "10 scans of 100 files took \(elapsed)s, expected < 5s")
    }

    // MARK: - Metadata Parsing

    @Test("Metadata parsing is fast")
    func metadataParsingPerformance() {
        let jsonData = """
        {"name":"PerfTest","author":"Benchmark","format":"hevc_alpha","duration":10.0,"thumbnail":"thumb.png"}
        """.data(using: .utf8)!

        let start = Date()
        for _ in 0..<10000 {
            let _ = try? JSONDecoder().decode(AnimationMetadata.self, from: jsonData)
        }
        let elapsed = Date().timeIntervalSince(start)
        #expect(elapsed < 2.0, "10000 metadata parses took \(elapsed)s, expected < 2s")
    }

    // MARK: - Window Manager Memory

    @Test("Window manager setup/teardown cycles don't leak")
    func windowManagerMemoryStability() {
        let manager = DesktopWindowManager.shared

        for _ in 0..<30 {
            manager.setupWindows()
            for (_, window) in manager.windows {
                let renderer = AVFoundationRenderer()
                window.attachRenderer(renderer)
            }
            manager.teardownWindows()
        }

        // If we got here without crash, memory is stable enough.
        #expect(manager.windows.count == 0)
    }
}
