import 'dart:async';

import 'package:equatable/equatable.dart';

import '../../../core/app_failure.dart';
import '../../../core/safe_cubit.dart';
import '../../auth/domain/auth_repository.dart';

class ChangePasswordState extends Equatable {
  final bool loading;
  final bool done;
  final AppFailure? error;

  const ChangePasswordState({this.loading = false, this.done = false, this.error});

  @override
  List<Object?> get props => [loading, done, error];
}

class ChangePasswordCubit extends SafeCubit<ChangePasswordState> {
  final AuthRepository r;

  ChangePasswordCubit(this.r) : super(const ChangePasswordState());

  Future<bool> submit({required String currentPassword, required String newPassword}) async {
    if (state.loading) return false;
    safeEmit(const ChangePasswordState(loading: true));
    try {
      await r.changePassword(currentPassword: currentPassword, newPassword: newPassword);
      safeEmit(const ChangePasswordState(done: true));
      return true;
    } catch (e) {
      safeEmit(ChangePasswordState(error: AppFailure.from(e)));
      return false;
    }
  }
}
