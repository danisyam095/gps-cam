# GPS Cam

**GPS Cam — GPS Camera**  
Capture. Locate. Remember.

**Download APK:** [GPS Cam for Android](https://github.com/danisyam095/gps-cam/releases/latest/download/gps-cam.apk)

GPS Cam is an Android-first GPS camera built with Flutter. Its visual identity uses dark forest-green surfaces, lime accents, a live camera preview, GPS metadata, a four-column local gallery, photo details, a photo map, and persistent settings.

## Features

- First-run camera/location permission explanation, live camera preview with front/rear switching, flash modes, capture timer, tap-to-focus/exposure where supported, zoom, selectable resolution presets with device fallback, a 3 × 3 grid, and aspect-ratio crop options.
- GPS coordinates, reverse-geocoded address, reported accuracy, altitude, speed, and available heading. A stationary movement heading is not presented as a compass reading.
- Burned-in photo watermark with configurable fields, custom title/note, top/bottom position, text color, size, and background opacity.
- Local photo persistence with metadata, four-column gallery, date grouping, favorites, filtering, multi-select sharing/deletion, photo details, and coordinate copying.
- Interactive photo map using OpenStreetMap tiles. No proprietary map API key is embedded. OpenStreetMap attribution is shown in the map.
- Persistent defaults for JPEG quality, camera lens, resolution preset, flash, grid, GPS accuracy preference, image ratio, gallery saving, and watermark settings.
- Photos can still be captured without a GPS fix. Missing coordinates and addresses remain unavailable; they are never replaced with fabricated values.

Camera features depend on hardware and device drivers. Tap focus/exposure and zoom may be unavailable on some cameras. GPS accuracy, compass hardware, and reverse geocoding depend on the device and operating environment.

## Compatibility

- Android API 24 (Android 7.0) is the minimum supported version.
- Flutter 3.47+ and Dart 3.14+ are required by the locked dependency graph.
- Application ID: `com.danisyam095.gps_cam`.
- JPEG is the current exported image format.
- The map requires an internet connection to retrieve OpenStreetMap tiles. Avoid bulk tile downloads and follow the [OpenStreetMap Tile Usage Policy](https://operations.osmfoundation.org/policies/tiles/).

## Android project

The repository includes the Android runner and bootstrap resources. To generate the runner only if it is missing, then apply the GPS Cam manifest and minimum SDK configuration:

```bash
flutter create --platforms=android --org com.danisyam095 --project-name gps_cam .
bash tool/bootstrap_android.sh
flutter pub get
flutter run
```

## Tests and local builds

```bash
flutter pub get
flutter analyze
flutter test
```

The GitHub Actions Flutter CI also builds a release APK and App Bundle using a CI-only debug signing key. These artifacts validate the Android release build graph and are **not production signing artifacts**.

## Signed Android releases

Production releases require one persistent Android upload keystore. Configure these repository Actions secrets:

- `ANDROID_KEYSTORE_BASE64`
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`

Create the keystore once and store a secure backup outside the repository:

```bash
keytool -genkeypair -v -keystore gps-cam-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias gps-cam
base64 -w 0 gps-cam-upload.jks
```

Store the base64 output and credentials in the four Actions secrets. Reuse the same keystore for every update. **Never commit the keystore, `android/key.properties`, or passwords.** The Gradle release build fails when production signing is not configured; it does not silently publish an APK signed with the debug key.

For a release, update `pubspec.yaml` and `RELEASE_NOTES.md`, then run **Actions → Android Release → Run workflow** on the intended branch. The workflow creates or updates the matching `v<version>` GitHub Release and attaches `gps-cam.apk`, `gps-cam.aab`, checksums, and build metadata as separate downloadable files (not a ZIP). A matching `v<version>` tag push is also supported. See [docs/RELEASE.md](docs/RELEASE.md).

## Data and privacy

Photos and their location metadata are stored in the application's private local storage. There is no GPS Cam account or application backend. Camera and location permissions are requested for the related features. When the photo map is open, the app retrieves map tiles from OpenStreetMap; tile requests necessarily reveal the requested map area to the tile service. The app does not upload photo files or its local photo index to GPS Cam servers.

## License

GPS Cam is distributed under the MIT License. Third-party packages retain their own license terms; see `THIRD_PARTY_NOTICES.md` and `pubspec.lock`.
