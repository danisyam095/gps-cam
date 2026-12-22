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

if [[ -n "${GOOGLE_MAPS_API_KEY:-}" ]]; then
  MAPS_KEY="$GOOGLE_MAPS_API_KEY"
else
  MAPS_KEY="__GOOGLE_MAPS_API_KEY__"
fi

python3 - "$MAPS_KEY" android/app/src/main/res/values/strings.xml <<'PY'
import pathlib, sys
key = sys.argv[1].replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
path = pathlib.Path(sys.argv[2])
text = path.read_text()
text = text.replace("__GOOGLE_MAPS_API_KEY__", key)
path.write_text(text)
PY

if [[ -f android/app/build.gradle.kts ]]; then
  sed -i 's/minSdk = flutter.minSdkVersion/minSdk = 24/' android/app/build.gradle.kts
elif [[ -f android/app/build.gradle ]]; then
  sed -i 's/minSdkVersion flutter.minSdkVersion/minSdkVersion 24/' android/app/build.gradle
fi

echo "Android runner GPS Cam siap. Minimum SDK: 24."
