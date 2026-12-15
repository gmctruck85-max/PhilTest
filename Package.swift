// swift-tools-version: 6.0
// Format xtool (compilation sous Linux) : une seule bibliothèque = l'app.
// project.yml (XcodeGen, build GitHub Actions) reste valide : il prend tout Sources/.

import PackageDescription

let package = Package(
    name: "PhilTest",
    platforms: [
        .iOS(.v16),
    ],
    products: [
        .library(name: "PhilTest", targets: ["PhilTest"]),
    ],
    targets: [
        .target(
            name: "PhilTest",
            path: "Sources/PhilTest",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
    ]
)
