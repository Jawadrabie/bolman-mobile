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
- [x] Seat lock with expiry, seat taken by someone else, insufficient balance, refund, ticket scan outcomes
- [x] Slow and offline network simulation
- [x] No Supabase or Firebase start-up in demo mode
- [x] No hard-coded Supabase URL or key in `lib/` and `tool/`, and a clear screen when keys are missing
- [ ] Demo flow checked on an emulator

## Phase 2: architecture

- [x] Seat lock lifetime, change cutoff, price and segment overlap in pure Dart
- [ ] Split the large UI, cubit and repository files by feature
- [ ] Typed failures instead of matching error text
- [ ] Double tap on pay, app resume during a seat lock, session expiry

## Phase 3: native Android boarding pass

- [ ] Pigeon bridge, Room, Compose screen, Glance widget, WorkManager reminder, Kotlin tests

## Phase 4: offline and quality

- [x] Test that Arabic and English have the same translation keys
- [ ] Offline bookings, retry states, seat grid semantics, text scaling
- [ ] Move the remaining hard-coded Arabic strings (passenger form) to the translations

## Phase 5: smart trip search

- [ ] Deterministic parser, then the optional edge function

## Phase 6: tests and CI

- [x] Demo backend, error mapping and booking flow tests
- [x] CI workflow file for format, analysis, tests and the demo APK
- [ ] First CI run on GitHub (needs a push)
- [ ] Cubit, widget, golden and integration tests; Android lint

## Phase 7: README

- [ ] English README with real screenshots, Arabic version in `README.ar.md`, decision records
