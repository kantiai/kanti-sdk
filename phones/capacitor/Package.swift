// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    // The Capacitor command looks for a package and a product with exactly this name.
    name: "KantiaiCapacitorKantiTts",
    platforms: [.iOS(.v13)],
    products: [.library(name: "KantiaiCapacitorKantiTts", targets: ["KantiTtsPlugin"])],
    // Capacitor 6, 7 and 8. The Capacitor 9 command replaces this line with its own package and raises the iOS version.
    dependencies: [
        .package(url: "https://github.com/ionic-team/capacitor-swift-pm.git", "6.0.0"..<"9.0.0")
    ],
    targets: [
        .target(
            name: "CKantiCap",
            path: "ios/Sources/CKantiCap",
            exclude: ["engine/kt.c", "engine/g2p.c"],
            sources: ["ckanti_kt.c", "ckanti_g2p.c"],
            publicHeadersPath: "include",
            cSettings: [
                .define("KT_WEIGHTS", to: "\"kt_weights.h\""),
                .headerSearchPath("engine")
            ]
        ),
        .target(
            name: "KantiTtsPlugin",
            dependencies: [
                "CKantiCap",
                .product(name: "Capacitor", package: "capacitor-swift-pm"),
                .product(name: "Cordova", package: "capacitor-swift-pm")
            ],
            path: "ios/Sources/KantiTtsPlugin",
            linkerSettings: [.linkedFramework("AVFoundation")]
        )
    ],
    cLanguageStandard: .c99
)
