import org.jetbrains.intellij.platform.gradle.IntelliJPlatformType
import org.jetbrains.intellij.platform.gradle.TestFrameworkType

plugins {
    id("java")
    id("org.jetbrains.kotlin.jvm") version "2.2.21"
    id("org.jetbrains.intellij.platform") version "2.20.1"
}

group = "com.kantiai"
version = "1.1.0"

repositories {
    mavenCentral()
    intellijPlatform { defaultRepositories() }
}

dependencies {
    intellijPlatform {
        // Built against the oldest IDE it supports. The verifier below checks the newer ones.
        create(IntelliJPlatformType.IntellijIdeaCommunity, providers.gradleProperty("ideVersion").getOrElse("2023.2.8"))
        testFramework(TestFrameworkType.Platform)
        pluginVerifier()
    }
    testImplementation("junit:junit:4.13.2")
}

kotlin {
    jvmToolchain(17)
    compilerOptions {
        apiVersion.set(org.jetbrains.kotlin.gradle.dsl.KotlinVersion.KOTLIN_1_9)
        languageVersion.set(org.jetbrains.kotlin.gradle.dsl.KotlinVersion.KOTLIN_1_9)
    }
}

intellijPlatform {
    buildSearchableOptions = false
    pluginConfiguration {
        ideaVersion {
            sinceBuild = "232"
            untilBuild = provider { null }
        }
    }
    pluginVerification {
        ides {
            create(IntelliJPlatformType.IntellijIdeaCommunity, "2023.2.8")
            create(IntelliJPlatformType.IntellijIdeaCommunity, "2024.3.5")
            create(IntelliJPlatformType.IntellijIdeaUltimate, "2026.3.2")
            create(IntelliJPlatformType.PyCharmProfessional, "2026.3.2")
        }
    }
}

tasks {
    // The voice, one library for each system, made by native/build.sh.
    prepareSandbox {
        from(layout.projectDirectory.dir("build/native")) { into("${rootProject.name}/native") }
        from(layout.projectDirectory) {
            include("LICENSE", "NOTICE", "CMUDICT-LICENSE")
            into(rootProject.name)
        }
    }
    runIde {
        jvmArgs("-Didea.trust.all.projects=true", "-Djb.consents.confirmation.enabled=false", "-Djb.privacy.policy.text=<!--999.999-->",
            "-Dide.show.tips.on.startup.default.value=false", "-Didea.initially.ask.config=never")
    }
    test {
        systemProperty("kanti.sentences", file("test/sentences.txt").path)
        systemProperty("kanti.expected", file("test/expected.txt").path)
        systemProperty("kanti.jni.path", System.getenv("KANTI_JNI_PATH") ?: "")
        testLogging { events("passed", "failed", "skipped"); showStandardStreams = true; exceptionFormat = org.gradle.api.tasks.testing.logging.TestExceptionFormat.FULL }
    }
}
