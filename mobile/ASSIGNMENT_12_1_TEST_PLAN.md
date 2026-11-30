# Assignment 12.1 — tests, performance and privacy

Status: **implementation and evidence in progress**. Never label a device,
performance or Sentry test as complete without its actual output.

## Rules that cost money or privacy

| Rule | Test |
| --- | --- |
| One rotation for three expired requests | `session_manager_test.dart` |
| A late refresh cannot sign somebody in after logout | `session_manager_test.dart` |
| Every payment retry keeps its original idempotency key | `outbox_test.dart` |
| A 429 keeps the pending payment and the server's wait | `outbox_refusals_test.dart` |
| A 409 removes a refused payment | `outbox_refusals_test.dart` |
| Sign-out empties the member's cached rows | `cache_database_test.dart` |
| Rands and cents are exact and parser refuses ambiguity | `money_test.dart` |
| South African 00:30 time is assigned to the correct day | `sast_day_test.dart` |
| Network logs never expose secrets or names | `network_logging_test.dart` |
| Foreign stokvels never show permission details | `router_test.dart` and `failure_widget_test.dart` |

These are the automated checks; an Android TalkBack walk-through, a three-run
emulator integration journey, and a live API seed test remain separate evidence.

## Test layers

- Unit: monetary values, SAST day bounds, cookie parsing, failures and outbox.
- Provider: independent authentication, home repositories and cache isolation.
- Widget: Home, not-found and rate-limit states, form semantics.
- Integration: real emulator sign-in, record contribution, cycle and sign-out
  (still awaiting a verified emulator environment).
- Live: isolated seeded API, skipped without runtime credentials.

Flutter CI should use `flutter test --coverage`; a separate tool computes
coverage from non-generated lines. The floor is an **initial conservative 10%**
until the first measured run establishes a defensible higher baseline. Do not
claim a coverage percentage without the CI output.

## Privacy: what leaves the phone

| Data or channel | Destination | Rule |
| --- | --- | --- |
| HTTPS API calls | RondiTrack API | Token in memory; no token or cookie in logs |
| Refresh cookie | RondiTrack auth endpoints only | Persisted only in secure storage |
| Request summary logs | Development console | Redacted method/path/status/timing and correlation ID |
| Sentry / crash reports | Not enabled in this branch | No member data is sent |
| Analytics | Not configured | No events sent |
| Firebase notifications | Not yet configured | No push payloads leave the phone |

No member names, amounts, email addresses, query values, cookies, bearer tokens,
or proof files belong in diagnostics. The API correlationId is safe to report.
Expected 400/401/403/404/409/429 errors are normal operation, not crash reports.
Any future Sentry integration must be opt-in per flavour and scrub events before
transmission. POPIA responsibilities remain with the app operator.

## Measurements and remaining checks

The assignment still requires recording DevTools before/after rebuild counts
and frame timings on an Android device; an emulator integration test repeated
three times; goldens with Alchemist across two themes; TalkBack, tap targets,
a deliberate three-test red/green exercise, and a signed-off coverage floor.
A green Flutter CI does **not** establish that those external checks happened.
