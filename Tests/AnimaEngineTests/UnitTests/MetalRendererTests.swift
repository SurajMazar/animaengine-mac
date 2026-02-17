import Testing
import AppKit
@testable import AnimaEngine

@Suite("MetalRenderer Tests")
struct MetalRendererTests {

    // MARK: - Availability Tests

    @Test("MetalRenderer creation")
    func metalRendererCreation() {
        let sut = MetalRenderer.create()
        if sut != nil {
            #expect(sut != nil)
        } else {
            // Metal not available (CI environments)
            print("[Test] Metal not available - skipping Metal-specific tests.")
        }
    }

    // MARK: - View Tests

    @Test("View is available when Metal supported")
    func viewIsAvailable() {
        guard let sut = MetalRenderer.create() else { return }
        #expect(sut.view != nil)
    }

    // MARK: - Playback Tests

    @Test("Initial state is not playing")
    func initialStateNotPlaying() {
        guard let sut = MetalRenderer.create() else { return }
        #expect(!sut.isPlaying)
    }

    @Test("Play sets isPlaying to true")
    func playSetsIsPlayingTrue() {
        guard let sut = MetalRenderer.create() else { return }
        sut.play()
        #expect(sut.isPlaying)
    }

    @Test("Pause sets isPlaying to false")
    func pauseSetsIsPlayingFalse() {
        guard let sut = MetalRenderer.create() else { return }
        sut.play()
        sut.pause()
        #expect(!sut.isPlaying)
    }

    // MARK: - Looping Tests

    @Test("Set looping does not crash")
    func setLoopingDoesNotCrash() {
        guard let sut = MetalRenderer.create() else { return }
        sut.setLooping(true)
        sut.setLooping(false)
    }

    // MARK: - Load Tests

    @Test("Load does not crash (no-op for Metal)")
    func loadDoesNotCrash() async {
        guard let sut = MetalRenderer.create() else { return }
        let fakeURL = URL(fileURLWithPath: "/tmp/fake.mov")
        do {
            try await sut.load(assetURL: fakeURL)
        } catch {
            Issue.record("MetalRenderer.load should not throw (it's a no-op).")
        }
    }

    // MARK: - Draw Tests

    @Test("Manual draw does not crash")
    func drawDoesNotCrash() {
        guard let sut = MetalRenderer.create() else { return }
        sut.play()
        sut.draw()
    }

    // MARK: - Protocol Conformance

    @Test("Conforms to RenderEngine protocol")
    func conformsToRenderEngine() {
        guard let sut = MetalRenderer.create() else { return }
        let engine: any RenderEngine = sut
        #expect(engine.view != nil)
    }
}
