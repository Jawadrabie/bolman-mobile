import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/fcm_service.dart';
import '../../core/push_service.dart';
import '../../data/demo/demo_network.dart';
import '../../data/demo/demo_repositories.dart';
import '../../data/demo/demo_store.dart';
import '../../data/repositories.dart';
import '../../data/supabase/supabase_repositories.dart';

/// Lets demo-only widgets reach the simulated backend. Absent in real builds.
class DemoControls {
  const DemoControls({required this.store, required this.network});
  final DemoStore store;
  final DemoNetwork network;
}

/// The one place that decides which backend the app runs on.
class AppDependencies {
  const AppDependencies({
    required this.auth,
    required this.cities,
    required this.trips,
    required this.seats,
    required this.bookings,
    required this.wallet,
    required this.notifications,
    required this.driver,
    required this.push,
    this.demo,
  });

  factory AppDependencies.supabase() => AppDependencies(
        auth: SupabaseAuthRepository(),
        cities: SupabaseCityRepository(),
        trips: SupabaseTripRepository(),
        seats: SupabaseSeatRepository(),
        bookings: SupabaseBookingRepository(),
        wallet: SupabaseWalletRepository(),
        notifications: SupabaseNotificationRepository(),
        driver: SupabaseDriverRepository(),
        push: FcmService(),
      );

  factory AppDependencies.demo({DemoStore? store, DemoNetwork? network}) {
    final s = store ?? DemoStore();
    final n = network ?? DemoNetwork();
    return AppDependencies(
      auth: DemoAuthRepository(s, n),
      cities: DemoCityRepository(s, n),
      trips: DemoTripRepository(s, n),
      seats: DemoSeatRepository(s, n),
      bookings: DemoBookingRepository(s, n),
      wallet: DemoWalletRepository(s, n),
      notifications: DemoNotificationRepository(s, n),
      driver: DemoDriverRepository(s, n),
      push: DemoPushService(s),
      demo: DemoControls(store: s, network: n),
    );
  }

  final AuthRepository auth;
  final CityRepository cities;
  final TripRepository trips;
  final SeatRepository seats;
  final BookingRepository bookings;
  final WalletRepository wallet;
  final NotificationRepository notifications;
  final DriverRepository driver;
  final PushService push;
  final DemoControls? demo;

  Widget provideTo(Widget child) => MultiRepositoryProvider(
        providers: [
          RepositoryProvider.value(value: auth),
          RepositoryProvider.value(value: cities),
          RepositoryProvider.value(value: trips),
          RepositoryProvider.value(value: seats),
          RepositoryProvider.value(value: bookings),
          RepositoryProvider.value(value: wallet),
          RepositoryProvider.value(value: notifications),
          RepositoryProvider.value(value: driver),
          RepositoryProvider.value(value: push),
          RepositoryProvider<DemoControls?>.value(value: demo),
        ],
        child: child,
      );
}
