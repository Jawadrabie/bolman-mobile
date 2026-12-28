import 'package:bolman_mobile/app/i18n/l10n.dart';
import 'package:bolman_mobile/features/booking/domain/seat_status.dart';
import 'package:bolman_mobile/features/booking/presentation/widgets/seat_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final seats = [
    for (var n = 1; n <= 8; n++)
      SeatStatus(
        id: '$n',
        number: n,
        column: 'ABCD'[(n - 1) % 4],
        status: switch (n) { 1 => 'reserved', 2 => 'locked', _ => 'available' },
      ),
  ];

  Future<List<int>> show(WidgetTester tester, String locale, {double textScale = 1}) async {
    tester.view
      ..physicalSize = const Size(360, 720)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final tapped = <int>[];
    await tester.pumpWidget(MaterialApp(
      locale: Locale(locale),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [L10n.delegate, ...GlobalMaterialLocalizations.delegates],
      home: MediaQuery.withClampedTextScaling(
        minScaleFactor: textScale,
        child: Scaffold(
            body: SeatGrid(seats: seats, selected: const {'5'}, onToggle: (s) => tapped.add(s.number))),
      ),
    ));
    await tester.pumpAndSettle();
    return tapped;
  }

  testWidgets('a screen reader hears the number and state of each seat', (tester) async {
    final semantics = tester.ensureSemantics();
    await show(tester, 'en');
    expect(find.bySemanticsLabel('Seat 1, Reserved'), findsOneWidget);
    expect(find.bySemanticsLabel('Seat 3, Available'), findsOneWidget);
    expect(find.bySemanticsLabel('Seat 5, Selected'), findsOneWidget);
    await show(tester, 'ar');
    expect(find.bySemanticsLabel('المقعد 3، متاح'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('only free seats can be tapped', (tester) async {
    final tapped = await show(tester, 'en');
    for (final n in ['1', '2', '3']) {
      await tester.tap(find.text(n));
    }
    expect(tapped, [3]);
  });

  testWidgets('seats are large enough to tap and fit at 1.5 text scale', (tester) async {
    final semantics = tester.ensureSemantics();
    await show(tester, 'ar', textScale: 1.5);
    expect(tester.takeException(), isNull);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantics.dispose();
  });
}
