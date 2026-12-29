plugins {
    id("java")
    id("org.jetbrains.kotlin.jvm") version "2.1.20"
    id("org.jetbrains.intellij.platform") version "2.5.0"
}

group = "com.kantiai"
version = "1.0.0"

repositories {
    mavenCentral()
    intellijPlatform {
        defaultRepositories()
    }
}

dependencies {
    intellijPlatform {
        intellijIdeaCommunity("2024.3")
    }
}

kotlin {
    jvmToolchain(17)
}

intellijPlatform {
    pluginConfiguration {
        id = "com.kantiai.kanti-tts"
        name = "Kanti Tiny TTS"
        version = project.version.toString()
        ideaVersion {
            sinceBuild = "232"
        }
    }
}

tasks.named<Sync>("prepareSandbox") {
    val nativeDir = layout.projectDirectory.dir("build/native").asFile
    if (nativeDir.isDirectory) {
        from(nativeDir) {
            into("${intellijPlatform.projectName.get()}/native")
        }
    }
    from(layout.projectDirectory.file("../LICENSE")) { into(intellijPlatform.projectName.get()) }
    from(layout.projectDirectory.file("../NOTICE")) { into(intellijPlatform.projectName.get()) }
    from(layout.projectDirectory.file("../CMUDICT-LICENSE")) { into(intellijPlatform.projectName.get()) }
}
