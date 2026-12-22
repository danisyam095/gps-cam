# Contributing to GPS Cam

Thanks for helping improve GPS Cam.

## Before opening a pull request

- For a large feature or behavior change, open an issue first to discuss it.
- Keep the approved GPS Cam visual design consistent: dark green surfaces, lime accents, compact layout, and Camera / Galeri / Maps / Settings navigation.
- Do not add coordinate editing or draggable photo pins. A photo's map location must stay bound to the GPS coordinate captured with that photo.
- Do not commit real Google Maps API keys, Android signing keystores, passwords, private photos, or personal location data.
- Keep optional hardware capabilities graceful: missing flash, front camera, compass, GPS, or camera resolutions must not crash the app.

## Local checks

```bash
flutter pub get
bash tool/bootstrap_android.sh
flutter analyze
flutter test
flutter build apk --debug --dart-define=MAPS_API_KEY_CONFIGURED=false
```

To test Google Maps tiles, configure your own Android-restricted Maps SDK for Android API key locally. Never commit the key.

## Pull request checklist

- [ ] Explain the behavior change and why it is needed.
- [ ] Keep unrelated formatting or refactors out of the PR.
- [ ] Add or update tests where practical.
- [ ] Run `flutter analyze` and `flutter test`.
- [ ] Include the Android device and OS version used for manual testing.
- [ ] Verify the app handles denied permissions and unsupported hardware.

## License

By contributing, you agree that your contributions are provided under the repository's MIT License.
