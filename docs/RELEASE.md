# Android release procedure

## Versioning

1. Update `version` in `pubspec.yaml` using semantic versioning and increment the Android build number after every distributed build.
2. Update `RELEASE_NOTES.md`.
3. Commit and merge the tested changes to `main`.
4. Create and push a tag matching the semantic version, for example `v1.1.0` for `version: 1.1.0+2`.

The release workflow checks that the tag version matches the semantic version in `pubspec.yaml`.

## Persistent signing identity

Create one Android upload keystore and retain a secure backup. The same keystore must be used for all updates if users are expected to install future APKs over earlier builds.

Add these GitHub repository Actions secrets:

- `ANDROID_KEYSTORE_BASE64`: base64-encoded JKS or PKCS12 keystore bytes.
- `ANDROID_KEYSTORE_PASSWORD`: keystore password.
- `ANDROID_KEY_ALIAS`: key alias.
- `ANDROID_KEY_PASSWORD`: key password.

Do not commit the keystore, `android/key.properties`, or credentials. The repository ignore rules exclude the standard signing paths. Do not rotate or replace the upload keystore without a deliberate Android signing-key migration plan.

## Release execution

A pushed `v*` tag starts `.github/workflows/android-release.yml`. The workflow:

1. Installs Flutter stable and Java 17.
2. Validates all four signing secrets and checks that the keystore can be opened with the provided alias/password.
3. Runs `flutter pub get`, `flutter analyze`, and `flutter test`.
4. Builds the signed APK and Android App Bundle.
5. Verifies the APK and AAB signatures.
6. Generates build metadata and SHA-256 checksums.
7. Uploads the build artifacts and attaches the APK, AAB, metadata, and checksums to the matching GitHub Release.

If signing credentials are missing or invalid, the workflow fails before any release publication. The CI-only debug signing path is enabled only in `.github/workflows/ci.yml` and must never be used for distribution.

## Verification limits

GitHub Actions validates static analysis, automated tests, packaging, and cryptographic signatures. It cannot verify camera sensor behavior, flash support, autofocus, compass calibration, GPS reception, reverse-geocoding quality, or map tile access on every physical Android device. Perform a physical-device smoke test before promoting a build as production-ready.
