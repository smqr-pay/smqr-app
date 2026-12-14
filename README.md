# SMQR Pay mobile app

The customer and merchant app for SMQR Pay: QR merchant payments that resist phishing. Every payment QR is signed with Ed25519 (SMQR profile E, inside a standard EMVCo merchant QR). The app checks the signature offline, shows the verified shop and checks location before the customer approves with their mobile money PIN. Merchants sell with per-sale codes, see payments arrive and request payouts.

React Native CLI (no Expo), React Native 0.89, @xaui/native components, Reanimated 4. iOS and Android.

Undergraduate thesis project, Makerere University, group CS22-3. Supervisor: Dr. Rose Nakibuule.

SMQR Pay is three repositories:

| Repository | What it is |
|---|---|
| smqr-api | The API the app talks to, and the canonical `@smqr/core` verifier library |
| **smqr-mobile** (this one) | This app |
| smqr-website | Static website, docs and the admin portal |

## Screenshots

Real screens from the iOS simulator, with sample data. Refresh them with `make screenshots` (boot a simulator, install the debug app and start Metro first).

| Is this the shop in front of you? | A real account, the wrong place | Receipt |
|---|---|---|
| <img src="docs/screenshots/confirm-verified.png" width="240" alt="Confirm screen for a verified shop"> | <img src="docs/screenshots/confirm-lookalike.png" width="240" alt="Confirm screen warning that the till is registered 4.3 km away"> | <img src="docs/screenshots/receipt-paid.png" width="240" alt="Receipt for a paid payment"> |

| Home | Pay with a code | My payments |
|---|---|---|
| <img src="docs/screenshots/home.png" width="240" alt="Customer home screen"> | <img src="docs/screenshots/pay-with-code.png" width="240" alt="Pay with merchant code and sale code"> | <img src="docs/screenshots/history.png" width="240" alt="Payment history"> |

| Merchant home | New sale | Register a shop |
|---|---|---|
| <img src="docs/screenshots/merchant-home.png" width="240" alt="Merchant home with balance and payments"> | <img src="docs/screenshots/sell.png" width="240" alt="New sale screen"> | <img src="docs/screenshots/register-shop.png" width="240" alt="Register a shop form"> |

| Sign in | Dark mode | Dark mode |
|---|---|---|
| <img src="docs/screenshots/sign-in.png" width="240" alt="Sign in with a mobile number"> | <img src="docs/screenshots/home-dark.png" width="240" alt="Customer home in dark mode"> | <img src="docs/screenshots/merchant-home-dark.png" width="240" alt="Merchant home in dark mode"> |

## Run it

Needs Node 22, Xcode and CocoaPods for iOS, Android Studio and JDK 17 for Android, and the API running (`make dev` in smqr-api).

```sh
make deps        # npm ci and pod install
make start       # Metro
make ios         # or: make android
```

`make` lists every command. Full setup, real phones and common problems: `docs/SETUP.md`.

## What is here

| Path | What it is |
|---|---|
| `src/` | The app: screens, API client, scanner, security (pinning, Keychain/Keystore storage) |
| `src/config.ts` | API URL, pinned keys and app settings for each environment |
| `vendor/smqr/` | A copy of `@smqr/core` from smqr-api, compiled on install. Refresh with `make sync-smqr` |
| `android/`, `ios/` | Native projects |
| `patches/` | patch-package fixes, applied on install |
| `scripts/` | Screenshot capture and the library sync |
| `docs/` | Setup, release builds, screenshots |

## Checks

```sh
make check       # typecheck, lint and test
make js-bundle   # production Android JS bundle, as CI builds it
```

## Release

`make bundle` (Play Store AAB), `make apk`, and Xcode Archive for iOS. Signing keys, pinned certificates and the store steps: `docs/DEPLOY.md`.

## Security rules for this repo

- No secret goes in git: keystores (other than the debug one), Firebase files and `.env` files are ignored, and CI runs gitleaks.
- The release app refuses to start without two pinned API keys, and never asks for the mobile money PIN.
