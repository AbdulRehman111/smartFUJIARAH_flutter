
# smartfujairah

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
flutter clean
flutter pub get
flutter build ios


## Compile-time Dart defines

These values are read with `String.fromEnvironment` or `bool.fromEnvironment`.
Pass them at build time with `--dart-define=NAME=value`.

| Define | Type | Default | Purpose |
| --- | --- | --- | --- |
| `SMARTFUJAIRAH_USE_STAGING` | `bool` | `false` | Uses staging hosts for the main API services when `true`. |
| `SMARTFUJAIRAH_WALLET_USE_STAGING` | `bool` | `false` | Uses staging hosts for wallet services when `true`. This setting is independent from the main API setting. |
| `SMARTFUJAIRAH_DIAGNOSTICS_URL` | `String` | empty | HTTPS URL of the backend diagnostics endpoint. When unset or invalid, client API failure reports are not submitted. |

Boolean values must be `true` or `false`. Builds default to production API hosts.
Set staging defines only for builds intentionally targeting staging.

### Production Android build

```bash
flutter build appbundle --release
```

### Staging Android build

```bash
flutter build appbundle --release \
  --dart-define=SMARTFUJAIRAH_USE_STAGING=true \
  --dart-define=SMARTFUJAIRAH_WALLET_USE_STAGING=true
```

### Enable API failure reporting

The backend must first deploy the endpoint described in
[`backend-example/README.md`](backend-example/README.md). Supply its real HTTPS
URL when building; do not include credentials or tokens in the URL.

```bash
flutter build appbundle --release \
  --dart-define=SMARTFUJAIRAH_DIAGNOSTICS_URL=https://api.fujmun.gov.ae/api/client-diagnostics
```

The reporter submits metadata-only failures from calls through the shared
`ApiClient`. Calls that bypass `ApiClient` are not included. Check the backend's
configured logging provider to review and retain submitted reports.

### iOS release build

```bash
flutter build ipa --release
```

Add the same `--dart-define` options to the command when building a staging app
or enabling the diagnostics endpoint.
FLUTTER Build commands

live
flutter build appbundle --release   --dart-define-from-file=config/prod.json

flutter build appbundle --release --dart-define-from-file=config/prod.json --obfuscate --split-debug-info=build/symbols
flutter build appbundle --release   --dart-define-from-file=config/prod.json   --obfuscate   --split-debug-info=build/symbols/1.0.0+100

iOS:
flutter build ipa --release  --dart-define-from-file=config/prod.json  --obfuscate  --split-debug-info=build/symbols/ios/1.0.0+1

staging

flutter build appbundle --release   --dart-define-from-file=config/dev.json

Flutter Run 

flutter run --dart-define-from-file=config/dev.json

flutter run --dart-define-from-file=config/prod.json
