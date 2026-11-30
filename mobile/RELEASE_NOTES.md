# RondiTrack: releasing safely (Assignment 12.2)

The automatic dev APK is **not a signed release build**. It is for emulator
demonstrations and cannot be installed over a properly signed production app.

A trusted release requires the following values provided **outside the repo**:
`KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`,
`KEY_PASSWORD`, `EXPECTED_UPLOAD_SHA256`, `STAGING_API_URL`,
`FIREBASE_SERVICE_ACCOUNT` and optional `SENTRY_AUTH_TOKEN`.
Keep signing materials and Firebase service accounts out of pull requests,
commits, logs and uploaded artifacts.

`tool/build_release.sh v1.0.0` refuses a release without
`android/key.properties`, `android/app/upload-keystore.jks` or the expected
SHA-256 signing-certificate fingerprint. Its signing-config wiring must be
validated with a real upload key before first production distribution.

RondiTrack's current dev API base URL is **10.0.2.2**, which is Android emulator
loopback. A reviewer on a second phone needs a publicly reachable HTTPS staging
API with a correctly configured proxy. Firebase Cloud Messaging and App
Distribution require the project and account configuration from the application
owner. They are **not configured or tested** just by writing Dart source.

Before final submission: run `flutter test` and `dart analyze --fatal-infos`,
demonstrate a real push on a locked device, validate no personal data in the
notification, verify proof photo EXIF removal, demonstrate signed build
verification, obtain second-device installer confirmation, and capture evidence.

Google Play would require Play App Signing, an application listing, a privacy
policy and a review. Apple release requires a Mac/Xcode, iOS signing certificates,
App Store Connect and an Apple Developer account.
