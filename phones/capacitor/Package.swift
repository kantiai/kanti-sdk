// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "KantiTtsCapacitor",
    platforms: [.iOS(.v13)],
    products: [
        .library(
            name: "KantiTtsCapacitor",
            targets: ["KantiTtsPlugin"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/ionic-team/capacitor-swift-pm.git", from: "6.0.0")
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
