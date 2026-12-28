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
        if (boardingPass.isSupported)
          StreamBuilder(
            stream: boardingPass.savedBookings,
            builder: (context, saved) => saved.data?.contains(booking.id) ?? false
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: FilledButton.icon(
                      onPressed: () => boardingPass.open(booking.id),
                      icon: const Icon(Icons.airplane_ticket_outlined),
                      label: Text(context.tr('passenger.openBoardingPass')),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        for (final t in booking.tickets) TicketCard(ticket: t, booking: booking),
      ],
    );
  }
}
