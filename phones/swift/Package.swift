// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "kanti-tts",
    platforms: [
        .iOS(.v13),
        .macOS(.v11),
        .tvOS(.v13),
        .watchOS(.v6),
        .visionOS(.v1)
    ],
    products: [
        .library(
            name: "KantiTTS",
            targets: ["KantiTTS"]
        )
    ],
    targets: [
        .target(
            name: "CKanti",
            path: "Sources/CKanti",
            exclude: [
                "engine/kt.c",
                "engine/g2p.c"
            ],
            sources: [
                "ckanti_kt.c",
                "ckanti_g2p.c"
            ],
            publicHeadersPath: "include",
            cSettings: [
                .define("KT_WEIGHTS", to: "\"kt_weights.h\""),
                .headerSearchPath("engine")
            ]
        ),
        .target(
            name: "KantiTTS",
            dependencies: ["CKanti"],
            path: "Sources/KantiTTS",
            linkerSettings: [
                .linkedFramework("AVFoundation")
            ]
        ),
        .testTarget(
            name: "KantiTTSTests",
            dependencies: ["KantiTTS"],
            path: "Tests/KantiTTSTests"
        )
    ],
    cLanguageStandard: .c99
)
