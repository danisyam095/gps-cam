# GPS Cam v1.1.0

## Changes

- Added a photo map with interactive GPS photo markers using OpenStreetMap.
- Added a watermark editor for GPS/date/address fields, custom title and note, position, text color, scale, and background opacity.
- Added camera zoom, tap-to-focus/exposure, and persistent grid preferences where camera hardware supports them.
- Added first-run permission onboarding, persistent camera defaults, resolution preset selection with device fallback, GPS precision settings, and JPEG quality selection.
- Improved capture recovery so an original photo remains indexed if watermark processing fails.
- Added direct navigation from photo details to that photo's GPS marker on the map.
- Respects EXIF orientation before permanently rendering the watermark.
- Avoided presenting a stationary movement heading as a verified compass heading.
- Added preference persistence and GPS snapshot tests.
- Expanded Android CI to validate APK and App Bundle builds and updated signed-release automation.

## Compatibility and verification notes

- Android API 24+.
- JPEG output.
- Camera, focus, exposure, zoom, compass, GPS accuracy, and address availability remain device- and environment-dependent.
- The map requires a network connection to OpenStreetMap tile servers.
- A production release is only published after release signing secrets are configured and APK/AAB signature checks pass.
- Camera and GPS behavior must still be verified on physical Android devices; CI tests cannot validate device-specific camera sensors or satellite reception.
