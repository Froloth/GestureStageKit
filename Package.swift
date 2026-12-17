// swift-tools-version:6.2
// GestureStageKit: Standalone GPL-3.0 Swift Package providing:
// - ViewInspector: Zero-GestureKit-dependency 3D Metal view hierarchy inspector (retaining original MIT notices)
// - SimulatorStageUI: 2D multi-touch IOSurface screen mirror, .devicechrome bezel renderer,
//   iPhone Duo 31-bone 3D foldable stage, gesture preview canvas, AX/Vision stage models, and SimulatorViewInspectorHost
// - GestureStageKit: Umbrella module re-exporting SimulatorStageUI and ViewInspector
import Foundation
import PackageDescription

let skipGestureKit = Context.environment["GESTUREKIT_SKIP"] == "1"

let isManagedCheckout = Context.packageDirectory.contains("/.build/checkouts/")
    || Context.packageDirectory.contains("/SourcePackages/checkouts/")
let forceRemote = Context.environment["GESTUREHUB_FORCE_REMOTE"] == "1"

let gestureKitLocalPath: String? = {
    if let path = Context.environment["GESTUREKIT_PATH"], !path.isEmpty {
        return path
    }
    guard !isManagedCheckout, !forceRemote else { return nil }
    let sibling = URL(fileURLWithPath: Context.packageDirectory)
        .deletingLastPathComponent()
        .appendingPathComponent("GestureKit/Package.swift").path
    if FileManager.default.fileExists(atPath: sibling) {
        return "../GestureKit"
    }
    return nil
}()

let gestureKitDependency: Package.Dependency = {
    if let path = gestureKitLocalPath {
        return .package(path: path)
    }
    return .package(url: "https://github.com/Froloth/GestureKit.git", from: "2.3.0")
}()

let gestureKitPackageName: String = {
    guard let path = gestureKitLocalPath else { return "GestureKit" }
    let parts = path.split(separator: "/").filter { !$0.isEmpty && $0 != "." }
    if let last = parts.last, last != ".." {
        return String(last)
    }
    return "GestureKit"
}()

var products: [Product] = [
    .library(name: "ViewInspector", targets: ["ViewInspector"]),
]

var dependencies: [Package.Dependency] = []

var targets: [Target] = [
    .target(
        name: "ViewInspector",
        path: "Sources/ViewInspector",
        // Copied verbatim as one directory: capture.py locates its siblings by relative path.
        resources: [.copy("Resources/view-capture")],
        swiftSettings: [.swiftLanguageMode(.v5)],
        linkerSettings: [
            .linkedFramework("AppKit"),
            .linkedFramework("Metal"),
            .linkedFramework("MetalKit"),
            .linkedFramework("Security"),
        ]
    ),
    .testTarget(
        name: "ViewInspectorTests",
        dependencies: ["ViewInspector"],
        path: "Tests/ViewInspectorTests",
        swiftSettings: [.swiftLanguageMode(.v5)]
    ),
]

if !skipGestureKit {
    products.append(contentsOf: [
        .library(name: "SimulatorStageUI", targets: ["SimulatorStageUI"]),
        .library(name: "GestureStageKit", targets: ["GestureStageKit"]),
    ])
    dependencies.append(gestureKitDependency)
    targets.append(contentsOf: [
        .target(
            name: "SimulatorStageUI",
            dependencies: [
                "ViewInspector",
                .product(name: "GestureKit", package: gestureKitPackageName),
            ],
            path: "Sources/SimulatorStageUI",
            swiftSettings: [.swiftLanguageMode(.v5)],
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("SceneKit"),
                .linkedFramework("Metal"),
                .linkedFramework("QuartzCore"),
                .linkedFramework("CoreImage"),
                .linkedFramework("IOSurface"),
            ]
        ),
        .target(
            name: "GestureStageKit",
            dependencies: ["SimulatorStageUI", "ViewInspector"],
            path: "Sources/GestureStageKit",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(
            name: "SimulatorStageUITests",
            dependencies: ["GestureStageKit", "SimulatorStageUI", "ViewInspector"],
            path: "Tests/SimulatorStageUITests",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
    ])
}

let package = Package(
    name: "GestureStageKit",
    platforms: [.macOS(.v15)],
    products: products,
    dependencies: dependencies,
    targets: targets
)
