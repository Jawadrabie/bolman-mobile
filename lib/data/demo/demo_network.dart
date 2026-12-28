import 'package:flutter/foundation.dart';

enum DemoNetworkMode { normal, slow, offline }

/// Puts a simulated network in front of the in-memory backend.
class DemoNetwork {
  DemoNetwork({
    this.normalLatency = const Duration(milliseconds: 350),
    this.slowLatency = const Duration(seconds: 3),
  });

  final Duration normalLatency;
  final Duration slowLatency;
  final ValueNotifier<DemoNetworkMode> mode = ValueNotifier(DemoNetworkMode.normal);

  Future<T> run<T>(T Function() request) async {
    final current = mode.value;
    await Future<void>.delayed(current == DemoNetworkMode.slow ? slowLatency : normalLatency);
    if (current == DemoNetworkMode.offline) {
      throw Exception('SocketException: demo network is offline');
    }
    return request();
  }
}
