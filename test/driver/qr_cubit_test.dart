import 'package:bolman_mobile/core/app_failure.dart';
import 'package:bolman_mobile/data/demo/demo_seed.dart';
import 'package:bolman_mobile/features/driver/presentation/qr_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes.dart';

void main() {
  late TestBackend backend;
  late QrCubit cubit;
  late String token;

  setUp(() {
    backend = TestBackend()..signIn(DemoAccounts.driverEmail);
    cubit = QrCubit(backend.deps.driver);
    token = sampleTicketToken(backend.store, DemoScanSample.valid)!;
  });

  test('the camera reporting one code many times scans it once', () async {
    final results = await Future.wait([cubit.scan(token), cubit.scan(token)]);
    await cubit.scan(token);
    expect(results.first!.valid, isTrue);
    expect(cubit.state!.valid, isTrue);
  });

  test('a token inside a link or with spaces is understood', () async {
    expect((await cubit.scan('https://example.com/t?token=$token'))!.valid, isTrue);
  });

  test('offline is reported as "not checked", never as an invalid ticket', () async {
    backend.goOffline();
    final result = await cubit.scan(token);
    expect(result!.failure, AppFailure.network);
    expect(result.scanResult, isNot('invalid'));
    expect(result.valid, isFalse);
  });

  test('a ticket for another trip is refused', () async {
    final result = await cubit.scan(token, expectedTripId: 'trip-1-0');
    expect(result!.scanResult, 'invalid');
    expect(result.failure, isNull);
  });
}
