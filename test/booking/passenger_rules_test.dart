import 'package:bolman_mobile/features/booking/domain/booking_rules.dart';
import 'package:bolman_mobile/features/booking/domain/passenger_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('names are Arabic or Latin letters', () {
    expect(PassengerRules.name('سامر الأحمد'), isNull);
    expect(PassengerRules.name('Sami'), isNull);
    expect(PassengerRules.name('  '), 'passengerForm.nameRequired');
    expect(PassengerRules.name('سا'), 'passengerForm.nameTooShort');
    expect(PassengerRules.name('Sami1'), 'passengerForm.nameLettersOnly');
  });

  test('phone is optional but must be a Syrian mobile number', () {
    expect(PassengerRules.phone(''), isNull);
    expect(PassengerRules.phone('0912345678'), isNull);
    for (final bad in ['0812345678', '091234567', '09123456789']) {
      expect(PassengerRules.phone(bad), 'passengerForm.phoneInvalid', reason: bad);
    }
  });

  test('national ID has exactly 11 digits', () {
    expect(PassengerRules.nationalId('12345678901'), isNull);
    expect(PassengerRules.nationalId(null), 'passengerForm.nationalIdRequired');
    expect(PassengerRules.nationalId('1234567890'), 'passengerForm.nationalIdInvalid');
  });

  test('changes are allowed up to exactly one hour before departure', () {
    final departure = DateTime(2026, 1, 1, 12);
    expect(BookingRules.canStillChange(departure: departure, now: DateTime(2026, 1, 1, 11)), isTrue);
    expect(BookingRules.canStillChange(departure: departure, now: DateTime(2026, 1, 1, 11, 0, 1)), isFalse);
  });
}
