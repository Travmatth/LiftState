// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LiftStateCore",
    platforms: [
        .iOS(.v17),
        .watchOS(.v10),
        .macOS(.v14)
    ],
    products: [.library(name: "LiftState", targets: ["LiftState"])],
    targets: [
        .target(name: "LiftState", path: "Shared", exclude: [
            "Models/WorkoutActivityAttributes.swift",
            "Services"
        ], sources: [
            "Models/WorkoutModels.swift",
            "Engine/WorkoutSession.swift"
        ]),
        .testTarget(name: "LiftStateTests", dependencies: ["LiftState"], path: "LiftStateTests")
    ]
)
