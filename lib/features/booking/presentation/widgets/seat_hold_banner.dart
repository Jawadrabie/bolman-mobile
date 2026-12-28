import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../app/i18n/l10n.dart';

/// Counts down the seat hold and reports when it has run out.
///
/// The remaining time comes from the clock on every tick, not from counting
/// ticks, so it is right again as soon as the app returns from the background.
class SeatHoldBanner extends StatefulWidget {
  const SeatHoldBanner({super.key, required this.until, required this.builder, this.now = DateTime.now});

  final DateTime until;
  final DateTime Function() now;

  /// Builds the page below the banner; `expired` turns true when time is up.
  final Widget Function(BuildContext context, bool expired) builder;

  @override
  State<SeatHoldBanner> createState() => _SeatHoldBannerState();
}

class _SeatHoldBannerState extends State<SeatHoldBanner> {
  late final Timer _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));

  @override
  void initState() {
    super.initState();
    _timer;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.until.difference(widget.now());
    final expired = left <= Duration.zero;
    final colors = Theme.of(context).colorScheme;
    final seconds = expired ? 0 : left.inSeconds;
    final time = '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
    return Column(
      children: [
        Material(
          color: expired ? colors.errorContainer : colors.secondaryContainer,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            child: Row(
              children: [
                Icon(expired ? Icons.timer_off_outlined : Icons.timer_outlined, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    expired
                        ? context.tr('errors.seatLockExpired')
                        : context.tr('passenger.seatsHeldFor', {'time': time}),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(child: widget.builder(context, expired)),
      ],
    );
  }
}
