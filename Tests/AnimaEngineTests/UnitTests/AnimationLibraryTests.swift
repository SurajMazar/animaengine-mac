import Testing
import Foundation
@testable import AnimaEngine

@MainActor
@Suite("AnimationLibrary Tests")
struct AnimationLibraryTests {

    private func makeTempDir() -> URL {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("AnimaTest_\(UUID().uuidString)")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    // MARK: - Directory Tests

    @Test("Animations directory is created on init")
    func animationsDirectoryExists() {
        let dir = makeTempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let sut = AnimationLibrary(directory: dir)
        #expect(FileManager.default.fileExists(atPath: sut.animationsDirectory.path))
    }

    @Test("Custom directory is used")
    func customDirectoryIsUsed() {
        let dir = makeTempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let sut = AnimationLibrary(directory: dir)
        #expect(sut.animationsDirectory == dir)
    }

    // MARK: - Empty Directory Tests

    @Test("Empty directory returns no animations")
    func emptyDirectoryReturnsNoAnimations() {
        let dir = makeTempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let sut = AnimationLibrary(directory: dir)
        let animations = sut.scanDirectory(dir)
        #expect(animations.isEmpty)
    }

    // MARK: - Scanning Tests

    @Test("Scan finds .mov files")
    func scanFindsMovFiles() throws {
        let dir = makeTempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        let movURL = dir.appendingPathComponent("test_animation.mov")
        try "fake video data".write(to: movURL, atomically: true, encoding: .utf8)

        let sut = AnimationLibrary(directory: dir)
        let animations = sut.scanDirectory(dir)
        #expect(animations.count == 1)
        #expect(animations.first?.metadata.name == "Test Animation")
    }

    @Test("Scan finds .mp4 files")
    func scanFindsMp4Files() throws {
        let dir = makeTempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        let mp4URL = dir.appendingPathComponent("demo.mp4")
        try "fake mp4".write(to: mp4URL, atomically: true, encoding: .utf8)

        let sut = AnimationLibrary(directory: dir)
        let animations = sut.scanDirectory(dir)
        #expect(animations.count == 1)
    }

    @Test("Scan ignores non-video files")
    func scanIgnoresNonVideoFiles() throws {
        let dir = makeTempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        try "text".write(to: dir.appendingPathComponent("readme.txt"), atomically: true, encoding: .utf8)
        try "png".write(to: dir.appendingPathComponent("image.png"), atomically: true, encoding: .utf8)

        let sut = AnimationLibrary(directory: dir)
        let animations = sut.scanDirectory(dir)
        #expect(animations.isEmpty)
    }

    @Test("Scan finds multiple files")
    func scanFindsMultipleFiles() throws {
        let dir = makeTempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        for i in 1...5 {
            let url = dir.appendingPathComponent("animation_\(i).mov")
            try "data \(i)".write(to: url, atomically: true, encoding: .utf8)
        }

        let sut = AnimationLibrary(directory: dir)
        let animations = sut.scanDirectory(dir)
        #expect(animations.count == 5)
    }

    // MARK: - Metadata Tests

    @Test("Metadata JSON parsing")
    func metadataParsing() throws {
        let jsonData = """
        {
          "name": "Floating Cat",
          "author": "TestUser",
          "format": "hevc_alpha",
          "duration": 5.0,
          "thumbnail": "thumb.png"
        }
        """.data(using: .utf8)!

        let metadata = try JSONDecoder().decode(AnimationMetadata.self, from: jsonData)
        #expect(metadata.name == "Floating Cat")
        #expect(metadata.author == "TestUser")
        #expect(metadata.format == "hevc_alpha")
        #expect(metadata.duration == 5.0)
        #expect(metadata.thumbnail == "thumb.png")
        #expect(metadata.animationFormat == .hevcAlpha)
    }

    @Test("Metadata with minimal fields")
    func metadataMinimalFields() throws {
        let jsonData = """
        {
          "name": "Simple",
          "author": "Test",
          "format": "standard",
          "duration": 1.0
        }
        """.data(using: .utf8)!

        let metadata = try JSONDecoder().decode(AnimationMetadata.self, from: jsonData)
        #expect(metadata.thumbnail == nil)
        #expect(metadata.animationFormat == .standardVideo)
    }

    @Test("Metadata loaded from JSON file alongside .mov")
    func metadataWithJsonFile() throws {
        let dir = makeTempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        try "video data".write(to: dir.appendingPathComponent("cat_dance.mov"), atomically: true, encoding: .utf8)
        let json = """
        {"name":"Cat Dance","author":"ArtistName","format":"prores_4444","duration":3.5}
        """
        try json.write(to: dir.appendingPathComponent("cat_dance.json"), atomically: true, encoding: .utf8)

        let sut = AnimationLibrary(directory: dir)
        let animations = sut.scanDirectory(dir)
        #expect(animations.count == 1)
        #expect(animations.first?.metadata.name == "Cat Dance")
        #expect(animations.first?.metadata.author == "ArtistName")
        #expect(animations.first?.metadataURL != nil)
    }

    @Test("Fallback metadata when no JSON")
    func fallbackMetadataWhenNoJson() throws {
        let dir = makeTempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        try "data".write(to: dir.appendingPathComponent("sparkle_effect.mov"), atomically: true, encoding: .utf8)

        let sut = AnimationLibrary(directory: dir)
        let animations = sut.scanDirectory(dir)
        #expect(animations.first?.metadata.name == "Sparkle Effect")
        #expect(animations.first?.metadata.author == "Unknown")
        #expect(animations.first?.metadataURL == nil)
    }

    // MARK: - Animation Format Tests

    @Test("Format raw value mapping")
    func animationFormatMapping() {
        #expect(AnimationFormat(rawValue: "hevc_alpha") == .hevcAlpha)
        #expect(AnimationFormat(rawValue: "prores_4444") == .proRes4444)
        #expect(AnimationFormat(rawValue: "standard") == .standardVideo)
        #expect(AnimationFormat(rawValue: "unknown") == nil)
    }

    @Test("Format display names")
    func animationFormatDisplayNames() {
        #expect(AnimationFormat.hevcAlpha.displayName == "HEVC with Alpha")
        #expect(AnimationFormat.proRes4444.displayName == "ProRes 4444")
        #expect(AnimationFormat.standardVideo.displayName == "Standard Video")
    }

    // MARK: - Sorted Output Tests

    @Test("Scan results are sorted by name")
    func scanResultsAreSortedByName() throws {
        let dir = makeTempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        try "d".write(to: dir.appendingPathComponent("z_last.mov"), atomically: true, encoding: .utf8)
        try "d".write(to: dir.appendingPathComponent("a_first.mov"), atomically: true, encoding: .utf8)
        try "d".write(to: dir.appendingPathComponent("m_middle.mov"), atomically: true, encoding: .utf8)

        let sut = AnimationLibrary(directory: dir)
        let animations = sut.scanDirectory(dir)
        #expect(animations.count == 3)
        #expect(animations[0].metadata.name == "A First")
        #expect(animations[1].metadata.name == "M Middle")
        #expect(animations[2].metadata.name == "Z Last")
    }

    // MARK: - Refresh Tests

    @Test("Scan updates published property")
    func scanForAnimationsUpdatesPublishedProperty() throws {
        let dir = makeTempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        let sut = AnimationLibrary(directory: dir)
        #expect(sut.animations.isEmpty)

        try "data".write(to: dir.appendingPathComponent("new_animation.mov"), atomically: true, encoding: .utf8)
        sut.scanForAnimations()
        #expect(sut.animations.count == 1)
    }
}
