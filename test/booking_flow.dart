import 'dart:async';

import 'package:bolman_mobile/app/di/app_dependencies.dart';
import 'package:bolman_mobile/features/booking/presentation/passengers_screen.dart';
import 'package:bolman_mobile/features/booking/presentation/payment_screen.dart';
import 'package:bolman_mobile/features/booking/presentation/seats_screen.dart';
import 'package:bolman_mobile/features/search/presentation/home_screen.dart';
import 'package:bolman_mobile/features/search/presentation/trip_details_screen.dart';
import 'package:bolman_mobile/features/tickets/presentation/ticket_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Looping animations never settle, so advance time in fixed steps instead.
Future<void> advance(WidgetTester tester, [int steps = 12]) async {
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Waits for [finder] to match, then lets the transition finish. A fixed delay
/// is enough on the test host and too short on a slow device.
Future<void> waitFor(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 200 && finder.evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(finder, findsWidgets);
  await advance(tester, 8);
}

/// Logs in, opens a trip, chooses seat 10, pays and checks the ticket.
///
/// Runs on the test host and, through integration_test, on a real device.
Future<void> bookSeatTen(WidgetTester tester, AppDependencies deps) async {
  await waitFor(tester, find.byKey(const Key('demo-login-passenger')));
  await tester.ensureVisible(find.byKey(const Key('demo-login-passenger')));
  await tester.tap(find.byKey(const Key('demo-login-passenger')));
  await waitFor(tester, find.byType(HomeScreen));

  final trip = (await tester.runAsync(deps.trips.upcoming))!.firstWhere((t) => t.id == 'trip-1-0');
  unawaited(GoRouter.of(tester.element(find.byType(HomeScreen))).push('/trip', extra: trip));
  final book = find.descendant(of: find.byType(TripDetailsScreen), matching: find.byType(FilledButton));
  await waitFor(tester, book);
  await tester.tap(book.last);

  final seat = find.descendant(of: find.byType(SeatsScreen), matching: find.text('10'));
  await waitFor(tester, seat);
  await tester.tap(seat.first);
  await advance(tester, 3);
  await tester.tap(find.descendant(of: find.byType(SeatsScreen), matching: find.byType(FilledButton)));

  final fields = find.descendant(of: find.byType(PassengersScreen), matching: find.byType(TextFormField));
  await waitFor(tester, fields);
  await tester.enterText(fields.at(0), 'Sami Test');
  await tester.enterText(fields.at(2), '12345678901');
  await tester.tap(find.descendant(of: find.byType(PassengersScreen), matching: find.byType(FilledButton)));

  final pay = find.descendant(of: find.byType(PaymentScreen), matching: find.byType(FilledButton));
  await waitFor(tester, pay);
  await tester.ensureVisible(pay);
  await tester.tap(pay);

  await waitFor(tester, find.byType(QrImageView));
  expect(find.byType(TicketScreen), findsOneWidget);
  expect(find.byType(QrImageView), findsOneWidget);
}
