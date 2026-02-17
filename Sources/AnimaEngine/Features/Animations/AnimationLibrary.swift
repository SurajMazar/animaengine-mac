import Foundation
import Combine

/// Manages the library of available animations.
/// Scans a designated directory for `.mov` files and their associated JSON metadata.
@MainActor
final class AnimationLibrary: ObservableObject {

    // MARK: - Published State

    @Published private(set) var animations: [AnimationEntry] = []
    @Published var selectedAnimation: AnimationEntry?

    // MARK: - Properties

    /// The directory where animations are stored.
    let animationsDirectory: URL

    /// Supported video file extensions.
    private let supportedExtensions = ["mov", "mp4", "m4v"]

    // MARK: - Init

    init(directory: URL? = nil) {
        if let directory {
            animationsDirectory = directory
        } else {
            let appSupport = FileManager.default.urls(
                for: .applicationSupportDirectory,
                in: .userDomainMask
            ).first!
            animationsDirectory = appSupport
                .appendingPathComponent("AnimaEngine")
                .appendingPathComponent("Animations")
        }

        ensureDirectoryExists()
        scanForAnimations()
    }

    // MARK: - Directory Management

    private func ensureDirectoryExists() {
        let fm = FileManager.default
        if !fm.fileExists(atPath: animationsDirectory.path) {
            do {
                try fm.createDirectory(at: animationsDirectory, withIntermediateDirectories: true)
                print("[AnimaEngine] Created animations directory: \(animationsDirectory.path)")
            } catch {
                print("[AnimaEngine] Failed to create animations directory: \(error)")
            }
        }
    }

    // MARK: - Scanning

    /// Scan the animations directory for .mov files and associated metadata JSON.
    func scanForAnimations() {
        animations = scanDirectory(animationsDirectory)
    }

    /// Scan a specific directory and return found animation entries.
    func scanDirectory(_ directory: URL) -> [AnimationEntry] {
        let fm = FileManager.default
        var entries: [AnimationEntry] = []

        guard let contents = try? fm.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else {
            return entries
        }

        let videoFiles = contents.filter { url in
            supportedExtensions.contains(url.pathExtension.lowercased())
        }

        for videoURL in videoFiles {
            let metadataURL = videoURL.deletingPathExtension().appendingPathExtension("json")
            let metadata = loadMetadata(from: metadataURL, fallbackName: videoURL.deletingPathExtension().lastPathComponent)

            let entry = AnimationEntry(
                metadata: metadata,
                fileURL: videoURL,
                metadataURL: fm.fileExists(atPath: metadataURL.path) ? metadataURL : nil
            )
            entries.append(entry)
        }

        return entries.sorted { $0.metadata.name < $1.metadata.name }
    }

    // MARK: - Metadata Loading

    private func loadMetadata(from url: URL, fallbackName: String) -> AnimationMetadata {
        guard FileManager.default.fileExists(atPath: url.path),
              let data = try? Data(contentsOf: url),
              let metadata = try? JSONDecoder().decode(AnimationMetadata.self, from: data) else {
            // Create default metadata if no JSON file exists.
            return AnimationMetadata(
                name: fallbackName.replacingOccurrences(of: "_", with: " ").capitalized,
                author: "Unknown",
                format: "standard",
                duration: 0,
                thumbnail: nil
            )
        }
        return metadata
    }

    // MARK: - Import

    /// Import an animation file into the library directory.
    func importAnimation(from sourceURL: URL) throws -> AnimationEntry {
        let fm = FileManager.default
        let destinationURL = animationsDirectory.appendingPathComponent(sourceURL.lastPathComponent)

        if fm.fileExists(atPath: destinationURL.path) {
            try fm.removeItem(at: destinationURL)
        }
        try fm.copyItem(at: sourceURL, to: destinationURL)

        let metadata = AnimationMetadata(
            name: sourceURL.deletingPathExtension().lastPathComponent.replacingOccurrences(of: "_", with: " ").capitalized,
            author: NSFullUserName(),
            format: "standard",
            duration: 0,
            thumbnail: nil
        )

        let entry = AnimationEntry(metadata: metadata, fileURL: destinationURL, metadataURL: nil)
        scanForAnimations()
        return entry
    }
}
