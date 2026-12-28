import 'package:flutter/material.dart' hide Badge;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/i18n/l10n.dart';
import '../../../app/theme.dart';
import '../../../shared/bottom_action_bar.dart';
import '../../../shared/cards.dart';
import '../../../shared/formatters.dart';
import '../../../shared/widgets.dart';
import '../../search/domain/trip.dart';
import '../domain/booking.dart';
import '../domain/booking_repository.dart';
import 'seat_cubit.dart';
import 'widgets/passenger_form.dart';
import 'widgets/seat_grid.dart';
import 'widgets/seat_legend.dart';

/// Changes seats, passengers or ticket type. The number of seats stays the same.
class ModifyBookingScreen extends StatefulWidget {
  final BookingDetails booking;
  const ModifyBookingScreen({super.key, required this.booking});

  @override
  State<ModifyBookingScreen> createState() => _ModifyBookingScreenState();
}

class _ModifyBookingScreenState extends State<ModifyBookingScreen> {
  final _formKey = GlobalKey<FormState>();
  late final BookingDetails _booking = widget.booking;
  late final String _from = _booking.fromStopId ?? _booking.trip?.fromStopId ?? '';
  late final String _to = _booking.toStopId ?? _booking.trip?.toStopId ?? '';
  late final List<PassengerFields> _passengers = [for (final p in _booking.passengers) PassengerFields(p)];
  late String _mode = _booking.ticketMode.isEmpty ? 'group' : _booking.ticketMode;
  bool _submitting = false;

  @override
  void dispose() {
    for (final p in _passengers) {
      p.dispose();
    }
    super.dispose();
  }

  Future<void> _submit(SeatState seats) async {
    if (_submitting) return;
    if (!_formKey.currentState!.validate()) {
      showAppSnack(context, context.tr('passengerForm.fixErrors'), type: AppSnackType.error);
      return;
    }
    if (seats.selected.length != _passengers.length) {
      showAppSnack(
        context,
        context.tr('booking.sameSeatCount', {'count': '${_passengers.length}'}),
        type: AppSnackType.error,
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      await context.read<BookingRepository>().modify(
            bookingId: _booking.id,
            from: _from,
            to: _to,
            seatIds: seats.selected.toList(),
            passengers: [for (final p in _passengers) p.toDraft()],
            ticketMode: _mode,
          );
      if (!mounted) return;
      showAppSnack(context, context.tr('booking.modifySuccess'), type: AppSnackType.success);
      context.pop(true);
    } catch (e) {
      if (mounted) showAppSnack(context, mapError(e, context.l10n), type: AppSnackType.error);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final trip = _booking.trip;
    final appBar = AppBar(title: Text(context.tr('booking.modifyTitle')), leading: const BackButton());
    if (trip == null || _from.isEmpty || _to.isEmpty) {
      return Scaffold(appBar: appBar, body: Center(child: Text(context.tr('passenger.segmentUnknown'))));
    }
    return BlocProvider(
      create: (c) => SeatCubit(c.read())
        ..load(trip.id, _from, _to, currentSeatIds: [for (final s in _booking.seats) s.busSeatId]),
      child: BlocBuilder<SeatCubit, SeatState>(
        builder: (context, seats) => Scaffold(
          appBar: appBar,
          body: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            // Not a lazy list: every passenger field must exist to be validated.
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _TripSummaryCard(trip: trip),
                  TicketModeSelector(mode: _mode, onChanged: (m) => setState(() => _mode = m)),
                  for (final (i, p) in _passengers.indexed) PassengerFormCard(number: i + 1, fields: p),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.tr('passenger.selectSeats'),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      Badge(
                        text: context
                            .tr('passenger.seatSelectionSummary', {'count': '${seats.selected.length}'}),
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                  if (seats.error != null) Text(mapError(seats.error!, context.l10n)),
                  SeatGrid(
                    seats: seats.seats,
                    selected: seats.selected,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    onToggle: (seat) {
                      HapticFeedback.selectionClick();
                      context.read<SeatCubit>().toggle(seat, max: _passengers.length);
                    },
                  ),
                  const SeatLegend(),
                ],
              ),
            ),
          ),
          bottomNavigationBar: BottomActionBar(
            child: FilledButton(
              onPressed: _submitting ? null : () => _submit(seats),
              child: _submitting
                  ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                  : Text(context.tr('booking.confirmModify')),
            ),
          ),
        ),
      ),
    );
  }
}

class _TripSummaryCard extends StatelessWidget {
  const _TripSummaryCard({required this.trip});
  final Trip trip;

  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr('booking.modifyHint'),
              style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.primary),
            ),
            const Divider(height: 24),
            Text(trip.companyName, style: const TextStyle(fontWeight: FontWeight.w700)),
            Text('${trip.originName} ${context.tr('common.routeArrow')} ${trip.destinationName}'),
          ],
        ),
      );
}
