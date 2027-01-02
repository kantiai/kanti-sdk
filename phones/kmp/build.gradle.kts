plugins {
    id("org.jetbrains.kotlin.multiplatform") version "2.1.20"
    id("com.android.library") version "8.11.0"
    id("maven-publish")
}

group = "com.kantiai"
version = "1.1.0"

// The 50 reference sentences as Kotlin source, so that the same test runs on the JVM and on an iPhone simulator.
val proof by tasks.registering {
    val from = providers.gradleProperty("kanti.test.dir").orElse("../test").map { file(it) }
    val into = layout.buildDirectory.dir("generated/proof")
    inputs.dir(from)
    outputs.dir(into)
    doLast {
        fun list(name: String) = from.get().resolve(name).readLines().filter { it.isNotBlank() }
            .joinToString(",\n    ") { "\"" + it.replace("\\", "\\\\").replace("\"", "\\\"").replace("$", "\\$") + "\"" }
        into.get().file("Proof.kt").asFile.apply { parentFile.mkdirs() }.writeText(
            "package com.kantiai.kmp\n\ninternal val sentences = listOf(\n    ${list("sentences.txt")}\n)\n\n" +
                "internal val expected = listOf(\n    ${list("expected.txt")}\n)\n"
        )
    }
}

val bundledNatives by tasks.registering(Copy::class) {
    into(layout.buildDirectory.dir("generated/natives"))
    from("natives") { into("com/kantiai/kmp/native") }
    from(files("LICENSE", "NOTICE", "CMUDICT-LICENSE")) { into("META-INF/kanti-tts-kmp") }
}

kotlin {
    jvmToolchain(17)

    jvm {
        testRuns["test"].executionTask.configure {
            val nativePath = System.getProperty("kanti.native.path")
            if (!nativePath.isNullOrBlank()) {
                systemProperty("kanti.native.path", nativePath)
            }
            val testDir = System.getProperty("kanti.test.dir")
            if (!testDir.isNullOrBlank()) {
                systemProperty("kanti.test.dir", testDir)
            }
            maxParallelForks = 1
        }
    }

    androidTarget {
        publishLibraryVariants("release")
    }

    val hostOnly = providers.gradleProperty("kanti.hostOnly").orNull == "true"
    if (!hostOnly) {
        val iosTargets = mapOf(
            iosArm64() to listOf("iphoneos", "arm64-apple-ios13.0"),
            iosSimulatorArm64() to listOf("iphonesimulator", "arm64-apple-ios13.0-simulator"),
            iosX64() to listOf("iphonesimulator", "x86_64-apple-ios13.0-simulator"),
        )
        iosTargets.forEach { (target, apple) ->
            // The engine as a static library. Kotlin puts it inside the package for this target.
            val folder = layout.buildDirectory.dir("engine/${target.name}")
            val engine = tasks.register<Exec>("engine${target.name.replaceFirstChar(Char::uppercase)}") {
                inputs.dir("native/engine")
                outputs.dir(folder)
                commandLine("native/build-ios.sh", apple[0], apple[1], folder.get().asFile.path)
            }
            target.compilations.getByName("main") {
                cinterops {
                    val ckanti by creating {
                        defFile(project.file("src/nativeInterop/cinterop/kanti.def"))
                        includeDirs(project.file("native"))
                        extraOpts("-libraryPath", folder.get().asFile.path)
                        tasks.named(interopProcessingTaskName) { dependsOn(engine) }
                    }
                }
            }
            target.binaries.framework {
                baseName = "KantiTtsKmp"
                isStatic = true
            }
        }
    }

    sourceSets {
        val commonMain by getting {
            dependencies {
                api("org.jetbrains.kotlinx:kotlinx-coroutines-core:1.10.2")
            }
        }
        val commonTest by getting {
            kotlin.srcDir(proof)
            dependencies {
                implementation(kotlin("test"))
            }
        }
        val jvmMain by getting {
            // natives/linux-x64/libkanti_kmp_jni.so and so on, made by .github/workflows/kmp.yml.
            resources.srcDir(bundledNatives)
        }
        val jvmTest by getting {
            dependencies {
                implementation(kotlin("test-junit"))
            }
        }
        val androidMain by getting {
            dependencies {
                implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.10.2")
            }
        }
    }
}

android {
    namespace = "com.kantiai.kmp"
    compileSdk = 34
    ndkVersion = "27.1.12297006"

    defaultConfig {
        minSdk = 21
        consumerProguardFiles("consumer-rules.pro")
        ndk {
            abiFilters += listOf("arm64-v8a", "armeabi-v7a", "x86_64")
        }
        externalNativeBuild {
            cmake {
                arguments += listOf(
                    "-DANDROID_STL=none",
                    "-DANDROID_SUPPORT_FLEXIBLE_PAGE_SIZES=ON"
                )
            }
        }
    }

    externalNativeBuild {
        cmake {
            path = file("native/CMakeLists.txt")
            version = "3.22.1"
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    sourceSets {
        getByName("main") {
            resources.srcDir(layout.buildDirectory.dir("generated/kanti-kmp-meta"))
        }
    }
}

val syncKmpMeta by tasks.registering(Copy::class) {
    into(layout.buildDirectory.dir("generated/kanti-kmp-meta/META-INF/kanti-tts-kmp"))
    from(file("LICENSE"))
    from(file("NOTICE"))
    from(file("CMUDICT-LICENSE"))
}

tasks.configureEach {
    if (name.startsWith("process") && name.endsWith("JavaRes")) {
        dependsOn(syncKmpMeta)
    }
}

publishing {
    val localRepoPath = providers.gradleProperty("kanti.mavenRepo").orNull
    if (!localRepoPath.isNullOrBlank()) {
        repositories {
            maven {
                name = "localDir"
                url = uri(file(localRepoPath))
            }
        }
    }
    publications.withType<MavenPublication>().configureEach {
        pom {
            name.set("Kanti Tiny TTS for Kotlin Multiplatform")
            description.set("English text to speech in 251 KB, engine included.")
            url.set("https://kantiai.com")
            licenses {
                license {
                    name.set("Apache-2.0")
                    url.set("https://www.apache.org/licenses/LICENSE-2.0.txt")
                }
            }
            developers {
                developer {
                    id.set("kantiai")
                    name.set("Kanti AI")
                    email.set("desk@kantiai.com")
                }
            }
            scm {
                url.set("https://github.com/kantiai/kanti-sdk")
                connection.set("scm:git:https://github.com/kantiai/kanti-sdk.git")
                developerConnection.set("scm:git:ssh://git@github.com/kantiai/kanti-sdk.git")
            }
        }
    }
}
