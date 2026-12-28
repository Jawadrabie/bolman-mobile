import 'dart:async';

import 'package:equatable/equatable.dart';

import '../../../core/app_failure.dart';
import '../../../core/local_user_data.dart';
import '../../../core/push_service.dart';
import '../../../core/safe_cubit.dart';
import '../domain/auth_repository.dart';
import '../domain/profile.dart';

class AuthState extends Equatable {
  final bool loading;
  final Profile? profile;
  final AppFailure? error;
  const AuthState({this.loading = false, this.profile, this.error});
  bool get authed => profile != null;
  bool get isDriver => profile?.isDriver ?? false;
  bool get isPassenger => profile?.isPassenger ?? false;
  @override
  List<Object?> get props => [loading, profile, error];
}

class AuthCubit extends SafeCubit<AuthState> {
  final AuthRepository r;
  final PushService push;
  final List<LocalUserData> localData;
  late final StreamSubscription<void> _sessionEnded;

  AuthCubit(this.r, this.push, {this.localData = const []}) : super(const AuthState(loading: true)) {
    _sessionEnded = r.sessionEnded.listen((_) => _onSessionEnded());
  }

  /// The server ended the session (expired or revoked). Logging out here emits
  /// the same event, but by then the profile is already gone.
  Future<void> _onSessionEnded() async {
    if (!state.authed) return;
    safeEmit(const AuthState(error: AppFailure.unauthorised));
    await _clearLocalData();
  }

  Future<void> _clearLocalData() => Future.wait([for (final d in localData) d.clear()]);

  @override
  Future<void> close() async {
    await _sessionEnded.cancel();
    return super.close();
  }

  Future<void> bootstrap() async {
    try {
      final profile = await r.restoreSession();
      safeEmit(AuthState(loading: false, profile: profile));
      if (profile != null) unawaited(push.registerForCurrentUser());
    } on TimeoutException {
      safeEmit(const AuthState(loading: false, error: AppFailure.network));
    } catch (e) {
      safeEmit(AuthState(loading: false, error: AppFailure.from(e)));
    }
  }

  /// Clears stale bootstrap errors after hot restart / config fix.
  Future<void> refreshSession() async {
    safeEmit(const AuthState(loading: true, error: null));
    await bootstrap();
  }

  Future<void> login(String email, String password) async {
    safeEmit(const AuthState(loading: true, error: null));
    try {
      await r.login(email, password);
      final profile = await r.profile();
      if (profile == null) {
        await r.logout();
        assert(() {
          // ignore: avoid_print
          print('Bolman auth: signed in but public.users row missing for ${email.trim()}');
          return true;
        }());
        safeEmit(const AuthState(error: AppFailure.profileNotFound));
        return;
      }
      safeEmit(AuthState(profile: profile));
      unawaited(push.registerForCurrentUser());
    } catch (x) {
      assert(() {
        // ignore: avoid_print
        print('Bolman auth login error: $x');
        return true;
      }());
      safeEmit(AuthState(error: AppFailure.from(x)));
    }
  }

  Future<void> register(String n, String ph, String e, String p) async {
    safeEmit(const AuthState(loading: true, error: null));
    try {
      await r.registerPassenger(fullName: n, phone: ph, email: e, password: p);
      final profile = await r.profile();
      if (profile == null) {
        safeEmit(const AuthState(error: AppFailure.profileNotFound));
        return;
      }
      safeEmit(AuthState(profile: profile));
      unawaited(push.registerForCurrentUser());
    } catch (x) {
      safeEmit(AuthState(error: AppFailure.from(x)));
    }
  }

  Future<void> reset(String e) => r.reset(e);

  /// Publishes a profile edited elsewhere (edit-profile / avatar screens).
  ///
  /// Never touches [AuthState.loading]: the router redirects to /splash while
  /// auth is loading, so a profile save must not go through this cubit's flag.
  void applyProfile(Profile profile) => safeEmit(AuthState(profile: profile));

  Future<void> logout() async {
    // First, so the session-ended event finds nobody signed in.
    safeEmit(const AuthState());
    await _clearLocalData();
    await r.logout();
  }
}
