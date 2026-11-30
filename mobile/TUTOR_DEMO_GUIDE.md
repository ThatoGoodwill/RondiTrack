# RondiTrack — tutor walkthrough (30 November 2026)

This is an honest demonstration checklist, not a claim that every Week 11/12
rubric item has been finished. Use the latest branch only after checking its
**Mobile foundations CI** and **Build RondiTrack demo APK** workflow statuses.

## What each assignment changed

- **11.1 — Real Data (PR #15):** Dio, server JSON wire models, typed failures,
  response-to-domain mapping, and privacy-safe HTTP logging. The mobile checks
  on the 11.1 branch passed; a live server-seed verification is still required.
- **11.2 — Sign-in (PR #17):** registration form, configured refresh cookie,
  secure storage, one refresh for concurrent expired requests, restore on launch,
  and local-first shared-phone sign-out with a dev persona login screen.
- **11.3 — Offline and lists (PR #18):** Drift cache, queued payments with a
  stable idempotency key and six-day maximum age, SAST day conversion, a
  compact payment form, manual retry of pending payments and paged contribution
  browsing.
- **12.1 — Tests & privacy (PR #19):** tests for cache and refused payments,
  a provisional coverage check and an explicit privacy/test plan.
- **12.2 — On the phone (PR #20):** strict push-route parser and an Android
  debug APK build workflow. Live Firebase push, signed release distribution and
  proof upload still require project configuration and backend changes.

## Show the actual app

Use the GitHub branch `feature/assignment-12-2-phone-release`. On a machine
with Flutter 3.47.7, Dart, Android SDK, Python and an Android emulator:

```powershell
git fetch origin
git checkout feature/assignment-12-2-phone-release
cd mobile
flutter doctor
flutter create . --org za.co.thatogoodwill --project-name ronditrack_mobile --platforms android,ios
python tool/setup_android_flavors.py
flutter pub get
dart run build_runner build
dart analyze --fatal-infos
flutter test
flutter run --flavor dev --dart-define-from-file=config/dev.json
```

In the default dev config the API address is `http://10.0.2.2:8085`.
That address works **only from the Android emulator on the same PC as the API**.
To use a Codespaces-hosted API instead, provide its reachable HTTPS URL at
run time; the API must allow the connecting client and have a seeded database.
Do **not** commit API signing keys, passwords or a public database URL.

The API is a separate .NET 10 service with PostgreSQL. In the API repo root,
configure `.env` with your private JWT signing key and Postgres credentials,
then launch the project's Docker Compose stack and confirm
`http://localhost:8085/openapi/v1.json` responds. If port 8085 isn't mapped,
use the actual API port.

## A tutor-friendly journey

1. Open the app. Demonstrate the real sign-in screen and register/sign in with a
   test account. The access token is not written to disk.
2. Open Home. Explain that it calls `GET /api/v1/me/home` and the server
   returns only the signed-in member's stokvels and amounts in integer cents.
3. Open a stokvel and its current cycle. Explain that the Treasurer role comes
   from this specific membership, not the JWT.
4. Open **Record contribution**, enter e.g. `R 150,50`; explain that Dart
   converts to 15050 integer cents. A retry keeps the same
   `Idempotency-Key` from the Drift outbox.
5. For offline testing, first load Home while online. Turn on airplane mode,
   queue a contribution, and observe **pending**, never falsely shown as paid.
   Reconnect and tap the pending-payment retry action. **Do not claim the
   offline restart scenario is proved until you test the same DB file twice.**
6. Open **All contributions**, apply a cycle/member filter and an SA calendar
   day. The server's `nextPageToken` ends paging; time bounds are always
   South African days, not the phone's location.
7. Sign out. Explain that tokens and member cache/outbox are wiped so the next
   family member does not see the first person's balances.
8. Show GitHub Actions and the relevant test files; explain which checks were
   green and which evidence is still missing.

## APK for the tutor

The `Build RondiTrack demo APK` GitHub Actions workflow generates and
uploads `RondiTrack-dev-debug-apk` from this branch. **This is a debug APK, not
a signed distribution release.** It is built with the emulator API address.
To use it on a physical phone, provide a reachable API deployment and rebuild
with its HTTPS address; the demo APK does not magically expose your laptop to
the phone.

## Honest review limitations

Do not demonstrate a real Firebase notification, proof upload, signed
production release, Sentry event or end-to-end offline/restart payment unless
the corresponding service and phone checks have actually succeeded. Those
require Firebase credentials, API device-registration endpoints and a signed
keystore workflow not present in this draft. The remaining work is explicitly
listed in PR #20.
