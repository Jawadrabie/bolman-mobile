import 'dart:typed_data';

import '../../features/auth/domain/auth_repository.dart';
import '../../features/auth/domain/profile.dart';
import 'demo_network.dart';
import 'demo_records.dart';
import 'demo_store.dart';

/// The recovery code demo mode accepts, since no email is sent.
const demoResetCode = '000000';

class DemoAuthRepository implements AuthRepository {
  DemoAuthRepository(this._store, this._network);
  final DemoStore _store;
  final DemoNetwork _network;

  @override
  Stream<void> get sessionEnded => const Stream.empty();

  @override
  Future<Profile?> restoreSession() => profile();

  @override
  Future<Profile?> profile() => _network.run(() {
        final p = _store.signedIn?.profile;
        return p?.copyWith(fullName: _store.text(p.fullName));
      });

  @override
  Future<void> login(String email, String password) => _network.run(() {
        final user = _store.users[email.trim().toLowerCase()];
        if (user == null || user.password != password) throw Exception('Invalid login credentials');
        _store.signedIn = user;
      });

  @override
  Future<void> registerPassenger({
    required String fullName,
    required String phone,
    required String email,
    required String password,
  }) =>
      _network.run(() {
        final key = email.trim().toLowerCase();
        if (_store.users.containsKey(key)) throw Exception('User already registered');
        _store.signedIn = _store.users[key] = DemoUser(
          profile: Profile(
            id: _store.newId(),
            fullName: fullName.trim(),
            role: 'passenger',
            status: 'active',
            email: key,
            phone: phone.trim(),
          ),
          password: password,
          walletId: _store.newId(),
        );
      });

  @override
  Future<void> logout() async => _store.signedIn = null;

  @override
  Future<Profile> updateProfile({required String fullName, String? phone}) => _network.run(() {
        final user = _store.requireUser();
        return user.profile = user.profile.copyWith(fullName: fullName.trim(), phone: phone?.trim());
      });

  @override
  Future<Profile> uploadAvatar({required Uint8List bytes, required String fileExtension}) =>
      _network.run(() => throw Exception('DEMO_UNSUPPORTED'));

  @override
  Future<Profile> removeAvatar() => _network.run(() {
        final user = _store.requireUser();
        return user.profile = user.profile.copyWith(clearAvatar: true);
      });

  @override
  Future<void> changePassword({required String currentPassword, required String newPassword}) =>
      _network.run(() {
        final user = _store.requireUser();
        if (user.password != currentPassword) throw Exception('Invalid login credentials');
        user.password = newPassword;
      });

  @override
  Future<void> reset(String email) => sendPasswordResetCode(email);

  @override
  Future<void> sendPasswordResetCode(String email) => _network.run(() {});

  @override
  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  }) =>
      _network.run(() {
        final user = _store.users[email.trim().toLowerCase()];
        if (user == null || code.trim() != demoResetCode) throw Exception('INVALID_RESET_CODE');
        user.password = newPassword;
      });
}
