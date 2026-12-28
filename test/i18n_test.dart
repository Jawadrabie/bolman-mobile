import 'package:bolman_mobile/app/i18n/locales/ar.dart' as ar;
import 'package:bolman_mobile/app/i18n/locales/en.dart' as en;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Arabic and English have the same keys', () {
    expect(ar.arMessages.keys.toSet().difference(en.enMessages.keys.toSet()), isEmpty);
    expect(en.enMessages.keys.toSet().difference(ar.arMessages.keys.toSet()), isEmpty);
  });
}
