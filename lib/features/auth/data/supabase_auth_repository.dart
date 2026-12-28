import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/app_failure.dart';

import '../../../core/config.dart';
import '../domain/auth_repository.dart';
import '../domain/profile.dart';

class SupabaseAuthRepository implements AuthRepository {
  @override
  Stream<void> get sessionEnded =>
      sb.auth.onAuthStateChange.where((s) => s.event == AuthChangeEvent.signedOut);

  @override
  Future<Profile?> restoreSession() async {
    try {
      await _refreshExpiringSession();
      if (sb.auth.currentUser == null) return null;
      return await _profileOrLastKnown();
    } on AuthException catch (e) {
      if (!_isStaleRefreshToken(e)) rethrow;
      await logout();
      return null;
    }
  }

  static const _lastProfileKey = 'last_profile';

  /// Without a connection, a passenger who is signed in still gets to the
  /// tickets saved on the phone instead of being sent to the login screen.
  Future<Profile?> _profileOrLastKnown() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      return await profile().timeout(const Duration(seconds: 6));
    } catch (e) {
      final saved = prefs.getString(_lastProfileKey);
      if (saved == null || AppFailure.from(e) != AppFailure.network) rethrow;
      final last = Profile.fromMap(jsonDecode(saved) as Map<String, dynamic>);
      if (last.id != sb.auth.currentUser?.id) rethrow;
      return last;
    }
  }

  Future<void> _refreshExpiringSession() async {
    final session = sb.auth.currentSession;
    if (session == null) return;
    final expiresAt = session.expiresAt;
    if (expiresAt != null) {
      final expiry = DateTime.fromMillisecondsSinceEpoch(expiresAt * 1000);
      if (expiry.isAfter(DateTime.now().add(const Duration(minutes: 2)))) return;
    }
    try {
      await sb.auth.refreshSession().timeout(const Duration(seconds: 5));
    } on TimeoutException {
      // Keep the cached session; the profile fetch will surface real auth errors.
    } on AuthException catch (e) {
      if (_isStaleRefreshToken(e)) await logout();
    } catch (e) {
      // Offline is no reason to throw the session away.
      if (AppFailure.from(e) != AppFailure.network) await logout();
    }
  }

  bool _isStaleRefreshToken(AuthException e) =>
      e.code == 'refresh_token_not_found' || e.message.contains('Refresh Token');

  @override
  Future<void> login(String email, String password) =>
      sb.auth.signInWithPassword(email: email.trim(), password: password);

  @override
  Future<void> registerPassenger({
    required String fullName,
    required String phone,
    required String email,
    required String password,
  }) =>
      sb.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'full_name': fullName.trim(), 'phone': phone.trim(), 'role': 'passenger'},
      );

  @override
  Future<void> reset(String email) => sb.auth.resetPasswordForEmail(email.trim());
  @override
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_lastProfileKey);
    await sb.auth.signOut();
  }

  static const _profileColumns = 'id,full_name,email,phone,role,status,avatar_url';

  @override
  Future<Profile?> profile() async {
    final u = sb.auth.currentUser;
    if (u == null) return null;
    final d = await sb.from('users').select(_profileColumns).eq('id', u.id).maybeSingle();
    if (d == null) return null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastProfileKey, jsonEncode(d));
    return Profile.fromMap(d);
  }

  // ---------------------------------------------------------------------------
  // Profile editing
  // ---------------------------------------------------------------------------

  /// Updates the editable columns only. Email stays owned by Supabase Auth, and
  /// role/status are rejected by the prevent_self_privilege_change trigger.
  @override
  Future<Profile> updateProfile({required String fullName, String? phone}) async {
    final u = sb.auth.currentUser;
    if (u == null) throw Exception('Authentication required');
    final trimmedPhone = phone?.trim();
    final d = await sb
        .from('users')
        .update({
          'full_name': fullName.trim(),
          'phone': trimmedPhone == null || trimmedPhone.isEmpty ? null : trimmedPhone,
        })
        .eq('id', u.id)
        .select(_profileColumns)
        .single();
    return Profile.fromMap(Map<String, dynamic>.from(d));
  }

  /// Uploads [bytes] to `avatars/<uid>/<timestamp>.<ext>` and stores the public
  /// URL on the user row. A fresh filename per upload avoids stale CDN caching.
  @override
  Future<Profile> uploadAvatar({required Uint8List bytes, required String fileExtension}) async {
    final u = sb.auth.currentUser;
    if (u == null) throw Exception('Authentication required');

    final ext = _normalizeImageExtension(fileExtension);
    final path = '${u.id}/${DateTime.now().millisecondsSinceEpoch}.$ext';
    final storage = sb.storage.from(_avatarBucket);

    await storage.uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(contentType: _contentTypeFor(ext), upsert: true),
    );

    final publicUrl = storage.getPublicUrl(path);
    final d = await sb
        .from('users')
        .update({'avatar_url': publicUrl})
        .eq('id', u.id)
        .select(_profileColumns)
        .single();

    // Awaited on purpose: a detached prune from an earlier upload would still be
    // holding the previous `keep` value and would delete this new file.
    await _pruneOldAvatars(u.id, keep: path);

    return Profile.fromMap(Map<String, dynamic>.from(d));
  }

  @override
  Future<Profile> removeAvatar() async {
    final u = sb.auth.currentUser;
    if (u == null) throw Exception('Authentication required');
    final d =
        await sb.from('users').update({'avatar_url': null}).eq('id', u.id).select(_profileColumns).single();
    await _pruneOldAvatars(u.id);
    return Profile.fromMap(Map<String, dynamic>.from(d));
  }

  static const _avatarBucket = 'avatars';

  Future<void> _pruneOldAvatars(String userId, {String? keep}) async {
    try {
      final storage = sb.storage.from(_avatarBucket);
      final files = await storage.list(path: userId);
      final stale = files.map((f) => '$userId/${f.name}').where((p) => p != keep).toList();
      if (stale.isNotEmpty) await storage.remove(stale);
    } catch (_) {
      // Cleanup is not worth failing the save over.
    }
  }

  String _normalizeImageExtension(String raw) {
    final ext = raw.replaceAll('.', '').trim().toLowerCase();
    return const {'jpg', 'jpeg', 'png', 'webp'}.contains(ext) ? ext : 'jpg';
  }

  String _contentTypeFor(String ext) => switch (ext) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => 'image/jpeg',
      };

  // ---------------------------------------------------------------------------
  // Password
  // ---------------------------------------------------------------------------

  /// Re-checks the current password before changing it — `updateUser` alone
  /// would let anyone holding an unlocked phone set a new password.
  @override
  Future<void> changePassword({required String currentPassword, required String newPassword}) async {
    final email = sb.auth.currentUser?.email;
    if (email == null) throw Exception('Authentication required');
    await sb.auth.signInWithPassword(email: email, password: currentPassword);
    await sb.auth.updateUser(UserAttributes(password: newPassword));
  }

  /// Sends the recovery email (6-digit code and/or link, per the Supabase template).
  @override
  Future<void> sendPasswordResetCode(String email) => sb.auth.resetPasswordForEmail(email.trim());

  /// Verifies a recovery code and sets [newPassword].
  ///
  /// Accepts either the numeric `{{ .Token }}` from the email, or — so the flow
  /// works even with Supabase's default link-only template — the pasted reset
  /// link / raw token hash.
  @override
  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    final input = code.trim();
    // Digits only, spaces/dashes tolerated because the email renders the code
    // letter-spaced. Supabase OTP length is configurable (6-10), so don't
    // hard-code 6.
    final compact = input.replaceAll(RegExp(r'[\s\-‐-―]'), '');

    if (RegExp(r'^\d{6,10}$').hasMatch(compact)) {
      await sb.auth.verifyOTP(type: OtpType.recovery, email: email.trim(), token: compact);
    } else {
      final hash = _extractTokenHash(input);
      if (hash == null) throw Exception('INVALID_RESET_CODE');
      await sb.auth.verifyOTP(type: OtpType.recovery, tokenHash: hash);
    }

    // verifyOTP already persisted a real session to secure storage. If setting
    // the password now fails, that session must go: otherwise the next launch
    // signs the user in with the OLD password still in force.
    try {
      await sb.auth.updateUser(UserAttributes(password: newPassword));
    } catch (_) {
      await sb.auth.signOut();
      rethrow;
    }
  }

  /// Pulls the recovery token out of a pasted Supabase verify link.
  String? _extractTokenHash(String input) {
    final uri = Uri.tryParse(input);
    if (uri != null && uri.hasScheme) {
      for (final key in ['token', 'token_hash', 'confirmation_token']) {
        final v = uri.queryParameters[key]?.trim();
        if (v != null && v.isNotEmpty) return v;
      }
      final fragment = uri.fragment.trim();
      if (fragment.isNotEmpty) {
        final parsed = Uri.splitQueryString(fragment);
        for (final key in ['token', 'token_hash']) {
          final v = parsed[key]?.trim();
          if (v != null && v.isNotEmpty) return v;
        }
      }
      return null;
    }
    // A bare token hash pasted on its own.
    return RegExp(r'^[A-Za-z0-9_-]{16,}$').hasMatch(input) ? input : null;
  }
}
