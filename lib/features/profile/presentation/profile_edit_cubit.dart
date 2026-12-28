import 'dart:async';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';

import '../../../core/app_failure.dart';
import '../../../core/safe_cubit.dart';
import '../../auth/domain/auth_repository.dart';
import '../../auth/presentation/auth_cubit.dart';

/// Own loading/error state so saving a profile never triggers the auth redirect.
class ProfileEditState extends Equatable {
  final bool saving;
  final bool uploadingAvatar;
  final AppFailure? error;
  final String? savedMessageKey;

  const ProfileEditState(
      {this.saving = false, this.uploadingAvatar = false, this.error, this.savedMessageKey});

  bool get busy => saving || uploadingAvatar;

  @override
  List<Object?> get props => [saving, uploadingAvatar, error, savedMessageKey];
}

class ProfileEditCubit extends SafeCubit<ProfileEditState> {
  final AuthRepository r;
  final AuthCubit auth;

  ProfileEditCubit(this.r, this.auth) : super(const ProfileEditState());

  Future<bool> save({required String fullName, String? phone}) async {
    if (state.busy) return false;
    safeEmit(const ProfileEditState(saving: true));
    try {
      auth.applyProfile(await r.updateProfile(fullName: fullName, phone: phone));
      safeEmit(const ProfileEditState(savedMessageKey: 'profile.saved'));
      return true;
    } catch (e) {
      safeEmit(ProfileEditState(error: AppFailure.from(e)));
      return false;
    }
  }

  Future<bool> uploadAvatar({required Uint8List bytes, required String fileExtension}) async {
    if (state.busy) return false;
    safeEmit(const ProfileEditState(uploadingAvatar: true));
    try {
      auth.applyProfile(await r.uploadAvatar(bytes: bytes, fileExtension: fileExtension));
      safeEmit(const ProfileEditState(savedMessageKey: 'profile.avatarUpdated'));
      return true;
    } catch (e) {
      safeEmit(ProfileEditState(error: AppFailure.from(e)));
      return false;
    }
  }

  Future<bool> removeAvatar() async {
    if (state.busy) return false;
    safeEmit(const ProfileEditState(uploadingAvatar: true));
    try {
      auth.applyProfile(await r.removeAvatar());
      safeEmit(const ProfileEditState(savedMessageKey: 'profile.avatarRemoved'));
      return true;
    } catch (e) {
      safeEmit(ProfileEditState(error: AppFailure.from(e)));
      return false;
    }
  }

  void clearFlash() => safeEmit(const ProfileEditState());
}
