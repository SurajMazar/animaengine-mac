import Foundation

/// Supported video formats for desktop animations.
enum AnimationFormat: String, Codable, CaseIterable {
    case hevcAlpha = "hevc_alpha"
    case proRes4444 = "prores_4444"
    case standardVideo = "standard"

    var displayName: String {
        switch self {
        case .hevcAlpha: return "HEVC with Alpha"
        case .proRes4444: return "ProRes 4444"
        case .standardVideo: return "Standard Video"
        }
    }
}

/// Metadata model for an animation asset. Stored as a JSON file alongside the .mov file.
struct AnimationMetadata: Codable, Identifiable, Equatable {
    var id: String { name }

    let name: String
    let author: String
    let format: String
    let duration: Double
    let thumbnail: String?

    /// Computed property to get the typed format.
    var animationFormat: AnimationFormat {
        AnimationFormat(rawValue: format) ?? .standardVideo
    }

    static func == (lhs: AnimationMetadata, rhs: AnimationMetadata) -> Bool {
        lhs.name == rhs.name && lhs.author == rhs.author
    }
}

/// Represents a complete animation entry: metadata + file path.
struct AnimationEntry: Identifiable, Equatable {
    let id = UUID()
    let metadata: AnimationMetadata
    let fileURL: URL
    let metadataURL: URL?

    static func == (lhs: AnimationEntry, rhs: AnimationEntry) -> Bool {
        lhs.id == rhs.id
    }
}
