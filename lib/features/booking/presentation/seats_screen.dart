import 'dart:async';

import 'package:flutter/material.dart' hide Badge;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/i18n/l10n.dart';
import '../../../app/theme.dart';
import '../../../shared/formatters.dart';
import '../../../shared/state_box.dart';
import '../../../shared/widgets.dart';
import '../../search/domain/trip.dart';
import '../../search/domain/trip_repository.dart';
import '../domain/booking_args.dart';
import 'seat_cubit.dart';
import 'widgets/booking_steps.dart';
import 'widgets/seat_grid.dart';
import 'widgets/seat_legend.dart';

class SeatsScreen extends StatefulWidget {
  final SeatsArgs args;
  const SeatsScreen({super.key, required this.args});

  @override
  State<SeatsScreen> createState() => _SeatsScreenState();
}

class _SeatsScreenState extends State<SeatsScreen> {
  Trip? _trip;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.args.trip.hasSegment) {
      _trip = widget.args.trip;
    } else {
      _resolve();
    }
  }

  Future<void> _resolve() async {
    final t = await context.read<TripRepository>().ensureSegment(widget.args.trip);
    if (!mounted) return;
    if (!t.hasSegment) {
      setState(() => _error = 'segment');
      return;
    }
    setState(() => _trip = t);
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(context.tr('passenger.selectSeats')),
          leading: const BackButton(),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  context.tr('passenger.segmentUnknown'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr('passenger.segmentUnknownHint'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: .6)),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => context.go('/home'),
                  child: Text(context.tr('passenger.backToSearch')),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final trip = _trip;
    if (trip == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final f = trip.fromStopId!;
    final t = trip.toStopId!;
    return BlocProvider(
      create: (c) => SeatCubit(c.read())..load(trip.id, f, t),
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.tr('passenger.selectSeats')),
          leading: const BackButton(),
        ),
        body: BlocConsumer<SeatCubit, SeatState>(
          listenWhen: (_, s) => s.lockFailure != null,
          listener: (c, s) => showAppSnack(c, mapError(s.lockFailure!, c.l10n), type: AppSnackType.error),
          builder: (c, s) => StateBox(
            loading: s.loading && s.seats.isEmpty,
            error: s.error != null ? mapError(s.error!, L10n.of(c)) : null,
            onRetry: () => c.read<SeatCubit>().load(trip.id, f, t),
            child: Column(
              children: [
                const BookingSteps(current: 0),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                          child: Text(c.tr('passenger.selectSeatsHint', {'count': '${s.selected.length}'}))),
                      if (s.selected.isNotEmpty)
                        Badge(
                          text: c.tr('passenger.seatSelectionSummary', {'count': '${s.selected.length}'}),
                          color: AppColors.primary,
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: SeatGrid(
                    seats: s.seats,
                    selected: s.selected,
                    onToggle: (seat) {
                      HapticFeedback.selectionClick();
                      c.read<SeatCubit>().toggle(seat);
                    },
                  ),
                ),
                const SeatLegend(),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (s.selected.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                          child: Text(
                            '${c.tr('passenger.pricePreview')}: ${formatMoney(s.selected.length * trip.finalPrice, c.l10n)}',
                            textAlign: TextAlign.center,
                            style: Theme.of(c).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                      FilledButton(
                        onPressed: s.selected.isEmpty || s.loading
                            ? null
                            : () async {
                                final ok = await c.read<SeatCubit>().lock(trip.id, f, t);
                                if (ok && c.mounted) {
                                  unawaited(c.push('/passengers',
                                      extra: PassArgs(trip, f, t, c.read<SeatCubit>().state.selectedSeats,
                                          c.read<SeatCubit>().state.heldUntil!)));
                                }
                              },
                        child: Text(c.tr('passenger.lockSeats')),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
