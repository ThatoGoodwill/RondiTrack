# RondiTrack — today's tutor walkthrough

This document separates functionality checked in source code from physical-device
or live API demonstrations that still need evidence. Use the code on **main**, merged through PR #16; do not describe a proposed feature as a live-tested feature.

## Get the dev app running

On Windows in the cloned RondiTrack repository, start with the read-only diagnosis:

```powershell
cd mobile
powershell -ExecutionPolicy Bypass -File .\\tool\\Preflight-Demo.ps1
```

Then run:

```powershell
cd mobile
flutter doctor
flutter create . --org za.co.thatogoodwill --project-name ronditrack_mobile --platforms android,ios
python tool/setup_android_flavors.py
flutter pub get
dart run build_runner build
flutter run --flavor dev --dart-define-from-file=config/dev.json
```

The API must run locally at **http://localhost:8085 on the host**. The Android
emulator uses **10.0.2.2:8085** to reach that host. If using Docker, check
`docker compose ps` and `docker compose logs api --tail=60`. The emulator
and host must run together. An installed APK on a tutor's separate phone cannot
reach this emulator-only address. For a real phone use a reachable HTTPS staging
API and the staging flavour instead.

Run the API and the *seeded database* using the repository's existing Docker
Compose and development secrets; do not paste passwords into GitHub or a commit.

## Demo steps to perform and explain

1. Sign in with an actual API account. Explain that the access JWT is memory
   only; the rotating refresh token comes from the API Set-Cookie header.
2. Open Home. Roles are read from **each stokvel membership**, never a global
   role in the token. View Paid, Owed and Arrears from API responses.
3. IMPORTANT: the existing API demo seed was created with cycles ending **31
   October 2026**. On 30 November, the automatic cycle-close job may have
   closed them. Sign in as Lerato (Treasurer of **Umoja Grocery Club**),
   select **Open a new cycle**, provide a new label and future end date, and
   confirm the new cycle appears. If the old database has other open cycles,
   close them through the authorised API workflow before creating a second.
4. Open that stokvel, enter the contributions list and filter by South
   African date. Explain the half-open UTC interval for a South African day.
5. Record a small test contribution. Explain that the app creates one UUID
   idempotency key when the intent is queued and reuses it on every retry.
   Do **not** call it paid until the server returns success.
6. Turn the emulator network off, inspect cached Home and the pending payment.
   Turn the network back on and tap **Try sending pending payments**.
7. Go to Profile and sign out. Explain that access, stored refresh cookie,
   cached home data and queued payments must all be wiped before another
   family member signs in. If a payment is pending, verify its result first.
8. Demonstrate an invalid invitation link. Its 404 must not reveal another
   stokvel's data.
9. Show tests: `flutter test`, `dart analyze --fatal-infos`, and the GitHub
   Actions logs. Do not claim checks green until they actually pass.

## How to explain the architecture

```text
Widgets -> Riverpod providers -> domain interfaces -> API repositories
                                               -> typed data mappers
Dio -> network interceptor -> RondiTrack ASP.NET API -> PostgreSQL
Drift -> cached summary (last fetched) + pending-payment outbox
```

A phone must never invent payout order, arrears, paid totals or membership.
The API owns those decisions; Flutter renders them. Retries are allowed only
where they are safe, with idempotency keys for contributions.

## Known unverified requirements

- Full live/phone demonstrations and screenshots, certificate signing, Firebase
  sender/device registration, proof-photo upload, TalkBack verification,
  Golden comparisons and a complete CI green run require further work.
- The selected OpenAPI contract and checks are not yet a full byte-for-byte
  API-generated contract comparison.
- The paid/rejected status user feedback and outbox automatic background sync
  need further refinement.
- Do not enter passwords, refresh cookies, JWTs, APK signing keys or Firebase
  service-account files into issues or pull requests.
