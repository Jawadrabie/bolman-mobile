import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../app/i18n/l10n.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets.dart';
import '../../booking/domain/booking.dart';
import '../domain/ticket.dart';
import 'ticket_share.dart';

class TicketCard extends StatelessWidget {
  const TicketCard({super.key, required this.ticket, required this.booking});

  final Ticket ticket;
  final BookingDetails booking;

  @override
  Widget build(BuildContext context) {
    final group = ticket.type == 'group';
    final name = group ? '' : ticket.passengerName ?? '';
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: .7)),
      ),
      child: Column(
        children: [
          if (name.isNotEmpty) Text(name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          Row(
            children: [
              const Icon(Icons.confirmation_num_outlined, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.tr(group ? 'passenger.groupTicket' : 'passenger.individualTicket'),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                ),
              ),
              Builder(
                builder: (button) => IconButton(
                  tooltip: context.tr('passenger.shareTicket'),
                  icon: const Icon(Icons.share_outlined),
                  onPressed: () {
                    final box = button.findRenderObject() as RenderBox?;
                    shareTicket(
                      context: context,
                      ticket: ticket,
                      booking: booking,
                      sharePositionOrigin:
                          box == null || !box.hasSize ? null : box.localToGlobal(Offset.zero) & box.size,
                    );
                  },
                ),
              ),
            ],
          ),
          const Divider(height: 32),
          // Tokens are 64 hex characters. Level M keeps the code at version 5
          // (37x37), so each module is large enough to scan off a glossy screen,
          // and the padding is wider than the 4-module quiet zone the spec asks for.
          QrImageView(
            data: ticket.qr,
            size: 240,
            backgroundColor: Colors.white,
            errorCorrectionLevel: QrErrorCorrectLevel.M,
            padding: const EdgeInsets.all(24),
            semanticsLabel: context.tr('passenger.ticketQrLabel', {'code': ticket.code}),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(ticket.code, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: AppSpacing.xs),
          StatusBadge(ticket.status),
        ],
      ),
    );
  }
}
