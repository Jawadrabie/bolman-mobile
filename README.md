# Bolman

[![CI](https://github.com/Jawadrabie/bolman-mobile/actions/workflows/ci.yml/badge.svg)](https://github.com/Jawadrabie/bolman-mobile/actions/workflows/ci.yml)

A Flutter app for intercity buses in Syria: passengers book seats and carry QR tickets, drivers scan them at boarding. Arabic and English, light and dark. [العربية](README.ar.md)

| Search in plain words | Choose a seat | Pay while the seat is held | Ticket | Driver |
|---|---|---|---|---|
| ![Search screen with the text Aleppo to Damascus tomorrow](docs/screenshots/home-en.png) | ![Seat map with seat 10 selected](docs/screenshots/seats-en.png) | ![Arabic payment screen with a countdown, dark mode](docs/screenshots/payment-ar-dark.png) | ![Ticket with a QR code](docs/screenshots/ticket-en.png) | ![Driver's trip list](docs/screenshots/driver-en.png) |

These are the demo app running in Chrome at phone size, taken by [`tool/take_screenshots.mjs`](tool/take_screenshots.mjs).

## The boarding pass is native Android

| Boarding pass, Arabic | Boarding pass, dark | Home screen widget | Reminder |
|---|---|---|---|
| ![Compose boarding pass in Arabic with a countdown and a QR code](docs/screenshots/android-boarding-pass-ar.png) | ![The boarding pass in dark mode](docs/screenshots/android-boarding-pass-dark.png) | ![Glance widget showing the next trip](docs/screenshots/android-widget.png) | ![Notification reminding the passenger of the trip](docs/screenshots/android-reminder.png) |

Taken on an Android 15 emulator without Google services. Jetpack Compose, Glance and WorkManager read the tickets from Room, so tapping the widget or the reminder opens the pass without starting Flutter.

## Run it in one minute

No keys, no account, no backend:

```bash
flutter pub get
flutter run --dart-define=DEMO_MODE=true
```

Log in with one tap as a passenger or a driver. Things to try:

- **Lose a seat.** Seat 7 looks free on every trip, but another passenger takes it the moment you try to hold it.
- **Run out of money.** Book five seats at 60,000 with a balance of 250,000.
- **Scan tickets.** As the driver, open *Scan QR* and use the buttons for a valid ticket, a used one, and one for another trip.
- **Go offline.** Open the ticket of an upcoming booking, then choose *Offline* under Settings, *Simulated network*, and open it again.

The wallet holds a demo balance. No real money is involved anywhere in this project.

## Hard problems and how they are solved

**Two people want the same seat.** `lock_seats` on the server holds a seat for five minutes, and only one request can win. The loser sees the refreshed map with the other chosen seats still selected ([`seat_cubit.dart`](lib/features/booking/presentation/seat_cubit.dart)). The winner sees a countdown that is computed from the clock, so it is still right after the app was in the background ([`seat_hold_banner.dart`](lib/features/booking/presentation/widgets/seat_hold_banner.dart)).

**Paying exactly once.** The server checks the hold, takes the money and issues the tickets in one database transaction. In the app, a second tap is ignored. If the connection drops while paying, the app does not guess: it says the payment is unconfirmed and points to the bookings ([`booking_cubit.dart`](lib/features/booking/presentation/booking_cubit.dart)).

**A ticket shown twice.** The server marks a ticket as used in the same call that accepts it ([`scan_ticket_qr`](https://github.com/Jawadrabie/bolman-web-dashboard/blob/main/supabase/migrations/20260826170000_scan_ticket_qr_expected_trip.sql)). Scanning therefore needs a connection, and a scan that never reached the server is shown as "not checked", not as "invalid" ([why](docs/adr/0003-online-only-scanning.md)).

**No signal at the station.** Upcoming bookings and tickets stay readable offline, with the time they were saved. National IDs and phone numbers are not stored ([`prefs_booking_cache.dart`](lib/features/booking/data/prefs_booking_cache.dart)). On Android, tickets also go to a native boarding pass with a widget and a reminder ([`android/boardingpass`](android/boardingpass), [why](docs/adr/0002-native-boarding-pass.md)).

The SQL for seat holds, payment and refunds is not public. The demo backend follows the same rules in Dart ([`demo_store.dart`](lib/data/demo/demo_store.dart)).

## Architecture

```mermaid
flowchart TB
  subgraph Flutter
    UI[Screens] --> Cubits
    Cubits --> Contracts[Repository interfaces]
    Cubits --> Rules[Booking rules, trip query parser]
    DI[app_dependencies.dart] -. chooses .-> Contracts
    Contracts --> Supa[Supabase repositories]
    Contracts --> Demo[Demo repositories, in memory]
    Cubits --> Cache[Booking cache]
    Cubits --> Service[BoardingPassService]
  end
  Supa --> Backend[(Supabase: Postgres functions, auth, storage)]
  Service -- Pigeon --> Bridge
  subgraph Android [Android, Kotlin]
    Bridge[BoardingPassBridge] --> Repo[TicketRepository]
    Repo --> Room[(Room)]
    Repo --> Work[WorkManager reminder]
    Repo --> Widget[Glance widget]
    Room -- Flow --> VM[ViewModel, StateFlow] --> Compose[Compose boarding pass]
  end
```

Code is grouped by feature under `lib/features/`, each with `domain`, `data` and `presentation` where it needs them. Decisions are recorded in [`docs/adr`](docs/adr).

**Flutter:** flutter_bloc, go_router, supabase_flutter, Firebase Messaging, mobile_scanner, qr_flutter. **Android:** Coroutines and Flow, Room, Jetpack Compose with Material 3, Glance, WorkManager, Pigeon.

## Tests

| What | Tests | Run |
|---|---|---|
| Dart: booking, offline use, scanning, session, search parser, seat map, and the whole booking flow in both languages at normal and 1.5x text | 111 | `flutter test` |
| Edge function logic | 5 | `node --test supabase/functions/parse-trip-search/logic.test.ts` |
| Kotlin: view model, database, reminder time, QR code, Compose screen | 20 | `cd android && ./gradlew :boardingpass:testDebugUnitTest` |
| On a device: booking until the native boarding pass has the ticket | 1, run on an Android 15 emulator, not yet in CI | `flutter test integration_test --dart-define=DEMO_MODE=true -d <device>` |

Line coverage from `flutter test --coverage`: 88.7% of the booking rules, cache and cubits, and 44.7% of all Dart files the tests load. The gap is mostly screens and the Supabase repositories, which are not tested.

## Run it against Supabase

```bash
flutter run --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR-KEY
```

Push notifications also need your own `android/app/google-services.json`. Without that file the app still builds. The admin panel is in [bolman-web-dashboard](https://github.com/Jawadrabie/bolman-web-dashboard).

## Known limits and next steps

- The native boarding pass is Android only. iOS and the web use the Flutter ticket screen.
- The demo backend repeats the server's rules in Dart. Its tests say nothing about the SQL.
- Offline copies exist only for bookings that were opened or listed while online.
- Free-text search uses fixed rules. A server function that asks Gemini for harder sentences is [written but not deployed](supabase/functions/parse-trip-search).
- Messages that come from the server, such as scan results, are in Arabic only.
- The boarding pass, widget and reminder were checked on an emulator, not yet on a physical phone or with TalkBack.
- The application id is still `com.example.bolman_mobile`, and there is no release signing.

AI coding tools were used in this project. The changes were reviewed and tested.
