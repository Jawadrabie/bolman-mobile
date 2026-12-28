import 'dart:typed_data';

import 'profile.dart';

/// Contracts between the cubits and whatever serves the data.
///
/// `Supabase*Repository` talks to the real backend and `Demo*Repository` runs in
/// memory. The choice is made once, in `lib/app/di/app_dependencies.dart`.
abstract interface class AuthRepository {
  /// Returns the signed-in profile, or null when there is no usable session.
  Future<Profile?> restoreSession();

  /// Fires when the session is over, whether by logout or by the server.
  Stream<void> get sessionEnded;
  Future<void> login(String email, String password);
  Future<void> registerPassenger({
    required String fullName,
    required String phone,
    required String email,
    required String password,
  });
  Future<void> reset(String email);
  Future<void> logout();
  Future<Profile?> profile();
  Future<Profile> updateProfile({required String fullName, String? phone});
  Future<Profile> uploadAvatar({required Uint8List bytes, required String fileExtension});
  Future<Profile> removeAvatar();
  Future<void> changePassword({required String currentPassword, required String newPassword});
  Future<void> sendPasswordResetCode(String email);
  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  });
}
