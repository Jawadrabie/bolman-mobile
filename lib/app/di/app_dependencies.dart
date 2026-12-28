import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/booking/data/prefs_booking_cache.dart';
import '../../features/booking/domain/booking_cache.dart';
import '../../features/tickets/domain/boarding_pass_service.dart';
import '../../core/config.dart';
import '../../core/fcm_service.dart';
import '../../features/search/data/supabase_trip_query.dart';
import '../../features/search/domain/trip_query_interpreter.dart';
import '../../core/push_service.dart';
import '../../data/demo/demo_auth_repository.dart';
import '../../data/demo/demo_network.dart';
import '../../data/demo/demo_repositories.dart';
import '../../data/demo/demo_store.dart';
import '../../features/auth/data/supabase_auth_repository.dart';
import '../../features/auth/domain/auth_repository.dart';
import '../../features/booking/data/supabase_booking_repository.dart';
import '../../features/booking/domain/booking_repository.dart';
import '../../features/driver/data/supabase_driver_repository.dart';
import '../../features/driver/domain/driver_repository.dart';
import '../../features/notifications/data/supabase_notification_repository.dart';
import '../../features/notifications/domain/notification_repository.dart';
import '../../features/search/data/supabase_trip_repository.dart';
import '../../features/search/domain/trip_repository.dart';
import '../../features/wallet/data/supabase_wallet_repository.dart';
import '../../features/wallet/domain/wallet_repository.dart';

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
    required this.bookingCache,
    this.tripQuery = const LocalTripQueryInterpreter(),
    this.boardingPass = const NoBoardingPassService(),
    this.demo,
  });

  factory AppDependencies.supabase({BoardingPassService boardingPass = const NoBoardingPassService()}) =>
      AppDependencies(
        auth: SupabaseAuthRepository(),
        cities: SupabaseCityRepository(),
        trips: SupabaseTripRepository(),
        seats: SupabaseSeatRepository(),
        bookings: SupabaseBookingRepository(),
        wallet: SupabaseWalletRepository(),
        notifications: SupabaseNotificationRepository(),
        driver: SupabaseDriverRepository(),
        push: FcmService(),
        bookingCache: PrefsBookingCache(),
        tripQuery: AppConfig.aiSearch
            ? const AssistedTripQueryInterpreter(askTripSearchFunction)
            : const LocalTripQueryInterpreter(),
        boardingPass: boardingPass,
      );

  factory AppDependencies.demo({
    DemoStore? store,
    DemoNetwork? network,
    BoardingPassService boardingPass = const NoBoardingPassService(),
  }) {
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
      bookingCache: PrefsBookingCache(clock: s.now),
      boardingPass: boardingPass,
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
  final BookingCache bookingCache;
  final TripQueryInterpreter tripQuery;
  final BoardingPassService boardingPass;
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
          RepositoryProvider.value(value: bookingCache),
          RepositoryProvider.value(value: tripQuery),
          RepositoryProvider.value(value: boardingPass),
          RepositoryProvider<DemoControls?>.value(value: demo),
        ],
        child: child,
      );
}
