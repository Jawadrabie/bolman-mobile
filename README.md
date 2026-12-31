# Bolman Mobile

A Flutter app for intercity bus travel with two roles in one app. Passengers find a trip, choose seats on the bus layout, pay from a wallet and board with a QR ticket. Drivers see their trips and passenger list, and scan tickets at the door. Arabic and English, light and dark.

| Home | Seats | Ticket | Driver |
|---|---|---|---|
| ![Home](docs/screenshots/home.png) | ![Seat selection](docs/screenshots/seats.png) | ![QR ticket](docs/screenshots/ticket.png) | ![Driver trips](docs/screenshots/driver.png) |

## Try it without an account

The demo runs on fictional data inside the app. No backend or keys are needed.

```bash
git clone https://github.com/Jawadrabie/bolman-mobile.git
cd bolman-mobile
flutter pub get
flutter run -d chrome --dart-define=DEMO_MODE=true
```

Choose passenger or driver on the login screen. Restarting the app restores the original data. The driver's scanner has a sample ticket button, so you can try it without a camera.

## What it does

**Passengers**
- Search by city and date, and compare companies by price or departure time.
- Pick seats, which stay locked to you for five minutes while you finish.
- Pay from the wallet, then show or share the QR ticket.
- Change, cancel with a refund, or pay for a pending booking, and rate a finished trip.

**Drivers**
- See the current trip, upcoming trips and past trips.
- Open the passenger list with seats and boarding status.
- Scan tickets. A used, cancelled or wrong-trip ticket is rejected with the reason.

## How it works

- `flutter_bloc` cubits hold screen state, [`lib/data/repositories.dart`](lib/data/repositories.dart) is the only file that talks to the backend, and `go_router` sends each role to its own shell.
- Booking, seat locks, refunds and scans run as Postgres functions in Supabase, so two passengers cannot buy the same seat.
- In demo builds, [`lib/demo`](lib/demo) replaces only the HTTP client. Screens, cubits and repositories are the same code as in production, and the tests run against it.
- Trip times are shown in Syrian time whatever the phone's time zone is.

## Run it with Supabase

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-KEY
```

Without these values the app uses the original project, which may be offline. The keys in the source are Supabase publishable and Firebase client keys: they identify the project, and access is controlled by Row Level Security. The database schema is not in this repository.

For push notifications on Android, add your own `google-services.json` to `android/app/`.

| Command | Purpose |
|---|---|
| `flutter test` | Booking, refund, seat lock and ticket scan rules |
| `flutter analyze` | Static analysis |
| `flutter build web --dart-define=DEMO_MODE=true` | Build the demo for static hosting |

## Related

- [Bolman Web Dashboard](https://github.com/Jawadrabie/bolman-web-dashboard): the admin side for companies and the platform.
- [AsmaaHamwi/bolman_mobile](https://github.com/AsmaaHamwi/bolman_mobile): earlier commit history of this project.

## بالعربية

تطبيق لحجز رحلات الباصات بين المحافظات، يخدم الراكب والسائق. لتجربته دون حساب أو خادم، شغّل `flutter run -d chrome --dart-define=DEMO_MODE=true` واختر دورًا من شاشة الدخول.
