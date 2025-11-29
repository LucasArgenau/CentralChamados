plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services") // Para Firebase/Google Sign-In
}

import java.util.Properties
import java.io.FileInputStream

// Carrega propriedades do keystore
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
keystoreProperties.load(FileInputStream(keystorePropertiesFile))

android {
    namespace = "com.example.central_chamados_fatec"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        applicationId = "com.example.central_chamados_fatec"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Configurações de assinatura (keystore custom)
    signingConfigs {
        create("centralSign") {
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
            storeFile = file(keystoreProperties["storeFile"] as String)
            storePassword = keystoreProperties["storePassword"] as String
        }
    }

    buildTypes {
        getByName("release") {
            isMinifyEnabled = true  // Habilita o ProGuard/R8
            signingConfig = signingConfigs.getByName("centralSign")
        }
        getByName("debug") {
            isMinifyEnabled = false  // Desabilita no modo de debug
        }
    }

    // Habilita o ViewBinding (corrigido)
    viewBinding {
        enable = true
    }

    // Configuração de PackagingOptions (corrigido)
    packagingOptions {
        resources {
            pickFirsts += "META-INF/gradle/incremental.annotation.processors"
        }
    }
}

dependencies {
    implementation("com.google.firebase:firebase-messaging:23.1.0") // Dependência do Firebase Messaging
}
