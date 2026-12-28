import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/i18n/l10n.dart';
import '../../../../app/theme.dart';
import '../../../../shared/bottom_action_bar.dart';
import '../../../../shared/formatters.dart';
import '../../../../shared/widgets.dart';
import '../../../wallet/presentation/wallet_cubit.dart';
import '../../domain/booking.dart';
import '../booking_details_cubit.dart';
import '../bookings_cubit.dart';
import '../pay_pending_dialog.dart';

/// View ticket, cancel and modify. Expects a [BookingDetailsCubit] above it.
class BookingActionBar extends StatelessWidget {
  const BookingActionBar({super.key, required this.booking, required this.busy});

  final BookingDetails booking;
  final bool busy;

  @override
  Widget build(BuildContext context) => BottomActionBar(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.qr_code_2, size: 20),
                    label: Text(context.tr('passenger.viewTicket')),
                    onPressed: () => context.push('/ticket/${booking.id}'),
                  ),
                ),
                if (canCancelBooking(booking.status)) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      icon: const Icon(Icons.cancel_outlined, size: 18),
                      label: Text(context.tr('booking.cancel')),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.danger,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: busy ? null : () => _cancel(context),
                    ),
                  ),
                ],
              ],
            ),
            if (canModifyBooking(booking.status)) ...[
              const SizedBox(height: 8),
              FilledButton.icon(
                icon: const Icon(Icons.edit_calendar_rounded, size: 18),
                label: Text(context.tr('booking.modify')),
                onPressed: busy ? null : () => _modify(context),
              ),
            ],
          ],
        ),
      );

  Future<void> _cancel(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(context.tr('booking.cancelModalTitle')),
        content: Text(context.tr('booking.cancelModalBody')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(context.tr('common.cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(context.tr('booking.confirmCancel')),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final wallet = context.read<WalletCubit>();
    final bookings = context.read<BookingsCubit>();
    if (await context.read<BookingDetailsCubit>().cancel(booking.id)) {
      await Future.wait([wallet.load(), bookings.load()]);
    }
  }

  Future<void> _modify(BuildContext context) async {
    final cubit = context.read<BookingDetailsCubit>();
    var current = booking;
    if (bookingNeedsPayment(booking.status, booking.paymentStatus)) {
      final wantsToPay = await showPayPendingDialog(context, booking.total);
      if (!context.mounted) return;
      if (!wantsToPay) {
        showAppSnack(context, context.tr('booking.payFirstDeclined'), type: AppSnackType.info);
        return;
      }
      final paid = await cubit.payPending(booking.id);
      if (!paid || !context.mounted) return;
      unawaited(context.read<WalletCubit>().load());
      unawaited(context.read<BookingsCubit>().load());
      // Seats and tickets only exist after payment, so modify must start from
      // the refreshed booking rather than the stale one.
      final refreshed = cubit.state.details;
      if (refreshed == null) return;
      current = refreshed;
    }
    final updated = await context.push<bool>('/bookings/${current.id}/modify', extra: current);
    if (updated == true && context.mounted) await cubit.load(current.id);
  }
}
