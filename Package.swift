// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "AnimaEngine",
    platforms: [
        .macOS(.v15)
    ],
    targets: [
        .executableTarget(
            name: "AnimaEngine",
            path: "Sources/AnimaEngine",
            exclude: ["Resources/Info.plist"],
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ],
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("CoreMedia"),
                .linkedFramework("Metal"),
                .linkedFramework("MetalKit"),
                .linkedFramework("QuartzCore"),
                .linkedFramework("ServiceManagement")
            ]
        ),
        .testTarget(
            name: "AnimaEngineTests",
            dependencies: ["AnimaEngine"],
            path: "Tests/AnimaEngineTests",
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        )
    ]
)
