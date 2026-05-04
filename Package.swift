// swift-tools-version: 5.4

import PackageDescription

let package = Package(
    name: "PT3",
    platforms: [
        .iOS("17.0"),
        .watchOS("10.0"),
        .macOS("14.0")
    ],
    pkgConfig: nil,
    providers: nil,
    products: [
        .executable(name: "PT3MacPreviewApp", targets: ["PT3MacPreviewApp"]),
        .library(name: "PT3Core", targets: ["PT3Core"]),
        .library(name: "PT3AppUI", targets: ["PT3AppUI"]),
        .library(name: "PT3HealthKitIntegration", targets: ["PT3HealthKitIntegration"]),
        .library(name: "PT3WatchApp", targets: ["PT3WatchApp"]),
        .library(name: "PT3TestingSupport", targets: ["PT3TestingSupport"]),
        .library(name: "HypertrophyScienceKit", targets: ["HypertrophyScienceKit"]),
        .library(name: "ExerciseBiomechanicsSeedKit", targets: ["ExerciseBiomechanicsSeedKit"]),
        .library(name: "AdaptiveTrainingOS", targets: ["AdaptiveTrainingOS"]),
        .library(name: "PersonalizedLearningKit", targets: ["PersonalizedLearningKit"]),
        .library(name: "StrongImportKit", targets: ["StrongImportKit"]),
        .library(name: "SupabaseSyncKit", targets: ["SupabaseSyncKit"]),
        .library(name: "ServerAnalysisKit", targets: ["ServerAnalysisKit"])
    ],
    dependencies: [],
    targets: [
        .executableTarget(name: "PT3MacPreviewApp", dependencies: ["PT3AppUI"]),
        .target(name: "PT3Core"),
        .target(name: "PT3AppUI", dependencies: ["PT3Core", "PT3HealthKitIntegration", "StrongImportKit", "SupabaseSyncKit"]),
        .target(name: "PT3HealthKitIntegration", dependencies: ["PT3Core"]),
        .target(name: "PT3WatchApp", dependencies: ["PT3Core"]),
        .target(name: "PT3TestingSupport", dependencies: ["PT3Core"]),
        .target(name: "HypertrophyScienceKit", dependencies: ["PT3Core"]),
        .target(
            name: "ExerciseBiomechanicsSeedKit",
            dependencies: ["PT3Core", "HypertrophyScienceKit"],
            resources: [.process("SeedData")]
        ),
        .target(
            name: "AdaptiveTrainingOS",
            dependencies: ["PT3Core", "HypertrophyScienceKit", "ExerciseBiomechanicsSeedKit", "PT3HealthKitIntegration"]
        ),
        .target(
            name: "PersonalizedLearningKit",
            dependencies: ["PT3Core", "HypertrophyScienceKit", "AdaptiveTrainingOS", "ExerciseBiomechanicsSeedKit"]
        ),
        .target(
            name: "StrongImportKit",
            dependencies: ["PT3Core"]
        ),
        .target(
            name: "SupabaseSyncKit",
            dependencies: ["PT3Core", "AdaptiveTrainingOS", "PersonalizedLearningKit"]
        ),
        .target(
            name: "ServerAnalysisKit",
            dependencies: ["PT3Core", "SupabaseSyncKit"]
        ),
        .testTarget(name: "PT3CoreTests", dependencies: ["PT3Core", "PT3HealthKitIntegration", "PT3TestingSupport"]),
        .testTarget(name: "HypertrophyScienceKitTests", dependencies: ["HypertrophyScienceKit", "PT3Core"]),
        .testTarget(name: "ExerciseBiomechanicsSeedKitTests", dependencies: ["ExerciseBiomechanicsSeedKit", "PT3Core", "HypertrophyScienceKit"]),
        .testTarget(name: "AdaptiveTrainingOSTests", dependencies: ["AdaptiveTrainingOS", "PT3Core", "HypertrophyScienceKit", "ExerciseBiomechanicsSeedKit"]),
        .testTarget(name: "PersonalizedLearningKitTests", dependencies: ["PersonalizedLearningKit", "PT3Core", "HypertrophyScienceKit", "AdaptiveTrainingOS"]),
        .testTarget(name: "StrongImportKitTests", dependencies: ["StrongImportKit", "PT3Core"]),
        .testTarget(name: "SupabaseSyncKitTests", dependencies: ["SupabaseSyncKit", "PT3Core", "AdaptiveTrainingOS", "PersonalizedLearningKit"]),
        .testTarget(name: "ServerAnalysisKitTests", dependencies: ["ServerAnalysisKit", "SupabaseSyncKit", "PT3Core"]),
        .testTarget(name: "PT3AppUITests", dependencies: ["PT3AppUI", "PT3Core"])
    ]
)
