import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// 설정 파일은 git에 없어서, 파일이 있을 때만 Firebase 플러그인을 적용한다
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

// 배포 서명 정보 (CI가 android/key.properties를 만든다)
val keyPropertiesFile = rootProject.file("key.properties")
val keyProperties = Properties().apply {
    if (keyPropertiesFile.exists()) keyPropertiesFile.inputStream().use { load(it) }
}

// 카카오맵의 네이티브 앱 키. app/.env(CI가 만든다)에서 이 한 줄만 읽고, 없으면 지도 자리만 빠진다
val envFile = rootProject.file("../.env")
val kakaoNativeAppKey = Properties().apply {
    if (envFile.exists()) envFile.inputStream().use { load(it) }
}.getProperty("KAKAO_NATIVE_APP_KEY", "").trim().trim('"', '\'')

android {
    namespace = "com.twinfang.sejongcampus"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.twinfang.sejongcampus"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // 안드로이드 13. 이보다 낮은 기기는 확인하지 않는다
        minSdk = 33
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["kakaoNativeAppKey"] = kakaoNativeAppKey
    }

    signingConfigs {
        if (keyPropertiesFile.exists()) {
            create("release") {
                // storeFile은 android/ 기준 경로
                storeFile = rootProject.file(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // key.properties가 없으면 debug 키로 서명한다
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    implementation("com.kakao.maps.open:android:2.15.2")
}

flutter {
    source = "../.."
}
