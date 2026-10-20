#!/usr/bin/env bash
# Maqlama - project setup for Linux/macOS.
set -euo pipefail
cd "$(dirname "$0")/.."
command -v flutter >/dev/null || { echo "ERROR: flutter not found in PATH"; exit 1; }

# 1) back up our files (flutter create must not replace them)
rm -rf .setup_backup && mkdir .setup_backup
cp -R lib test pubspec.yaml analysis_options.yaml .setup_backup/

# 2) generate Android scaffolding
flutter create --org com.maqlama --project-name maqlama --platforms android .

# 3) restore ours, drop the template widget test
rm -rf lib test
cp -R .setup_backup/lib .setup_backup/test .
cp .setup_backup/pubspec.yaml .setup_backup/analysis_options.yaml .
rm -rf .setup_backup test/widget_test.dart

# 4) our MainActivity (com.maqlama.app) + Manifest + icons
rm -rf android/app/src/main/kotlin/com/maqlama/maqlama
cp -R android_overlay/app/src/. android/app/src/

# 5) applicationId / namespace + JUnit
for f in android/app/build.gradle.kts android/app/build.gradle; do
  [ -f "$f" ] || continue
  sed -i.bak 's/com\.maqlama\.maqlama/com.maqlama.app/g' "$f" && rm -f "$f.bak"
  if ! grep -q 'junit:junit' "$f"; then
    case "$f" in
      *.kts) printf '\ndependencies {\n    testImplementation("junit:junit:4.13.2")\n}\n' >> "$f" ;;
      *)     printf "\ndependencies {\n    testImplementation 'junit:junit:4.13.2'\n}\n" >> "$f" ;;
    esac
  fi
done

flutter pub get
echo "Done. Next: flutter doctor -v ; flutter analyze ; flutter test ; flutter run"
