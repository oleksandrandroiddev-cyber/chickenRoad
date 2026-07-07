import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("com.google.gms.google-services")
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use(keystoreProperties::load)
}

fun signingValue(envKey: String, propertyKey: String): String? {
    return System.getenv(envKey)?.takeIf { it.isNotBlank() }
        ?: keystoreProperties.getProperty(propertyKey)?.takeIf { it.isNotBlank() }
}

fun aliasedGradleProperty(primaryName: String, fallbackName: String): String? {
    val primary = providers.gradleProperty(primaryName).orNull
    if (!primary.isNullOrBlank()) {
        return primary
    }
    return providers.gradleProperty(fallbackName).orNull
}

fun aliasedBoolProperty(primaryName: String, fallbackName: String): Boolean {
    return aliasedGradleProperty(primaryName, fallbackName)
        ?.equals("true", ignoreCase = true)
        ?: false
}

val storeFilePath = signingValue("ANDROID_KEYSTORE_PATH", "storeFile")
val releaseStorePassword = signingValue("ANDROID_KEYSTORE_PASSWORD", "storePassword")
val releaseKeyAlias = signingValue("ANDROID_KEY_ALIAS", "keyAlias")
val releaseKeyPassword = signingValue("ANDROID_KEY_PASSWORD", "keyPassword")
val hasReleaseSigning = listOf(
    storeFilePath,
    releaseStorePassword,
    releaseKeyAlias,
    releaseKeyPassword,
).all { !it.isNullOrBlank() }

val urqlEnableOllvm = aliasedBoolProperty("cfg.ollvm", "cfg.o")
val urqlOllvmCCompiler = aliasedGradleProperty("cfg.ollvm.cCompiler", "cfg.o.c")
val urqlOllvmCxxCompiler = aliasedGradleProperty("cfg.ollvm.cxxCompiler", "cfg.o.cc")
val urqlOllvmCompilerLauncher =
    aliasedGradleProperty("cfg.ollvm.compilerLauncher", "cfg.o.cl")
val urqlOllvmFla = aliasedGradleProperty("cfg.ollvm.fla", "cfg.o.f")
val urqlOllvmSub = aliasedGradleProperty("cfg.ollvm.sub", "cfg.o.s")
val urqlOllvmBcf = aliasedGradleProperty("cfg.ollvm.bcf", "cfg.o.b")
val urqlOllvmSplit = aliasedGradleProperty("cfg.ollvm.split", "cfg.o.p")
val urqlEndpointBlobHex = aliasedGradleProperty("cfg.endpoint.blobHex", "cfg.e.b")
val urqlEndpointKeyHex = aliasedGradleProperty("cfg.endpoint.keyHex", "cfg.e.k")
val urqlEndpointIvHex = aliasedGradleProperty("cfg.endpoint.ivHex", "cfg.e.i")

android {
    namespace = "com.cluckchick.rom"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    val defaultBuildNumber = 1
    val defaultVersionName = "1.0"
    val buildNumber = System.getenv("BUILD_NUMBER")?.toIntOrNull() ?: defaultBuildNumber
    val versionNameValue = System.getenv("APP_VERSION")?.takeIf { it.isNotBlank() }
        ?: defaultVersionName

    defaultConfig {
        applicationId = "com.cluckchick.rom"
        minSdk = 26
        targetSdk = 35
        versionCode = buildNumber
        versionName = versionNameValue
        multiDexEnabled = true

        externalNativeBuild {
            cmake {
                arguments += "-DCFG_O=${if (urqlEnableOllvm) "ON" else "OFF"}"
                if (!urqlOllvmFla.isNullOrBlank()) {
                    arguments += "-DCFG_OF=${if (urqlOllvmFla.equals("true", ignoreCase = true)) "ON" else "OFF"}"
                }
                if (!urqlOllvmSub.isNullOrBlank()) {
                    arguments += "-DCFG_OS=${if (urqlOllvmSub.equals("true", ignoreCase = true)) "ON" else "OFF"}"
                }
                if (!urqlOllvmBcf.isNullOrBlank()) {
                    arguments += "-DCFG_OB=${if (urqlOllvmBcf.equals("true", ignoreCase = true)) "ON" else "OFF"}"
                }
                if (!urqlOllvmSplit.isNullOrBlank()) {
                    arguments += "-DCFG_OP=${if (urqlOllvmSplit.equals("true", ignoreCase = true)) "ON" else "OFF"}"
                }
                if (!urqlOllvmCCompiler.isNullOrBlank()) {
                    arguments += "-DCMAKE_C_COMPILER=$urqlOllvmCCompiler"
                }
                if (!urqlOllvmCxxCompiler.isNullOrBlank()) {
                    arguments += "-DCMAKE_CXX_COMPILER=$urqlOllvmCxxCompiler"
                }
                if (!urqlOllvmCompilerLauncher.isNullOrBlank()) {
                    arguments += "-DCMAKE_C_COMPILER_LAUNCHER=$urqlOllvmCompilerLauncher"
                    arguments += "-DCMAKE_CXX_COMPILER_LAUNCHER=$urqlOllvmCompilerLauncher"
                }
                if (!urqlEndpointBlobHex.isNullOrBlank()) {
                    arguments += "-DCFG_EB=$urqlEndpointBlobHex"
                }
                if (!urqlEndpointKeyHex.isNullOrBlank()) {
                    arguments += "-DCFG_EK=$urqlEndpointKeyHex"
                }
                if (!urqlEndpointIvHex.isNullOrBlank()) {
                    arguments += "-DCFG_EI=$urqlEndpointIvHex"
                }
                cppFlags += "-std=c++17"
            }
        }
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                storeFile = file(storeFilePath!!)
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )

            if (hasReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
            } else {
                signingConfig = signingConfigs.getByName("debug")
            }
        }
    }

    externalNativeBuild {
        cmake {
            path = file("src/main/cpp/CMakeLists.txt")
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
    implementation(platform("com.google.firebase:firebase-bom:34.15.0"))
    implementation("com.google.firebase:firebase-installations")
    implementation("com.google.firebase:firebase-messaging")
    implementation("com.google.android.gms:play-services-ads-identifier:18.2.0")
    implementation("com.android.installreferrer:installreferrer:2.2")
}

flutter {
    source = "../.."
}
