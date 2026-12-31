pluginManagement { repositories { mavenCentral(); gradlePluginPortal() } }
dependencyResolutionManagement { repositories { maven(file("maven")); mavenCentral() } }
rootProject.name = "app"
