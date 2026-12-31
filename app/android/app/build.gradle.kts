@file:Suppress("DEPRECATION")

import java.util.Base64
import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

// AGP 9 mein ye purana DSL deprecated hai, lekin gradle.properties mein
// android.newDsl=false set hai (Flutter plugin ke saath yahi chalta hai),
// isliye warning file ke upar suppress ki hai — settings waise hi hain.
android {
    namespace = "com.techkadak.kadakstore"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.techkadak.kadakstore"
        minSdk = 24
        targetSdk = 35
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // v3.22.0 local model (MediaPipe) ki native library bahut
        // badi hai — x86/x86_64 (sirf emulator/Intel) hata diya,
        // asal phone wale arm64 + arm32 rakhe hain taaki APK
        // bekaar na phoole.
        ndk {
            abiFilters += listOf("arm64-v8a", "armeabi-v7a")
        }
    }

    androidResources {
        noCompress += listOf("ogg")
    }

    signingConfigs {
        if (keystorePropertiesFile.exists()) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    implementation("androidx.core:core-ktx:1.15.0")
    implementation("androidx.media3:media3-exoplayer:1.5.1")
    implementation("com.google.android.play:app-update-ktx:2.1.0")
    implementation("dev.rikka.shizuku:api:13.1.5")
    implementation("dev.rikka.shizuku:provider:13.1.5")
}

flutter {
    source = "../.."
}

// Anime theme videos repo mein base64 hisso mein hain (push sirf text
// leta hai). Build se pehle asal MP4 wapas banao — byte-ba-byte wahi
// video, koi compress/resize nahi. CI/release workflow badle bina
// har build mein videos aa jati hain.
val decodeAnimeVideos by tasks.registering {
    val partsDir = file("../../assets/videos/anime_themes_b64")
    val outDir = file("../../assets/videos/anime_themes")
    inputs.dir(partsDir)
    outputs.dir(outDir)
    doLast {
        outDir.mkdirs()
        val part01Files = partsDir.listFiles { f -> f.name.endsWith(".part01") }
            ?: emptyArray()
        for (part01 in part01Files) {
            val base = part01.name.removeSuffix(".part01") // jujutsu_gojo.mp4.b64
            val outFile = File(outDir, base.removeSuffix(".b64"))
            val parts = partsDir.listFiles { f -> f.name.startsWith("$base.part") }
                ?.sortedBy { it.name } ?: emptyList()
            outFile.outputStream().use { out ->
                for (part in parts) {
                    out.write(Base64.getMimeDecoder().decode(part.readBytes()))
                }
            }
            println("Anime video taiyaar: ${outFile.name} ${outFile.length()} bytes")
        }
    }
}

tasks.named("preBuild") {
    dependsOn(decodeAnimeVideos)
}
