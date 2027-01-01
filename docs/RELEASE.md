# Android release procedure

## Versioning

1. Update `version` in `pubspec.yaml` using semantic versioning and increment the Android build number after every distributed build.
2. Update `RELEASE_NOTES.md` to describe the actual changes and verification limits.
3. Run Flutter CI and complete a physical-device smoke test before calling the build production-ready.
4. Publish from the intended source branch using the Android Release workflow.

For `version: 1.1.0+2`, a manual workflow run creates or updates release tag `v1.1.0`. A tag-triggered run must use the same semantic version as `pubspec.yaml`.

## Persistent signing identity

Create one Android upload keystore and retain a secure backup. The same keystore must be used for all updates if users are expected to install future APKs over earlier builds.

Add these GitHub repository Actions secrets:

- `ANDROID_KEYSTORE_BASE64`: base64-encoded JKS or PKCS12 keystore bytes.
- `ANDROID_KEYSTORE_PASSWORD`: keystore password.
- `ANDROID_KEY_ALIAS`: key alias.
- `ANDROID_KEY_PASSWORD`: key password.

Do not commit the keystore, `android/key.properties`, or credentials. The repository ignore rules exclude the standard signing paths. Do not rotate or replace the upload keystore without a deliberate Android signing-key migration plan.

## Release execution and download files

Open **Actions → Android Release → Run workflow** and select the branch that contains the intended app version. The workflow:

1. Installs Flutter stable and Java 21.
2. Validates all four signing secrets and checks that the keystore can be opened with the provided alias/password.
3. Runs dependency resolution, `flutter analyze`, and `flutter test`.
4. Builds the signed APK and Android App Bundle.
5. Verifies the APK and AAB signatures.
6. Generates build metadata and SHA-256 checksums.
7. Creates or updates the matching GitHub Release and uploads the raw files as individual release assets.

The GitHub Release page exposes `gps-cam.apk`, `gps-cam.aab`, `SHA256SUMS.txt`, and `build-info.txt` as separate downloads. These are not wrapped in an Actions artifact ZIP. Use `gps-cam.apk` to install directly on an Android phone. The App Bundle is for compatible app-distribution tooling.

The workflow does not publish an APK if signing, tests, build, or signature verification fails. The CI-only debug signing path is enabled only in `.github/workflows/ci.yml` and must never be used for distribution.

## Verification limits

GitHub Actions validates static analysis, automated tests, packaging, and cryptographic signatures. A self-managed Android signing certificate is not normally chained to a public certificate authority; `jarsigner` may therefore print an untrusted certificate-chain warning even when the bundle signature verifies. This is different from an invalid APK signature.

CI cannot verify camera sensor behavior, flash support, autofocus, compass calibration, GPS reception, reverse-geocoding quality, or map tile access on every physical Android device. Perform a physical-device smoke test before promoting a build as production-ready.
