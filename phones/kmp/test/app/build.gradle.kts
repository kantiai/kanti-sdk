plugins { kotlin("multiplatform") version "2.1.20" }

kotlin {
    jvmToolchain(17)
    jvm { mainRun { mainClass.set("MainKt") } }
    sourceSets { commonMain.dependencies { implementation("com.kantiai:kanti-tts-kmp:1.0.1") } }
}
