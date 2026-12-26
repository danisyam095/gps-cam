# GPS Cam

**GPS Cam — Simple GPS Camera**  
Capture. Locate. Remember.

A lightweight Android-first GPS camera built with Flutter. The interface follows the approved GPS Cam design: dark forest-green surfaces, lime accents, a large camera preview, a GPS information overlay, a four-column gallery, photo details, a photo map, and settings.

## Features

- Camera preview, front/back camera switching, flash, capture timer, grid guide, and optional output crop ratio.
- Captures remain usable if GPS is unavailable; location fields are marked unavailable rather than fabricated.
- GPS coordinates, reverse-geocoded address, accuracy, altitude, speed, compass heading, date, and time are stamped onto captured photos.
- Photos and metadata are stored locally; the stamped photo is also saved to the device photo gallery when permission is granted.
- Four-column gallery, date sections, favorites, photo detail, sharing, copying coordinates, and deletion.
- Dark green and lime interface; splash screen credits Dani Syam.
- MIT license.

## Compatibility

The app adapts its layout to device dimensions and uses the camera resolutions exposed by the device. Camera lens count, flash, GPS quality, compass sensors, and available camera resolutions vary by phone; unavailable hardware is handled without assuming that every device has the same capabilities.

Android 7.0+ devices are supported. Support for older Android versions is not claimed.

Do not commit a real API key. Restrict the key to the Android package and signing certificate used by your build.

## Android project

This repository includes the Android runner only. It was generated with:

```bash
flutter create --platforms=android --org com.danisyam095 --project-name gps_cam .
```

Android API 24 is the minimum supported Android version.

To generate the Android runner if it is missing, then apply the GPS Cam manifest, Maps resource, and minimum SDK configuration:

```bash
bash tool/bootstrap_android.sh
```

After setup, use `flutter pub get` and `flutter run` as usual.

## Build APK

For a signed GitHub Release APK, create a persistent Android upload keystore and add these repository Actions secrets: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, and `ANDROID_KEY_PASSWORD`. Keep the keystore and passwords private; do not commit them.

Generate a keystore once and back it up safely:

```bash
keytool -genkeypair -v -keystore gps-cam-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias gps-cam
base64 -w 0 gps-cam-upload.jks
```

Store the base64 output as `ANDROID_KEYSTORE_BASE64`. Use the keystore password and alias you chose for the other secrets. Reuse this same keystore for every release so users can install future APK updates over the previous version.

```bash
flutter pub get
bash tool/bootstrap_android.sh
flutter analyze
flutter test
flutter build apk --release
```

## Data and privacy

Photos and their location metadata are stored on-device. The app requests camera, precise/coarse location, and photo-library write permission only where needed. There is no GPS Cam backend or account requirement in this version.

## License

GPS Cam is distributed under the MIT License. Third-party packages retain their respective licenses; see pub.dev package metadata and the generated dependency notices when building the app.
