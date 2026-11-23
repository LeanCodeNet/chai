// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Chai",
    platforms: [
        .macOS(.v13)
    ],
    targets: [
        .executableTarget(
            name: "Chai",
            path: "Sources/Chai",
            linkerSettings: [
                .linkedFramework("IOKit"),
                .linkedFramework("ServiceManagement")
            ]
        )
    ]
)
