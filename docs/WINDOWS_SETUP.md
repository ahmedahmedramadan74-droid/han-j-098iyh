# Windows setup — exact steps (English + العربية)

> Status: this project has **not** been compiled or run by me (no Flutter SDK in my environment).
> Follow these steps; if any command fails, copy the **full** error text and send it to me — I will fix it.

## 1) Install the tools (once)
1. **Android Studio** (latest) → during setup keep *Android SDK*, *Platform-Tools*, *Android Emulator*.
   Then: *More Actions → SDK Manager → SDK Tools* → tick **Android SDK Command-line Tools (latest)** → Apply.
2. **Flutter SDK 3.27 or newer** (https://docs.flutter.dev/get-started/install/windows/mobile). Unzip to a path **without spaces**, e.g. `C:\src\flutter`, and add `C:\src\flutter\bin` to your PATH. Open a **new** PowerShell afterwards.
3. **Developer Mode** (required by Flutter plugins on Windows): `start ms-settings:developers` → turn **Developer Mode** on.
4. Accept licenses and verify:
```powershell
flutter doctor --android-licenses     # press y to accept all
flutter doctor -v                     # Flutter + Android toolchain must both show [√]
```
(If `flutter doctor` says the JDK or cmdline-tools are missing, fix that first — nothing below works until it is clean.)

## 2) Prepare the project (once)
Unzip `maqlama_flutter.zip` to a short path, e.g. `C:\dev\maqlama_flutter`, then:
```powershell
cd C:\dev\maqlama_flutter
tool\setup.bat
```
This generates the Android folder, restores the project's own files, applies the Manifest + Kotlin screen-protection code + icons, sets the app id `com.maqlama.app`, and runs `flutter pub get`.
If PowerShell blocks scripts, run instead: `powershell -ExecutionPolicy Bypass -File tool\setup.ps1`.

## 3) Check, test, run
```powershell
flutter analyze          # report any message to me
flutter test             # 24 Dart tests (protection + permissions)
cd android
.\gradlew.bat testDebugUnitTest    # 2 Kotlin tests (ThreatTracker)
cd ..
flutter devices          # your phone (USB debugging on) or an emulator must be listed
flutter run              # debug run on the device
```

## 4) Build the APK / AAB
```powershell
flutter build apk --release          # build\app\outputs\flutter-apk\app-release.apk  (debug-signed unless you set up signing; fine for testing)
flutter build appbundle --release    # build\app\outputs\bundle\release\app-release.aab  (needs your own signing key for Google Play)
```
Install a built APK on a connected phone: `adb install -r build\app\outputs\flutter-apk\app-release.apk`

## 5) Verify the screen protection on a real phone
Follow the checklist at the end of `docs/SCREEN_PROTECTION_AR.md` (screenshot, screen recorder, recent-apps, Home-and-back, Cast). Android 15 phone is best for the recording-detection test. In a debug run, the 🐞 menu in the video bar simulates the three threat events.

## Common errors
| Message | Fix |
|---|---|
| `Building with plugins requires symlink support` | Turn on Developer Mode (step 1.3) |
| `cmdline-tools component is missing` / `Android license status unknown` | SDK Manager → install *Command-line Tools*, then `flutter doctor --android-licenses` |
| `Unsupported class file major version` / Java errors | `flutter config --jdk-dir "C:\Program Files\Android\Android Studio\jbr"` |
| `flutter` not recognized | PATH not set / terminal not reopened |
| Gradle download timeouts | Network/VPN; retry `flutter run` |
| Kotlin compile error in `ScreenProtection.kt` | Send me the exact error (the file avoids API 34/35 compile-time references, but I cannot compile it myself) |

---
## بالعربية — ملخّص
1. ثبّت Android Studio ثم Flutter 3.27+ (مسار بلا مسافات) وأضف `flutter\bin` إلى PATH وافتح PowerShell جديداً.
2. فعّل **Developer Mode** من إعدادات ويندوز (`start ms-settings:developers`).
3. `flutter doctor --android-licenses` ثم `flutter doctor -v` ويجب أن يكون كل شيء `[√]`.
4. افتح المجلد المفكوك: `tool\setup.bat` (مرة واحدة).
5. `flutter analyze` ← `flutter test` ← `flutter run` ← `flutter build apk --release`.
6. إن ظهر أي خطأ: انسخ النص كاملاً وأرسله لي وسأصلحه.
