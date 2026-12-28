import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/i18n/l10n.dart';
import '../../../shared/cards.dart';
import '../../../shared/formatters.dart';
import '../../../shared/offline_note.dart';
import '../../../shared/state_box.dart';
import '../../../shared/widgets.dart';
import '../domain/booking.dart';
import 'booking_details_cubit.dart';
import 'widgets/booking_action_bar.dart';
import 'widgets/booking_details_cards.dart';

class BookingDetailsScreen extends StatelessWidget {
  final String bookingId;
  const BookingDetailsScreen({super.key, required this.bookingId});

  void _onState(BuildContext context, BookingDetailsState s) {
    if (s.error != null) showAppSnack(context, mapError(s.error!, context.l10n), type: AppSnackType.error);
    final message = switch (s.done) {
      BookingAction.cancelled => 'booking.cancelSuccess',
      BookingAction.paid => 'booking.paySuccess',
      null => null,
    };
    if (message != null) showAppSnack(context, context.tr(message), type: AppSnackType.success);
    if (s.done == BookingAction.cancelled) context.pop();
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (c) => BookingDetailsCubit(c.read(), c.read(), c.read())..load(bookingId),
        child: BlocConsumer<BookingDetailsCubit, BookingDetailsState>(
          listener: _onState,
          builder: (context, s) {
            final booking = s.details;
            return Scaffold(
              appBar: AppBar(title: Text(context.tr('booking.details')), leading: const BackButton()),
              bottomNavigationBar:
                  booking == null ? null : BookingActionBar(booking: booking, busy: s.actionLoading),
              body: StateBox(
                loading: s.loading,
                // A failed action keeps the booking on screen; the snack bar explains it.
                error: s.error != null && booking == null ? mapError(s.error!, context.l10n) : null,
                onRetry: () => context.read<BookingDetailsCubit>().load(bookingId),
                empty: booking == null,
                child: booking == null ? const SizedBox() : _Body(booking: booking, savedAt: s.savedAt),
              ),
            );
          },
        ),
      );
}

class _Body extends StatelessWidget {
  const _Body({required this.booking, required this.savedAt});
  final BookingDetails booking;
  final DateTime? savedAt;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        children: [
          if (savedAt != null) OfflineNote(savedAt: savedAt!),
          BookingStatusCard(booking: booking),
          BookingPriceCard(booking: booking),
          if (booking.trip != null) BookingTripCard(trip: booking.trip!, seats: booking.seatNumbers),
          const SizedBox(height: 12),
          BookingSectionTitle(icon: Icons.people_outline, text: context.tr('booking.passengers')),
          for (final p in booking.passengers) BookingPassengerTile(passenger: p),
          const SizedBox(height: 12),
          BookingSectionTitle(icon: Icons.confirmation_number_outlined, text: context.tr('booking.tickets')),
          for (final t in booking.tickets) BookingTicketTile(ticket: t),
          if (booking.status == 'completed' && booking.rating == null)
            OutlinedButton.icon(
              icon: const Icon(Icons.star_outline, size: 18),
              label: Text(context.tr('passenger.rateTrip')),
              onPressed: () async {
                final stars = await pickRating(context);
                if (stars != null && context.mounted) {
                  await context.read<BookingDetailsCubit>().rate(booking.id, stars);
                }
              },
            ),
          if (booking.rating != null)
            AppCard(
              child: Wrap(
                spacing: 12,
                children: [Text('${context.tr('passenger.yourRating')}:'), starRatingRow(booking.rating!)],
              ),
            ),
        ],
      );
}
