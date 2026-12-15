# Android build setup (Flutter 3.41 + newest Android tools)

These are the Android build settings used by this project (Flutter 3.41 +
newest Android tools). They are already applied in this folder; this page
explains them. Firebase files are created by `flutterfire configure`.

## 1. `android/app/src/main/AndroidManifest.xml`
Directly above `<application`:
```xml
    <uses-permission android:name="android.permission.INTERNET" />
    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
```
and in `<application ...>` set `android:label="Travelism"`.

## 2. `android/gradle.properties`
```properties
org.gradle.jvmargs=-Xmx8G -XX:MaxMetaspaceSize=4G -XX:ReservedCodeCacheSize=512m -XX:+HeapDumpOnOutOfMemoryError
android.useAndroidX=true
android.newDsl=false
kotlin.incremental=false
```
- `android.newDsl=false`: Flutter has not finished moving to the new Android
  Gradle Plugin 9 DSL.
- `kotlin.incremental=false`: avoids "different roots" cache errors when the
  project (G:) and the pub cache (C:) are on different drives.

## 3. `android/settings.gradle.kts` (plugins block)
```kotlin
plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "8.11.1" apply false
    // START: FlutterFire Configuration
    id("com.google.gms.google-services") version("4.4.4") apply false
    // END: FlutterFire Configuration
    id("org.jetbrains.kotlin.android") version "2.3.20" apply false
}
```
Kotlin 2.3.20 is needed because firebase_auth's Android library is compiled
with newer Kotlin metadata.

## 4. `android/app/build.gradle.kts`
```kotlin
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.atheef.travelism"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.atheef.travelism"
        minSdk = maxOf(flutter.minSdkVersion, 23)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs { create("release") { /* filled from android/key.properties */ } }

    buildTypes {
        release {
            // Client's key if android/key.properties exists, otherwise debug key.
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
        jvmTarget = JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
```
(Shortened – see the full file `android/app/build.gradle.kts`. Release
signing with your own key: FIREBASE_SETUP.md, steps 16–17.)

## Troubleshooting
| Error | Fix |
|---|---|
| `Timeout waiting to lock build logic queue` | Two builds running. Stop VS Code's run, `cd android; .\gradlew --stop`, delete `android\.gradle`, run once from the terminal. |
| `No such host is known (repo.maven.apache.org)` | Internet dropped during the build; run again. |
| `Module was compiled with an incompatible version of Kotlin` | Use Kotlin 2.3.20 (section 3). |
| `Using 'jvmTarget: String' is an error` | Use the `kotlin { compilerOptions { ... } }` block (section 4). |
