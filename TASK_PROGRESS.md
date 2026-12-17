# Platform Attestation Integration Progress

## Step 1 — Inspect existing authentication flow (complete)

- `TokenService.fetchToken()` already returns an in-memory cached JWT when it is
  valid and shares concurrent acquisition through `_inFlightTokenRequest`.
- On cache miss, the current flow sends `GET Urls.getPowChallenge`, solves the
  response's `challenge` and `difficulty`, then posts
  `grant_type=authorization_smart`, `challenge`, and `nonce` to
  `Urls.getToken`.
- The existing JWT validity check reads the JWT `exp` claim and applies a
  30-second buffer. The token currently appears to be cached in memory; no
  secure JWT storage path was found in `TokenService`.
- Dart attestation and PoW helpers already exist under `lib/core/security/`.
  The `app_attest` package is already declared and resolved. An `AppIntegrity`
  method-channel bridge also exists in Android native code; no native files
  have been changed.

## Step 2 — Confirm backend wire contract (complete)

- The user confirmed that `lib/core/security/client_auth_service.dart` is the
  approved backend contract. Integration will use only its existing
  POST challenge, verify, and iOS registration routes and the fields already
  present in that scaffold.
- The currently active `TokenService` protocol does not submit attestation;
  it will be replaced only at the new-token acquisition boundary.

## Step 3 — Integrate attestation into cached JWT acquisition (complete)

- Keep the existing JWT cache, expiry checks, request generation invalidation,
  and shared in-flight Future.
- On cache miss/expiry only, prepare the platform provider, register an iOS
  App Attest key if absent, solve the challenge PoW, generate platform proof,
  and submit the approved verify request.
- Fail closed on unsupported platform, expired challenge, provider/attestation
  failure, invalid response, or backend rejection.
- Keep ordinary API request call sites unchanged.
- Android Play Integrity and iOS App Attest use the existing
  `ClientAttestationService`; iOS registration keys are stored in
  `FlutterSecureStorage` only after backend registration succeeds.
- PoW runs with Flutter `compute()` in a background isolate, preserving the
  prior token flow's UI responsiveness while reusing `ClientPowService`.
- No dependency or native project file changes were needed.

## Step 4 — Unit tests and validation (complete)

- Unit tests cover Android verify payloads, iOS key registration/assertions,
  challenge expiry, fail-closed challenge/attestation errors, JWT expiry,
  in-flight sharing, cache reuse, and request invalidation.
- `flutter test test\client_pow_service_test.dart test\client_auth_service_test.dart test\token_service_attestation_test.dart test\route_tracker_test.dart` passed (13 tests).
- `flutter analyze` on the changed Dart files reported no errors; it reports
  three `prefer_initializing_formals` infos in the existing scaffold's
  constructor.
- `git diff --check` on the scoped files passed.
- Flutter hot restart succeeded on the connected Android app.
- `flutter build apk --debug` succeeded after the final PoW isolate change.

## Changed and added files

- Modified: `lib/core/security/client_auth_service.dart`
- Modified: `lib/core/security/client_pow_service.dart`
- Modified: `lib/core/security/models/client_auth_service_model.dart`
- Modified: `lib/network/token_service.dart`
- Modified: `lib/network/urls.dart`
- Added: `test/client_auth_service_test.dart`
- Added: `test/client_pow_service_test.dart`
- Added: `test/token_service_attestation_test.dart`
- Added: `TASK_PROGRESS.md`

No dependency manifests, Android files, or iOS files were changed.

## Platform setup prerequisites

- `app_attest` is already declared in `pubspec.yaml`; no package installation
  or dependency manifest update was required.
- Android builds must supply the already-present
  `PLAY_INTEGRITY_CLOUD_PROJECT_NUMBER` dart define from the selected build
  configuration and have Play Integrity enabled/linked in Play Console.
- iOS requires the App Attest capability/entitlement for the app identifier
  and server-side validation of the registered attestation key/assertions.
- No Android/iOS native files were changed. Backend verification for the
  approved client-auth contract must be deployed and enabled on the server.

## Step 5 — Copy-ready backend request/response contracts (complete)

- Added `backend-example/Models/ClientAttestationContracts.cs` with JSON
  property names matching the Flutter challenge, registration, and verify
  payloads.
- This Flutter workspace contains no `.sln`/`.csproj` or ASP.NET backend, so
  the C# contract file could not be compiled here. It is a copy-ready contract
  snippet, not a complete server-side verifier or deployable endpoint.
- The backend controller must use these fields and must still perform
  server-side PoW, Google Play Integrity, and Apple App Attest verification
  before issuing a JWT.

## Step 6 — Correcting the token challenge purpose (complete)

- Changed the JWT-acquisition challenge purpose from `login` to `api_token`.
- The app acquires a shared JWT used across multiple API endpoints, so the
  purpose now identifies token acquisition rather than a user login or a
  specific downstream API endpoint.
- Added assertions covering the purpose on Android and iOS token challenge
  requests; iOS device registration continues to use its separate `register`
  purpose.
