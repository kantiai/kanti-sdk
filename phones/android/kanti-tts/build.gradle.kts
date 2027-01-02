plugins {
    id("com.android.library")
    id("org.jetbrains.kotlin.android")
    id("maven-publish")
}

group = "com.kantiai"
version = "1.1.0"

android {
    namespace = "com.kantiai.tts"
    compileSdk = 34
    if (System.getenv("ANDROID_NDK_HOME") != null) {
        ndkVersion = File(System.getenv("ANDROID_NDK_HOME")).name
    } else {
        ndkVersion = "27.1.12297006"
    }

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

    buildTypes {
        release {
            isMinifyEnabled = false
        }
    }

    externalNativeBuild {
        cmake {
            path = file("src/main/cpp/CMakeLists.txt")
            version = "3.22.1"
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }

    // Bundle CMake sources and required licences inside the AAR.
    sourceSets {
        getByName("main") {
            resources.srcDir(layout.buildDirectory.dir("generated/kanti-meta"))
        }
    }

    testOptions {
        unitTests.all {
            val nativePath = System.getProperty("kanti.native.path")
            if (!nativePath.isNullOrBlank()) {
                it.systemProperty("kanti.native.path", nativePath)
            }
            val testDir = System.getProperty("kanti.test.dir")
            if (!testDir.isNullOrBlank()) {
                it.systemProperty("kanti.test.dir", testDir)
            }
            it.maxParallelForks = 1
        }
    }

    publishing {
        singleVariant("release") {
            withSourcesJar()
        }
    }
}

val syncAarMeta by tasks.registering(Copy::class) {
    val outDir = layout.buildDirectory.dir("generated/kanti-meta/META-INF/kanti-tts")
    into(outDir)
    from(rootProject.file("LICENSE"))
    from(rootProject.file("NOTICE"))
    from(rootProject.file("CMUDICT-LICENSE"))
    from(file("src/main/cpp")) {
        into("cmake")
    }
}

tasks.configureEach {
    if (name.startsWith("process") && name.endsWith("JavaRes")) {
        dependsOn(syncAarMeta)
    }
    if (name.contains("SourcesJar")) {
        dependsOn(syncAarMeta)
    }
}

dependencies {
    api("org.jetbrains.kotlinx:kotlinx-coroutines-core:1.10.2")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.10.2")
    testImplementation("junit:junit:4.13.2")
}

afterEvaluate {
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
        publications {
            create<MavenPublication>("release") {
                from(components["release"])
                groupId = "com.kantiai"
                artifactId = "kanti-tts"
                version = "1.1.0"

                pom {
                    name.set("Kanti Tiny TTS for Android")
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
    }
}
