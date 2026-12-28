import 'package:flutter/material.dart' hide Badge;

import '../../../../app/i18n/l10n.dart';
import '../../../../app/theme.dart';
import '../../../../shared/cards.dart';
import '../../../../shared/formatters.dart';
import '../../../../shared/widgets.dart';
import '../../../search/domain/trip.dart';
import '../../../tickets/domain/ticket.dart';
import '../../domain/booking.dart';

class BookingSectionTitle extends StatelessWidget {
  const BookingSectionTitle({super.key, required this.icon, required this.text, this.trailing});

  final IconData icon;
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(child: Text(text, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15))),
            if (trailing != null) trailing!,
          ],
        ),
      );
}

class BookingStatusCard extends StatelessWidget {
  const BookingStatusCard({super.key, required this.booking});
  final BookingDetails booking;

  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BookingSectionTitle(
              icon: Icons.info_outline,
              text: context.tr('booking.statusCard'),
              trailing: Badge(text: ticketModeLabel(context, booking.ticketMode), color: AppColors.accent),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [StatusBadge(booking.status), StatusBadge(booking.paymentStatus)],
            ),
          ],
        ),
      );
}

class BookingPriceCard extends StatelessWidget {
  const BookingPriceCard({super.key, required this.booking});
  final BookingDetails booking;

  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BookingSectionTitle(icon: Icons.receipt_long_outlined, text: context.tr('booking.commercial')),
            Wrap(
              spacing: 16,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  formatMoney(booking.total, context.l10n),
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: AppColors.primary),
                ),
                Text('${booking.count} ${context.tr('passenger.passengersCount')}'),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${context.tr('booking.createdAt')}: ${formatDateTime(booking.createdAt)}',
              style: _muted(context),
            ),
          ],
        ),
      );
}

class BookingTripCard extends StatelessWidget {
  const BookingTripCard({super.key, required this.trip, required this.seats});
  final Trip trip;
  final List<int> seats;

  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BookingSectionTitle(
              icon: Icons.directions_bus_outlined,
              text: context.tr('booking.journey'),
              trailing: Text(trip.companyName),
            ),
            Text(
              '${trip.originName} ${context.tr('common.routeArrow')} ${trip.destinationName}',
              style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.primary, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(formatDateTime(trip.departure)),
            if (seats.isNotEmpty) Text('${context.tr('passenger.seatsLabel')}: ${seats.join(', ')}'),
          ],
        ),
      );
}

class BookingPassengerTile extends StatelessWidget {
  const BookingPassengerTile({super.key, required this.passenger});
  final BookingPassenger passenger;

  @override
  Widget build(BuildContext context) => _IconTile(
        icon: Icons.person,
        title: passenger.fullName,
        subtitle: '${passenger.phone ?? '-'} · ${passenger.nationalId}',
      );
}

class BookingTicketTile extends StatelessWidget {
  const BookingTicketTile({super.key, required this.ticket});
  final Ticket ticket;

  @override
  Widget build(BuildContext context) {
    final name = ticket.type == 'individual' ? ticket.passengerName ?? '' : '';
    return _IconTile(
      icon: Icons.qr_code,
      title: ticket.code,
      subtitle: [
        if (name.isNotEmpty) name,
        ticketModeLabel(context, ticket.type),
        context.trStatus(ticket.status),
      ].join(' · '),
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.icon, required this.title, required this.subtitle});
  final IconData icon;
  final String title, subtitle;

  @override
  Widget build(BuildContext context) => AppCard(
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.primary.withValues(alpha: .1),
              child: Icon(icon, size: 18, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text(subtitle, style: _muted(context)),
                ],
              ),
            ),
          ],
        ),
      );
}

String ticketModeLabel(BuildContext context, String mode) =>
    context.tr(mode == 'group' ? 'ticketMode.group' : 'ticketMode.individual');

TextStyle _muted(BuildContext context) =>
    TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: .7));
