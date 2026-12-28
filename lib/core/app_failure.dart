import 'package:flutter/foundation.dart';

/// Every way a request can fail that the user is told about.
///
/// The backend reports errors as text, so matching on text happens here once
/// and the rest of the app works with these values.
enum AppFailure {
  network('errors.network'),
  paymentUnconfirmed('errors.paymentUnconfirmed'),
  seatUnavailable('errors.seatUnavailable'),
  seatLockExpired('errors.seatLockExpired'),
  insufficientBalance('errors.insufficientBalance'),
  cutoffPassed('errors.cutoff'),
  unauthorised('errors.authRequired'),
  invalidCredentials('errors.invalidCredentials'),
  profileNotFound('errors.profileNotFound'),
  notActiveDriver('errors.notActiveDriver'),
  privilegeChangeBlocked('errors.privilegeChangeBlocked'),
  imageTooLarge('errors.avatarTooLarge'),
  phoneTaken('errors.phoneTaken'),
  resetCodeInvalid('errors.resetCodeInvalid'),
  samePassword('profile.errorSamePassword'),
  emailRateLimited('errors.emailRateLimited'),
  notInDemo('demo.unsupported'),
  unexpected('errors.unexpected');

  const AppFailure(this.messageKey);

  /// Translation key of the message shown to the user.
  final String messageKey;

  /// First match wins, so specific texts come before general ones.
  static const _patterns = {
    'profile_not_found': profileNotFound,
    'demo_unsupported': notInDemo,
    'valid seat locks are required': seatLockExpired,
    'insufficient_balance': insufficientBalance,
    'insufficient wallet balance': insufficientBalance,
    'authentication required': unauthorised,
    'jwt expired': unauthorised,
    'invalid login credentials': invalidCredentials,
    'role_change_not_allowed': privilegeChangeBlocked,
    'status_change_not_allowed': privilegeChangeBlocked,
    'payload too large': imageTooLarge,
    'exceeded the maximum allowed size': imageTooLarge,
    'users_phone_key': phoneTaken,
    'invalid_reset_code': resetCodeInvalid,
    'token has expired or is invalid': resetCodeInvalid,
    'otp_expired': resetCodeInvalid,
    'invalid or has expired': resetCodeInvalid,
    'new password should be different': samePassword,
    'for security purposes': emailRateLimited,
    'over_email_send_rate_limit': emailRateLimited,
    'not an active driver': notActiveDriver,
    'not available': seatUnavailable,
    'cutoff': cutoffPassed,
    'one hour': cutoffPassed,
    'socketexception': network,
    'failed host lookup': network,
    'clientexception': network,
    'retryablefetch': network,
    'timeoutexception': network,
    'connection timed out': network,
    'connection refused': network,
    'connection error': network,
  };

  static AppFailure from(Object error) {
    if (error is AppFailure) return error;
    final text = error.toString().toLowerCase();
    for (final p in _patterns.entries) {
      if (text.contains(p.key)) return p.value;
    }
    debugPrint('Unmapped error: $error');
    return unexpected;
  }
}
