#!/usr/bin/env bash
set -euo pipefail

if ! command -v flutter >/dev/null 2>&1; then
  echo "Flutter SDK tidak ditemukan. Install Flutter stable terlebih dahulu." >&2
  exit 1
fi

if [[ ! -d android ]]; then
  flutter create --platforms=android --org com.danisyam095 --project-name gps_cam .
fi

mkdir -p android/app/src/main/res/values
cp tool/android/AndroidManifest.xml android/app/src/main/AndroidManifest.xml
cp tool/android/strings.xml android/app/src/main/res/values/strings.xml

if [[ -f android/app/build.gradle.kts ]]; then
  sed -i 's/minSdk = flutter.minSdkVersion/minSdk = 24/' android/app/build.gradle.kts
elif [[ -f android/app/build.gradle ]]; then
  sed -i 's/minSdkVersion flutter.minSdkVersion/minSdkVersion 24/' android/app/build.gradle
fi

# Enable Android code and resource shrinking for release builds.
python3 - <<'PY'
from pathlib import Path
import re

kts = Path("android/app/build.gradle.kts")
if kts.exists():
    source = kts.read_text()
    pattern = r'(buildTypes\\s*\\{\\s*release\\s*\\{)'
    replacement = r'\\1\\n            isMinifyEnabled = true\\n            isShrinkResources = true\\n            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"))'
    updated, count = re.subn(pattern, replacement, source, count=1)
    if count != 1:
        raise SystemExit("Tidak menemukan buildTypes.release pada Gradle Kotlin DSL.")
    kts.write_text(updated)
else:
    gradle = Path("android/app/build.gradle")
    source = gradle.read_text()
    pattern = r'(buildTypes\\s*\\{\\s*release\\s*\\{)'
    replacement = r'\\1\\n            minifyEnabled true\\n            shrinkResources true\\n            proguardFiles getDefaultProguardFile("proguard-android-optimize.txt")'
    updated, count = re.subn(pattern, replacement, source, count=1)
    if count != 1:
        raise SystemExit("Tidak menemukan buildTypes.release pada Gradle Groovy.")
    gradle.write_text(updated)
PY

echo "Android runner GPS Cam siap. Minimum SDK: 24."
