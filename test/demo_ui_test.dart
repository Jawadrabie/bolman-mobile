import 'package:bolman_mobile/app/di/app_dependencies.dart';
import 'package:bolman_mobile/app/settings_cubit.dart';
import 'package:bolman_mobile/data/demo/demo_network.dart';
import 'package:bolman_mobile/data/demo/demo_store.dart';
import 'package:bolman_mobile/features/booking/presentation/passengers_screen.dart';
import 'package:bolman_mobile/features/booking/presentation/payment_screen.dart';
import 'package:bolman_mobile/features/booking/presentation/seats_screen.dart';
import 'package:bolman_mobile/features/onboarding/presentation/onboarding_screen.dart';
import 'package:bolman_mobile/features/search/presentation/home_screen.dart';
import 'package:bolman_mobile/features/search/presentation/trip_details_screen.dart';
import 'package:bolman_mobile/features/tickets/presentation/ticket_screen.dart';
import 'package:bolman_mobile/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  /// Looping animations never settle, so advance time in fixed steps instead.
  Future<void> advance(WidgetTester tester, [int steps = 12]) async {
    for (var i = 0; i < steps; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// The default test font draws every glyph as a full square, so text is far
  /// wider than on a phone. Only overflow reports are dropped; this test is
  /// about the flow, and layout has to be checked on a device.
  void ignoreOverflow() {
    final report = FlutterError.onError!;
    FlutterError.onError = (details) {
      if (!details.exceptionAsString().contains('overflowed by')) report(details);
    };
    addTearDown(() => FlutterError.onError = report);
  }

  for (final locale in ['ar', 'en']) {
    testWidgets('a passenger books a seat and sees the ticket ($locale)', (tester) async {
      ignoreOverflow();
      tester.view
        ..physicalSize = const Size(1080, 2400)
        ..devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({OnboardingScreen.seenKey: true});
      final store = DemoStore();
      final deps = AppDependencies.demo(store: store, network: DemoNetwork(normalLatency: Duration.zero));

      await tester.pumpWidget(buildBolmanApp(deps, SettingsCubit(SettingsState(locale: locale))));
      await advance(tester, 50);
      await tester.ensureVisible(find.byKey(const Key('demo-login-passenger')));
      await tester.tap(find.byKey(const Key('demo-login-passenger')));
      await advance(tester, 20);
      expect(find.byType(HomeScreen), findsOneWidget);

      final trip = (await tester.runAsync(deps.trips.upcoming))!.firstWhere((t) => t.id == 'trip-1-0');
      GoRouter.of(tester.element(find.byType(HomeScreen))).push('/trip', extra: trip);
      await advance(tester);
      await tester.tap(
        find.descendant(of: find.byType(TripDetailsScreen), matching: find.byType(FilledButton)).last,
      );
      await advance(tester);

      expect(find.byType(SeatsScreen), findsOneWidget);
      await tester.tap(find.descendant(of: find.byType(SeatsScreen), matching: find.text('10')).first);
      await advance(tester, 3);
      await tester.tap(find.descendant(of: find.byType(SeatsScreen), matching: find.byType(FilledButton)));
      await advance(tester);

      final fields = find.descendant(of: find.byType(PassengersScreen), matching: find.byType(TextFormField));
      await tester.enterText(fields.at(0), 'Sami Test');
      await tester.enterText(fields.at(2), '12345678901');
      await tester
          .tap(find.descendant(of: find.byType(PassengersScreen), matching: find.byType(FilledButton)));
      await advance(tester);

      final pay = find.descendant(of: find.byType(PaymentScreen), matching: find.byType(FilledButton));
      await tester.ensureVisible(pay);
      await tester.tap(pay);
      await advance(tester, 20);

      expect(find.byType(TicketScreen), findsOneWidget);
      expect(find.byType(QrImageView), findsOneWidget);
      expect(store.signedIn!.balance, 190000);
      await tester.pumpWidget(const SizedBox());
      await advance(tester, 30);
    });
  }
}
