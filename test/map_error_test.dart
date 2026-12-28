import 'package:bolman_mobile/app/i18n/l10n.dart';
import 'package:bolman_mobile/core/config.dart';
import 'package:bolman_mobile/features/shared/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // The texts on the left are what the Postgres functions and Dart really raise.
  const cases = {
    'Exception: Insufficient wallet balance': 'errors.insufficientBalance',
    'Exception: Valid seat locks are required for all selected seats': 'errors.seatLockExpired',
    'Exception: Seat 7 is not available. Current status: locked': 'errors.seatUnavailable',
    'Exception: SocketException: Connection reset by peer': 'errors.network',
    'ClientException: Software caused connection abort': 'errors.network',
  };

  for (final locale in ['ar', 'en']) {
    testWidgets('server errors are translated ($locale)', (tester) async {
      late L10n l10n;
      await tester.pumpWidget(Localizations(
        locale: Locale(locale),
        delegates: const [L10n.delegate, DefaultWidgetsLocalizations.delegate],
        child: Builder(builder: (c) {
          l10n = L10n.of(c);
          return const SizedBox();
        }),
      ));
      await tester.pump();
      for (final c in cases.entries) {
        expect(mapError(friendlyError(_Raw(c.key)), l10n), l10n.t(c.value), reason: c.key);
      }
    });
  }
}

class _Raw implements Exception {
  const _Raw(this.text);
  final String text;
  @override
  String toString() => text;
}
