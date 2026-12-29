import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/i18n/l10n.dart';
import '../../../shared/cards.dart';
import '../../../shared/formatters.dart';
import '../../../shared/offline_note.dart';
import '../../../shared/state_box.dart';
import '../../booking/domain/booking.dart';
import '../../booking/presentation/booking_details_cubit.dart';
import '../../booking/presentation/widgets/booking_steps.dart';
import '../domain/boarding_pass_service.dart';
import 'ticket_card.dart';

class TicketScreen extends StatelessWidget {
  final String bookingId;
  const TicketScreen({super.key, required this.bookingId});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (c) => BookingDetailsCubit(c.read(), c.read(), c.read())..load(bookingId),
        child: Scaffold(
          appBar: AppBar(
            leading: BackButton(onPressed: () => context.canPop() ? context.pop() : context.go('/home')),
            title: Text(context.tr('passenger.ticket')),
          ),
          body: BlocBuilder<BookingDetailsCubit, BookingDetailsState>(
            builder: (context, s) {
              final booking = s.details;
              return StateBox(
                loading: s.loading,
                error: s.error != null && booking == null ? mapError(s.error!, context.l10n) : null,
                onRetry: () => context.read<BookingDetailsCubit>().load(bookingId),
                empty: booking == null || booking.tickets.isEmpty,
                child: booking == null ? const SizedBox() : _Tickets(booking: booking, savedAt: s.savedAt),
              );
            },
          ),
        ),
      );
}

class _Tickets extends StatelessWidget {
  const _Tickets({required this.booking, required this.savedAt});
  final BookingDetails booking;
  final DateTime? savedAt;

  @override
  Widget build(BuildContext context) {
    final boardingPass = context.read<BoardingPassService>();
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const BookingSteps(current: 3),
        if (savedAt != null) OfflineNote(savedAt: savedAt!),
        AppCard(
          child: Text(
            '${context.tr('passenger.bookingId')}: ${booking.id.substring(0, 8)}\n'
            '${context.tr('passenger.seatsLabel')}: ${booking.seatNumbers.join(', ')}',
          ),
        ),
        if (boardingPass.isSupported) _BoardingPassButton(bookingId: booking.id),
        for (final t in booking.tickets) TicketCard(ticket: t, booking: booking),
      ],
    );
  }
}

/// Appears once the phone holds the tickets of this booking.
class _BoardingPassButton extends StatefulWidget {
  const _BoardingPassButton({required this.bookingId});
  final String bookingId;

  @override
  State<_BoardingPassButton> createState() => _BoardingPassButtonState();
}

class _BoardingPassButtonState extends State<_BoardingPassButton> {
  // Held for the life of the button: a new stream on each build would open the
  // native channel again every time.
  late final BoardingPassService _service = context.read();
  late final Stream<Set<String>> _saved = _service.savedBookings;

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: _saved,
        builder: (context, saved) => saved.data?.contains(widget.bookingId) ?? false
            ? Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: FilledButton.icon(
                  onPressed: () => _service.open(widget.bookingId),
                  icon: const Icon(Icons.airplane_ticket_outlined),
                  label: Text(context.tr('passenger.openBoardingPass')),
                ),
              )
            : const SizedBox.shrink(),
      );
}
