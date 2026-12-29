// swift-tools-version: 5.9
// Only for the quick checks on Linux: the rules in Sources/Core and their tests.
// The app itself is described in project.yml.
import PackageDescription

let package = Package(
    name: "KoLensRules",
    targets: [
        .target(name: "KoLens", path: "Sources/Core"),
        .testTarget(
            name: "KoLensRuleTests",
            dependencies: ["KoLens"],
            path: "Tests",
            exclude: [
                "PipelineTests.swift", "ForeignScreenTests.swift", "LanguageDetectorTests.swift", "RecognizerTests.swift",
                "RetryTests.swift",
            ]
        ),
    ]
)
