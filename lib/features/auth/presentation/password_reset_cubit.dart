import 'dart:async';

import 'package:equatable/equatable.dart';

import '../../../core/app_failure.dart';
import '../../../core/safe_cubit.dart';
import '../domain/auth_repository.dart';

enum ResetStep { requestCode, enterCode, done }

class PasswordResetState extends Equatable {
  final ResetStep step;
  final bool loading;
  final String? email;
  final AppFailure? error;

  const PasswordResetState({this.step = ResetStep.requestCode, this.loading = false, this.email, this.error});

  PasswordResetState copyWith({ResetStep? step, bool? loading, String? email, AppFailure? error}) =>
      PasswordResetState(
        step: step ?? this.step,
        loading: loading ?? this.loading,
        email: email ?? this.email,
        error: error,
      );

  @override
  List<Object?> get props => [step, loading, email, error];
}

/// Email → recovery code → new password. Kept out of [AuthCubit] because
/// `verifyOTP` opens a real session and the router must not react mid-flow.
class PasswordResetCubit extends SafeCubit<PasswordResetState> {
  final AuthRepository r;

  PasswordResetCubit(this.r) : super(const PasswordResetState());

  Future<bool> sendCode(String email) async {
    if (state.loading) return false;
    safeEmit(state.copyWith(loading: true, error: null));
    try {
      await r.sendPasswordResetCode(email);
      safeEmit(state.copyWith(loading: false, step: ResetStep.enterCode, email: email.trim()));
      return true;
    } catch (e) {
      safeEmit(state.copyWith(loading: false, error: AppFailure.from(e)));
      return false;
    }
  }

  Future<bool> resendCode() async {
    final email = state.email;
    if (email == null) return false;
    safeEmit(state.copyWith(loading: true, error: null));
    try {
      await r.sendPasswordResetCode(email);
      safeEmit(state.copyWith(loading: false));
      return true;
    } catch (e) {
      safeEmit(state.copyWith(loading: false, error: AppFailure.from(e)));
      return false;
    }
  }

  Future<bool> confirm({required String code, required String newPassword}) async {
    final email = state.email;
    if (email == null || state.loading) return false;
    safeEmit(state.copyWith(loading: true, error: null));
    try {
      await r.confirmPasswordReset(email: email, code: code, newPassword: newPassword);
      safeEmit(state.copyWith(loading: false, step: ResetStep.done));
      return true;
    } catch (e) {
      safeEmit(state.copyWith(loading: false, error: AppFailure.from(e)));
      return false;
    }
  }

  void backToEmail() => safeEmit(const PasswordResetState());
}
