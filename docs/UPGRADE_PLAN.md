# Upgrade plan

Work happens on the `portfolio-upgrade` branch. An item is ticked only after it was checked on a real run.

## Phase 0: baseline (before any change)

| Check | Result |
|---|---|
| `flutter analyze` | No issues |
| `flutter test` | 1 test, a placeholder (`expect(true, isTrue)`) |
| `flutter build apk --debug` | Not measured: the Gradle 8.11.1 download kept failing on this network |
| Clone and run without keys | Needs `google-services.json`, which is not in the repository |

## Phase 1: demo mode

- [x] Repository interfaces with Supabase and demo implementations, chosen in one composition root
- [x] Demo data: 8 Syrian cities, 30 trips relative to today, wallet, bookings, passenger and driver accounts
- [x] Seat hold with expiry, seat taken by someone else, insufficient balance, refund, ticket scan outcomes
- [x] Slow and offline network simulation
- [x] No Supabase or Firebase start-up in demo mode
- [x] No hard-coded Supabase URL or key in `lib/` and `tool/`, and a clear screen when keys are missing
- [x] Demo flow checked in Chrome, in Arabic and English
- [x] Demo flow checked on an Android emulator

## Phase 2: architecture

- [x] Code split by feature; no hand-written UI file over about 350 lines
- [x] Typed failures instead of matching error text in the UI
- [x] Booking rules in pure Dart
- [x] Double tap on pay, app resume during a seat hold, session expiry

## Phase 3: native Android boarding pass

- [x] Written: Pigeon bridge, Room, Compose screen, Glance widget, WorkManager reminder, tests
- [x] Compiled, 20 Kotlin tests passing
- [x] Checked on an emulator: brightness, widget, reminder and opening the pass from both, Arabic and dark mode
- [ ] Checked with TalkBack and on a physical phone

## Phase 4: offline and quality

- [x] Upcoming bookings and tickets readable offline with an "updated at" note
- [x] Retry on every main screen, "not checked" for scans without a connection
- [x] Seat map semantics and tap targets, booking flow at 1.5x text
- [x] Same translation keys in both languages, no hard-coded form texts
- [x] Fonts bundled instead of downloaded
- [ ] Contrast check of all screens

## Phase 5: smart trip search

- [x] Deterministic parser for both languages, used in the search form
- [x] Edge function with tests for its logic, not deployed

## Phase 6: tests and CI

- [x] Unit, cubit and widget tests; strict lints without warnings
- [x] Integration test written
- [x] CI workflow file
- [x] Integration test run on an emulator
- [x] Android lint: no errors, dependency update warnings only
- [ ] First CI run on GitHub (needs a push)
- Skipped: golden tests. Text is drawn differently on Windows and on the Linux CI machines, so they would fail for no reason.

## Phase 7: README

- [x] English and Arabic README, real screenshots, three decision records
