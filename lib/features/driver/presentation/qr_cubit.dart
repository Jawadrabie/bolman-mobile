import 'dart:async';

import '../../../core/app_failure.dart';
import '../../../core/safe_cubit.dart';
import '../../tickets/domain/ticket.dart';
import '../domain/driver_repository.dart';

class QrCubit extends SafeCubit<ScanResult?> {
  final DriverRepository r;
  QrCubit(this.r) : super(null);

  String? _lastToken;
  DateTime? _lastAt;
  bool _busy = false;

  void clear() => safeEmit(null);

  String _normalizeToken(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return trimmed;

    final uri = Uri.tryParse(trimmed);
    if (uri != null) {
      for (final key in ['token', 'qr', 'qr_token', 't']) {
        final value = uri.queryParameters[key]?.trim();
        if (value != null && value.isNotEmpty) return value;
      }
    }

    return trimmed.replaceAll(RegExp(r'\s+'), '');
  }

  Future<ScanResult?> scan(String t, {String? expectedTripId}) async {
    if (isClosed) return null;
    final token = _normalizeToken(t);
    if (token.isEmpty) return state;

    final now = DateTime.now();
    if (_busy) return state;
    if (_lastToken == token && _lastAt != null && now.difference(_lastAt!) < const Duration(seconds: 2)) {
      return state;
    }

    _busy = true;
    _lastToken = token;
    _lastAt = now;
    try {
      final res = await r.scan(token, expectedTripId: expectedTripId);
      safeEmit(res);
      return res;
    } catch (e) {
      final err =
          ScanResult(scanResult: 'error', message: '', passengerCount: 0, failure: AppFailure.from(e));
      safeEmit(err);
      return err;
    } finally {
      _busy = false;
    }
  }
}
