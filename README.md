# GPS Cam

**GPS Cam — Simple GPS Camera**  
Capture. Locate. Remember.

GPS Cam is a lightweight Android camera for taking photos with location details embedded directly into the image. It is designed for field documentation and everyday use, with local photo storage and a fast, familiar gallery.

## Features

- Camera preview with front/back switching, flash, timer, grid guide, and output crop ratio.
- GPS coordinates, reverse-geocoded address, accuracy, altitude, speed, compass direction, date, and time.
- Five selectable watermark layouts: **Standar**, **Ringkas**, **Koordinat**, **Laporan**, and **Minimalis**.
- The selected overlay is used by both the live preview and the saved JPEG.
- Captures are retained even when GPS is unavailable; missing location data is not fabricated.
- Local photo storage, optional copy to the Android photo gallery, date-grouped gallery, search, favorites, multi-select, sharing, and deletion.
- Photo details, coordinate copying, and external navigation to a saved location.
- Dark forest-green interface with lime accents.
- No account, backend, map page, map API key, or internet connection required for capturing and browsing local photos.

## Compatibility

- Android 7.0 (API 24) or newer.
- Camera, flash, GPS, and compass availability depends on the device.
- When hardware or location permission is unavailable, the app reports the limitation rather than pretending the feature succeeded.

## Build locally

Install Flutter stable and Android SDK, then run:

```bash
flutter pub get
bash tool/bootstrap_android.sh
flutter analyze
flutter test
flutter build apk --release --split-per-abi
```

The bootstrap script generates the Android runner and applies the app manifest, minimum SDK, and release shrinking configuration.

## GitHub CI and APK size target

Pull requests run Flutter analysis, tests, and an optimized ARM64 release build. CI checks that the APK is below **30,000,000 bytes (30 MB)** and uploads it as a workflow artifact when every step passes. This CI artifact is for build verification; the signed GitHub Release workflow produces distributable APKs.

## Signed GitHub Release

A signed release requires a persistent Android keystore. Create it once and keep a secure backup:

```bash
keytool -genkeypair -v -keystore gps-cam-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias gps-cam
base64 -w 0 gps-cam-upload.jks
```

Add the Base64 output and matching passwords/alias as these GitHub Actions repository secrets:

- `ANDROID_KEYSTORE_BASE64`
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`

Do not commit the keystore or passwords. Reuse the same keystore for future app updates. Push a version tag such as `v1.0.0` to run the signed release workflow. The workflow validates, tests, builds per-ABI APKs, checks the ARM64 size limit, and attaches the APKs to the GitHub Release.

## Data and privacy

Photos and their metadata are stored locally in the app's private storage. When enabled, an additional copy is saved into the Android photo gallery. The app has no GPS Cam server or user account in this version. Android location and camera permissions are used only for their respective features.

## License

GPS Cam is distributed under the MIT License. Third-party dependencies retain their respective licenses.
