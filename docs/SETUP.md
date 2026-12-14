# Set up and run the app

React Native CLI (no Expo), React Native 0.89. Tested on macOS with Apple Silicon.

## Tools (once)

- Node 22 (`nvm install 22 && nvm use 22`; `.nvmrc` pins it)
- Watchman: `brew install watchman`
- iOS: Xcode 16+ from the App Store, then `xcode-select --install`, and CocoaPods: `brew install cocoapods`
- Android: Android Studio, an emulator (API 35), and JDK 17: `brew install --cask zulu@17`. Add to `~/.zshrc`:
  ```sh
  export JAVA_HOME=/Library/Java/JavaVirtualMachines/zulu-17.jdk/Contents/Home
  export ANDROID_HOME=$HOME/Library/Android/sdk
  export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools
  ```

## The API

The app needs the SMQR Pay API. Clone smqr-api and run `make setup` once, then `make dev` there. It listens on port 8080. Demo logins are in its `docs/MAC-SETUP.md`; sign-in codes print in the API terminal in development.

## Install and run

```sh
make deps        # npm ci (also compiles vendor/smqr) and pod install
make start       # Metro, keep it open

# second terminal
make ios         # iOS simulator
make android     # or the Android emulator
```

The debug app talks to `http://localhost:8080` on the iOS simulator. On Android it uses `DEV_API` in `src/config.ts`: `http://10.0.2.2:8080` reaches the host from the emulator. On a real phone, either set your computer's Wi-Fi IP there, or connect by USB, set `http://localhost:8080` and run `make reverse`.

The camera does not work in the iOS simulator. To try scanning, use an Android emulator with a virtual scene, or a real phone: sign in as the merchant on one device, open Sell, and scan from the other.

## Push notifications

Push needs Firebase: add `android/app/google-services.json` and `ios/SmqrPay/GoogleService-Info.plist` (both git-ignored), then the Google Services Gradle plugin as described at https://rnfirebase.io. Without them the app works and merchants still get SMS alerts.

## @smqr/core

The verifier library is vendored in `vendor/smqr`, a copy of `packages/smqr` from smqr-api. `npm install` compiles it. To pick up a change made in smqr-api, run `make sync-smqr` (it reads `../smqr-api`, or `SMQR_CORE_DIR`) and commit the result.

## Screens

Sign in (SMS code), Home, Scan to pay, Pay with merchant code (USSD merchants), Confirm shop (photo, KYC name, area, location result, Yes or No), Receipt (show to cashier, Wrong shop), Payment history, Register my shop, Merchant dashboard (balance, payments, "customer paid but I got nothing", payouts), Sell (per-sale QR with countdown).

## Common problems

| Problem | Fix |
|---|---|
| `Unable to resolve module @smqr/core` | `make build-smqr`, then `make start-clean` |
| iOS build fails after `pod install` | `cd ios && pod deintegrate && pod install` |
| Android: `SDK location not found` | Set `ANDROID_HOME` as above, or create `android/local.properties` with `sdk.dir=/Users/YOU/Library/Android/sdk` |
| Sign-in code never arrives | Check the API terminal. With a real payment provider the API's worker must run (`make dev` in smqr-api starts it) |
