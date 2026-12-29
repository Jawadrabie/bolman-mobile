import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/i18n/l10n.dart';
import '../../../app/theme.dart';
import '../../../shared/cards.dart';
import '../../../shared/formatters.dart';
import '../../../shared/state_box.dart';
import '../../../shared/widgets.dart';
import '../../wallet/presentation/wallet_cubit.dart';
import '../domain/booking_draft.dart';
import 'booking_cubit.dart';
import 'bookings_cubit.dart';
import 'widgets/booking_steps.dart';
import 'widgets/seat_hold_banner.dart';

class PaymentScreen extends StatelessWidget {
  final BookingDraft draft;
  const PaymentScreen({super.key, required this.draft});

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
        providers: [
          BlocProvider(create: (c) => WalletCubit(c.read())..load()),
          BlocProvider(create: (c) => BookingCubit(c.read())),
        ],
        child: BlocConsumer<BookingCubit, BookingState>(
          listener: (c, s) {
            if (s.error != null) showAppSnack(c, mapError(s.error!, L10n.of(c)), type: AppSnackType.error);
            if (s.bookingId != null) {
              c.read<BookingsCubit>().load();
              // The wallet tab has its own cubit above this screen.
              context.read<WalletCubit>().load();
              // Home goes underneath the ticket, so that Android's back button
              // returns there instead of closing the app.
              GoRouter.of(c)
                ..go('/home')
                ..push('/ticket/${s.bookingId}');
            }
          },
          builder: (c, bs) => Scaffold(
            appBar: AppBar(
              title: Text(c.tr('passenger.payment')),
              leading: const BackButton(),
            ),
            body: SeatHoldBanner(
                until: draft.heldUntil,
                builder: (c, expired) => BlocBuilder<WalletCubit, WalletState>(
                      builder: (c, ws) {
                        final bal = ws.wallet?.balance ?? 0;
                        final enough = bal >= draft.total;
                        return StateBox(
                          loading: ws.loading,
                          error: ws.error != null ? mapError(ws.error!, L10n.of(c)) : null,
                          onRetry: () => c.read<WalletCubit>().load(),
                          child: ListView(
                            padding: const EdgeInsets.all(18),
                            children: [
                              const BookingSteps(current: 2),
                              Header(
                                  title: c.tr('passenger.total'), subtitle: formatMoney(draft.total, c.l10n)),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(AppSpacing.lg),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(AppRadius.lg),
                                  gradient: AppGradients.wallet,
                                  boxShadow: AppShadows.medium(AppColors.primary),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(c.tr('passenger.yourBalance'),
                                        style: TextStyle(color: Colors.white.withValues(alpha: .8))),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      formatMoney(bal, c.l10n),
                                      style: const TextStyle(
                                          color: Colors.white, fontWeight: FontWeight.w900, fontSize: 24),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              AppCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                        '${c.tr('passenger.seatsLabel')}: ${draft.seats.map((e) => e.number).join(', ')}'),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      '${c.tr('passenger.ticketTypeLabel')}: ${draft.mode == 'group' ? c.tr('ticketMode.group') : c.tr('ticketMode.individual')}',
                                    ),
                                  ],
                                ),
                              ),
                              if (!enough)
                                Text(c.tr('passenger.insufficientBalance'),
                                    style: const TextStyle(color: Colors.red)),
                              FilledButton(
                                onPressed: !enough || expired || bs.loading
                                    ? null
                                    : () => c.read<BookingCubit>().confirm(draft),
                                child: bs.loading
                                    ? const CircularProgressIndicator()
                                    : Text(c.tr('passenger.confirmPay')),
                              ),
                            ],
                          ),
                        );
                      },
                    )),
          ),
        ),
      );
}
