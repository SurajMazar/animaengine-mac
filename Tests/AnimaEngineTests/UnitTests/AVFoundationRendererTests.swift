import Testing
import AppKit
import AVFoundation
@testable import AnimaEngine

@Suite("AVFoundationRenderer Tests")
struct AVFoundationRendererTests {

    // MARK: - Initialization Tests

    @Test("Renderer creates player and view")
    func rendererCreatesPlayerAndView() {
        let sut = AVFoundationRenderer()
        #expect(sut.player != nil)
        #expect(sut.view != nil)
    }

    @Test("View has clear background")
    func viewHasClearBackground() {
        let sut = AVFoundationRenderer()
        let view = sut.view
        #expect(view.wantsLayer)
        #expect(view.layer?.backgroundColor == NSColor.clear.cgColor)
    }

    @Test("Initial state is not playing")
    func initialStateIsNotPlaying() {
        let sut = AVFoundationRenderer()
        #expect(!sut.isPlaying)
    }

    // MARK: - Play / Pause Tests

    @Test("Play sets isPlaying to true")
    func playSetsIsPlayingTrue() {
        let sut = AVFoundationRenderer()
        sut.play()
        #expect(sut.isPlaying)
    }

    @Test("Pause sets isPlaying to false")
    func pauseSetsIsPlayingFalse() {
        let sut = AVFoundationRenderer()
        sut.play()
        sut.pause()
        #expect(!sut.isPlaying)
    }

    @Test("Multiple play calls are safe")
    func multiplePlayCalls() {
        let sut = AVFoundationRenderer()
        sut.play()
        sut.play()
        #expect(sut.isPlaying)
    }

    @Test("Pause without play is safe")
    func pauseWithoutPlay() {
        let sut = AVFoundationRenderer()
        sut.pause()
        #expect(!sut.isPlaying)
    }

    // MARK: - Looping Tests

    @Test("Set looping true is safe")
    func setLoopingTrue() {
        let sut = AVFoundationRenderer()
        sut.setLooping(true)
        // No crash expected
    }

    @Test("Set looping false is safe")
    func setLoopingFalse() {
        let sut = AVFoundationRenderer()
        sut.setLooping(true)
        sut.setLooping(false)
    }

    @Test("Toggle looping repeatedly is safe")
    func loopingToggle() {
        let sut = AVFoundationRenderer()
        sut.setLooping(true)
        sut.setLooping(false)
        sut.setLooping(true)
    }

    // MARK: - Load Tests

    @Test("Load invalid URL throws or handles gracefully")
    func loadInvalidURL() async {
        let sut = AVFoundationRenderer()
        let invalidURL = URL(fileURLWithPath: "/nonexistent/file.mov")
        do {
            try await sut.load(assetURL: invalidURL)
        } catch {
            // Expected for invalid files
        }
    }

    @Test("Load fake file handles gracefully")
    func loadFakeFile() async throws {
        let sut = AVFoundationRenderer()
        let tempDir = FileManager.default.temporaryDirectory
        let tempURL = tempDir.appendingPathComponent("test_\(UUID().uuidString).mov")
        try "not a real video".write(to: tempURL, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: tempURL) }

        do {
            try await sut.load(assetURL: tempURL)
        } catch {
            // Expected to fail since it's not a real video
            #expect(error != nil)
        }
    }

    // MARK: - RenderEngine Protocol Conformance

    @Test("Conforms to RenderEngine protocol")
    func conformsToRenderEngine() {
        let sut = AVFoundationRenderer()
        let engine: any RenderEngine = sut
        #expect(engine.view != nil)
        #expect(!engine.isPlaying)
    }
}
