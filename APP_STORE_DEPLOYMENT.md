# ReadyBro Apps - App Store & Play Store Deployment Guide

## Overview

This guide covers building and deploying all three ReadyBro apps to Google Play Store (Android) and Apple App Store (iOS).

| App | Package ID | Description | Play Store | App Store |
|-----|-----------|-------------|------------|-----------|
| **ReadyBro** (rbnet) | `net.readybro.rbnet` | Customer booking app | Yes | Yes |
| **EngineerBro** | `net.readybro.engineer` | Service provider app | Yes | Yes |
| **AdminBro** | `net.readybor.admin` | Admin management panel | Optional | Optional |

---

## Prerequisites

### For Android (Windows/Mac/Linux)
1. **Android Studio** - Download from https://developer.android.com/studio
2. **Android SDK** - Install via Android Studio → SDK Manager
3. **Java JDK 11+** - Required for Gradle builds
4. **Flutter SDK** - Already installed (verify with `flutter doctor`)

### For iOS (macOS only)
1. **Xcode 15+** - Download from Mac App Store
2. **CocoaPods** - Install via `sudo gem install cocoapods`
3. **Apple Developer Account** - $99/year at https://developer.apple.com

### Firebase Setup (Already Configured)
- ✅ google-services.json (Android)
- ✅ GoogleService-Info.plist (iOS)
- ✅ Identity Platform reCAPTCHA keys configured

---

## Part 1: Android Build & Release

### Step 1: Configure Signing Key

Create a keystore for signing release builds. **Keep this file secure - you cannot recover it!**

```powershell
# Navigate to app directory
cd d:\Meena-AI\RBNET\readybro\rbnet\android

# Generate keystore (one-time setup)
keytool -genkey -v -keystore readybro-release.keystore -alias readybro -keyalg RSA -keysize 2048 -validity 10000
```

Create `android/key.properties`:
```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=readybro
storeFile=../readybro-release.keystore
```

### Step 2: Configure build.gradle.kts for Release Signing

Update `android/app/build.gradle.kts`:

```kotlin
import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}

// Load keystore properties
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "net.readybro.rbnet"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "27.0.12077973"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        applicationId = "net.readybro.rbnet"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
            storeFile = file(keystoreProperties["storeFile"] as String)
            storePassword = keystoreProperties["storePassword"] as String
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
}

flutter {
    source = "../.."
}
```

### Step 3: Build Android App Bundle

```powershell
# For rbnet (Customer App)
cd d:\Meena-AI\RBNET\readybro\rbnet
flutter clean
flutter pub get
flutter build appbundle --release --build-number=1 --build-name=1.0.0

# Output: build/app/outputs/bundle/release/app-release.aab
```

```powershell
# For engineerbro (Engineer App)
cd d:\Meena-AI\RBNET\readybro\engineerbro
flutter clean
flutter pub get
flutter build appbundle --release --build-number=1 --build-name=1.0.0

# Output: build/app/outputs/bundle/release/app-release.aab
```

```powershell
# For adminbro (Admin Panel)
cd d:\Meena-AI\RBNET\readybro\adminbro
flutter clean
flutter pub get
flutter build appbundle --release --build-number=1 --build-name=1.0.0

# Output: build/app/outputs/bundle/release/app-release.aab
```

### Step 4: Upload to Google Play Console

1. Go to https://play.google.com/console
2. Create a new app or select existing
3. Go to **Production** → **Create new release**
4. Upload the `.aab` file
5. Fill in release notes
6. Submit for review

---

## Part 2: iOS Build & Release (macOS only)

### Step 1: Configure Xcode Project

```bash
# Navigate to app directory
cd /path/to/readybro/rbnet/ios

# Install CocoaPods dependencies
pod install --repo-update

# Open Xcode workspace
open Runner.xcworkspace
```

### Step 2: Configure Signing in Xcode

1. Open `Runner.xcworkspace` in Xcode
2. Select **Runner** target → **Signing & Capabilities**
3. Enable **Automatically manage signing**
4. Select your **Team** (Apple Developer account)
5. Ensure **Bundle Identifier** matches:
   - rbnet: `net.readybro.rbnet`
   - engineerbro: `net.readybro.engineer`
   - adminbro: `net.readybor.admin`

### Step 3: Build iOS Archive

```bash
# For rbnet
cd /path/to/readybro/rbnet
flutter clean
flutter pub get
flutter build ios --release --no-codesign

# Then in Xcode:
# Product → Archive
```

Or via command line:
```bash
flutter build ipa --release --export-options-plist=ios/ExportOptions.plist
```

### Step 4: Upload to App Store Connect

1. Open **Xcode** → **Product** → **Archive**
2. Click **Distribute App**
3. Select **App Store Connect** → **Upload**
4. Follow prompts to upload

Or use Transporter app from Mac App Store.

---

## Part 3: App Store Requirements

### Google Play Store Requirements

| Requirement | Status |
|-------------|--------|
| Target API Level 34+ | ✅ Configured |
| 64-bit support | ✅ Flutter default |
| App signing by Google Play | ✅ Use .aab format |
| Privacy policy URL | ⚠️ Required |
| Data safety form | ⚠️ Required |
| Content rating questionnaire | ⚠️ Required |
| Store listing assets | ⚠️ Required |

### App Store Requirements

| Requirement | Status |
|-------------|--------|
| iOS 12.0+ minimum | ✅ Configured |
| App icons (all sizes) | ✅ In Assets.xcassets |
| Launch screen | ✅ Configured |
| Privacy policy URL | ⚠️ Required |
| App Review guidelines compliance | ⚠️ Verify |
| Screenshots (all device sizes) | ⚠️ Required |

### Required Store Listing Assets

For each app (rbnet, engineerbro, adminbro):

**Google Play:**
- High-res icon (512x512 PNG)
- Feature graphic (1024x500)
- Screenshots (min 2 per device type)
- Short description (80 chars)
- Full description (4000 chars)
- Privacy policy URL

**App Store:**
- App icon (1024x1024)
- Screenshots for each device (6.7", 6.5", 5.5")
- Promotional text
- Support URL
- Privacy policy URL

---

## Part 4: Version Management

### Updating Version Numbers

In `pubspec.yaml`:
```yaml
version: 1.0.1+2  # format: major.minor.patch+buildNumber
```

- **versionName** (1.0.1): Visible to users
- **versionCode** (+2): Internal build number, must increment each release

### Recommended Versioning Strategy

| Release Type | Version Change | Build Number |
|--------------|---------------|--------------|
| Bug fixes | 1.0.0 → 1.0.1 | Increment |
| New features | 1.0.0 → 1.1.0 | Increment |
| Major changes | 1.0.0 → 2.0.0 | Increment |

---

## Part 5: Firebase Configuration for Production

### Identity Platform (Phone Auth)

Ensure reCAPTCHA keys are configured:

| Platform | Key | Status |
|----------|-----|--------|
| Web | `6LeG9GIsAAAAAGohOWeryJuG_pRU_1lI-uTpCvNS` | ✅ Configured |
| Android | `6LeP92UsAAAAAGiht_riQNZtgZbNFfVGJeL3Mw1B` | ✅ Configured |
| iOS | `6LfisGUsAAAAALDfUXFdivExeaB0VcwKOapJMgS3` | ✅ Configured |

### Firebase Console Checklist

1. **Authentication** → Enable Phone sign-in provider
2. **Authentication** → Settings → Authorized domains → Add your domains
3. **App Check** → Register apps (optional but recommended)
4. **Firestore** → Security rules are production-ready
5. **Cloud Functions** → Deploy if using server-side logic

---

## Quick Build Scripts

### build_all_android.ps1
```powershell
# Build all Android bundles
$apps = @("rbnet", "engineerbro", "adminbro")

foreach ($app in $apps) {
    Write-Host "Building $app for Android..." -ForegroundColor Cyan
    Set-Location "d:\Meena-AI\RBNET\readybro\$app"
    flutter clean
    flutter pub get
    flutter build appbundle --release
    Write-Host "$app Android build complete!" -ForegroundColor Green
}
```

### build_all_ios.sh (macOS)
```bash
#!/bin/bash
apps=("rbnet" "engineerbro" "adminbro")

for app in "${apps[@]}"; do
    echo "Building $app for iOS..."
    cd "/path/to/readybro/$app"
    flutter clean
    flutter pub get
    cd ios && pod install --repo-update && cd ..
    flutter build ios --release --no-codesign
    echo "$app iOS build complete!"
done
```

---

## Troubleshooting

### Common Android Issues

1. **"No Android SDK found"**
   - Install Android Studio and SDK
   - Run: `flutter config --android-sdk /path/to/sdk`

2. **Signing configuration errors**
   - Ensure key.properties exists and paths are correct
   - Verify keystore password is correct

3. **Gradle build failures**
   - Run: `cd android && ./gradlew clean`
   - Update Gradle wrapper if needed

### Common iOS Issues

1. **"Signing certificate not found"**
   - Open Xcode → Preferences → Accounts → Manage Certificates

2. **CocoaPods issues**
   - Run: `cd ios && pod deintegrate && pod install`

3. **Archive fails**
   - Clean build folder: Xcode → Product → Clean Build Folder

---

## Support

- Flutter docs: https://flutter.dev/docs
- Firebase docs: https://firebase.google.com/docs
- Play Console Help: https://support.google.com/googleplay/android-developer
- App Store Connect Help: https://developer.apple.com/help/app-store-connect/
