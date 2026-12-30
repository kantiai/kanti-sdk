plugins {
    id("org.jetbrains.kotlin.multiplatform") version "2.1.20"
    id("com.android.library") version "8.11.0"
    id("maven-publish")
}

group = "com.kantiai"
version = "1.0.1"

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
        val iosTargets = listOf(iosArm64(), iosSimulatorArm64(), iosX64())
        iosTargets.forEach { target ->
            target.compilations.getByName("main") {
                cinterops {
                    val ckanti by creating {
                        defFile(project.file("src/nativeInterop/cinterop/kanti.def"))
                        includeDirs(project.file("native"), project.file("native/engine"))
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
            dependencies {
                implementation(kotlin("test"))
            }
        }
        val jvmMain by getting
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
            description.set("English text to speech in 254 KB, engine included.")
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
