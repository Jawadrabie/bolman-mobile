import 'dart:async';

import 'package:bolman_mobile/core/app_failure.dart';
import 'package:bolman_mobile/data/demo/demo_auth_repository.dart';
import 'package:bolman_mobile/data/demo/demo_seed.dart';
import 'package:bolman_mobile/features/auth/presentation/auth_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes.dart';

class _ExpiringAuth extends DemoAuthRepository {
  _ExpiringAuth(super.store, super.network);
  // Closed by addTearDown in setUp.
  // ignore: close_sinks
  final ended = StreamController<void>.broadcast();

  @override
  Stream<void> get sessionEnded => ended.stream;
}

void main() {
  late TestBackend backend;
  late _ExpiringAuth repository;
  late RecordingBoardingPass onPhone;
  late AuthCubit cubit;

  setUp(() async {
    backend = TestBackend();
    repository = _ExpiringAuth(backend.store, backend.network);
    onPhone = RecordingBoardingPass();
    addTearDown(repository.ended.close);
    cubit = AuthCubit(repository, backend.deps.push, localData: [onPhone]);
    await cubit.login(DemoAccounts.passengerEmail, DemoAccounts.password);
  });

  test('an expired session signs the user out and clears the phone', () async {
    expect(cubit.state.authed, isTrue);
    repository.ended.add(null);
    await pumpEventQueue();
    expect(cubit.state.authed, isFalse);
    expect(cubit.state.error, AppFailure.unauthorised);
    expect(onPhone.cleared, 1);
  });

  test('logout clears the phone once and shows no error', () async {
    await cubit.logout();
    repository.ended.add(null);
    await pumpEventQueue();
    expect(cubit.state.error, isNull);
    expect(onPhone.cleared, 1);
    expect(backend.store.signedIn, isNull);
  });
}
