// swift-tools-version: 6.0
import PackageDescription

/// The FoodSafe code in the layers of `03-ENGINEERING/ARCHITECTURE.md` §2:
/// four layers, the fakes of the debug wiring, and one test target per layer.
/// Every target uses the Swift 6 language mode, and a layer depends only on
/// itself and the layers to its left.
let package = Package(
    name: "FoodSafeKit",
    platforms: [
        .iOS("26.1"),
        // The host line lets `swift test` run the Core tests on the runner
        // (ARCHITECTURE §2; settled by the first CI run of T-00).
        .macOS(.v14),
    ],
    products: [
        .library(name: "FoodSafeCore", targets: ["FoodSafeCore"]),
        .library(name: "FoodSafeData", targets: ["FoodSafeData"]),
        .library(name: "FoodSafeServices", targets: ["FoodSafeServices"]),
        .library(name: "FoodSafeFeatures", targets: ["FoodSafeFeatures"]),
        .library(name: "FoodSafeFakes", targets: ["FoodSafeFakes"]),
    ],
    targets: [
        .target(name: "FoodSafeCore"),
        .target(name: "FoodSafeData", dependencies: ["FoodSafeCore"]),
        .target(name: "FoodSafeServices", dependencies: ["FoodSafeCore", "FoodSafeData"]),
        .target(name: "FoodSafeFeatures", dependencies: ["FoodSafeCore", "FoodSafeData", "FoodSafeServices"]),
        .target(name: "FoodSafeFakes", dependencies: ["FoodSafeCore", "FoodSafeData", "FoodSafeServices"]),
        .testTarget(
            name: "FoodSafeCoreTests",
            dependencies: ["FoodSafeCore"],
            resources: [.copy("Fixtures")]
        ),
        .testTarget(
            name: "FoodSafeDataTests",
            dependencies: ["FoodSafeCore", "FoodSafeData"],
            resources: [.copy("Fixtures")]
        ),
        .testTarget(
            name: "FoodSafeServicesTests",
            dependencies: ["FoodSafeCore", "FoodSafeData", "FoodSafeServices", "FoodSafeFakes"]
        ),
        .testTarget(
            name: "FoodSafeFeaturesTests",
            dependencies: ["FoodSafeCore", "FoodSafeData", "FoodSafeServices", "FoodSafeFeatures", "FoodSafeFakes"]
        ),
    ],
    swiftLanguageModes: [.v6]
)
