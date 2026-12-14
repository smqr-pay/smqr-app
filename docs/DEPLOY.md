# Release builds

## Before any release build

1. In `src/config.ts`, set the production `API_BASE_URL` and `API_HOST`.
2. Fill `PINNED_KEYS` with the SPKI hashes of the API certificate's current key and a backup key. The release app refuses to start without two pins. Renewing the API certificate with a new key needs an app update carrying the new pin first.
3. Add the Firebase files (see `SETUP.md`) if the build should receive push.
4. Raise `versionCode` and `versionName` in `android/app/build.gradle`, and the version and build number in Xcode.

## Android

Create an upload key once and keep it out of git (and backed up: a lost upload key needs a Play Console reset):

```sh
keytool -genkeypair -v -storetype PKCS12 -keystore ~/keys/smqr-upload.keystore \
  -alias smqr-upload -keyalg RSA -keysize 2048 -validity 10000
```

Add to `~/.gradle/gradle.properties` (not the project's):

```
SMQR_UPLOAD_STORE_FILE=/Users/YOU/keys/smqr-upload.keystore
SMQR_UPLOAD_STORE_PASSWORD=...
SMQR_UPLOAD_KEY_ALIAS=smqr-upload
SMQR_UPLOAD_KEY_PASSWORD=...
```

Then:

```sh
make bundle                       # AAB for the Play Store: android/app/build/outputs/bundle/release/
make apk name=smqr-pay-v0.1.apk   # APK for direct installs and testers
make install                      # release APK onto connected devices
```

Without those properties, release builds are signed with the debug key. That is fine for testing on your own devices, but the Play Store rejects it.

Play Store: create the app in the Play Console, enrol in Play App Signing, upload the AAB to an internal testing track first.

## iOS

1. Open `ios/SmqrPay.xcworkspace` in Xcode.
2. Under Signing & Capabilities, pick your team. The bundle ID must match an App ID in your Apple Developer account.
3. Select "Any iOS Device", then Product → Archive.
4. In the Organizer, Distribute App → App Store Connect, then release to TestFlight testers.

`make ios-build` builds Release for the simulator without signing; CI-style check only.

## CI

`.github/workflows/ci.yml` typechecks, lints and tests the app and builds the production Android JS bundle on every push. It does not sign or publish builds.
