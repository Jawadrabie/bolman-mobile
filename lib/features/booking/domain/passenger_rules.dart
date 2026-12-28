/// Passenger form rules. Each returns the translation key of the problem, or
/// null when the value is fine.
abstract final class PassengerRules {
  static const phoneLength = 10;
  static const nationalIdLength = 11;

  static String? name(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'passengerForm.nameRequired';
    if (v.length < 3) return 'passengerForm.nameTooShort';
    if (!RegExp(r'^[\u0600-\u06FFa-zA-Z\s]+$').hasMatch(v)) return 'passengerForm.nameLettersOnly';
    return null;
  }

  /// Optional, but a number that is given must be a Syrian mobile number.
  static String? phone(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty || RegExp(r'^09\d{8}$').hasMatch(v)) return null;
    return 'passengerForm.phoneInvalid';
  }

  static String? nationalId(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'passengerForm.nationalIdRequired';
    if (!RegExp(r'^\d{11}$').hasMatch(v)) return 'passengerForm.nationalIdInvalid';
    return null;
  }
}
