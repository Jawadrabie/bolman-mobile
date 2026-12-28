import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/i18n/l10n.dart';
import '../../../app/theme.dart';
import '../../../shared/cards.dart';
import '../../../shared/formatters.dart';
import '../../../shared/state_box.dart';
import '../../../shared/widgets.dart';
import 'notifications_cubit.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    // The cubit is app-wide and loads once at start, so resync every time the
    // page opens instead of showing whatever was cached then.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<NotificationsCubit>().load();
    });
  }

  IconData _typeIcon(String type) {
    if (type.contains('booking')) return Icons.confirmation_num_outlined;
    if (type.contains('wallet') || type.contains('payment')) return Icons.account_balance_wallet_outlined;
    if (type.contains('offer')) return Icons.local_offer_outlined;
    return Icons.notifications_outlined;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(context.tr('passenger.notificationsTitle')),
          leading: const BackButton(),
        ),
        body: BlocBuilder<NotificationsCubit, NotificationsState>(
          builder: (c, s) {
            final items = s.items;
            return RefreshIndicator(
              onRefresh: () => c.read<NotificationsCubit>().load(),
              child: items.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: MediaQuery.of(c).size.height * 0.4,
                          // A failed query used to render as "no notifications";
                          // show why instead so it is not mistaken for empty.
                          child: StateBox(
                            loading: s.loading,
                            empty: s.error == null,
                            error: s.error == null ? null : mapError(s.error!, c.l10n),
                            onRetry: () => c.read<NotificationsCubit>().load(),
                            assetName: 'assets/images/empty_notifications.svg',
                            child: const SizedBox.shrink(),
                          ),
                        ),
                      ],
                    )
                  : ListView(
                      padding: const EdgeInsets.all(18),
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: items
                          .map(
                            (n) => Dismissible(
                              key: ValueKey(n.id),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(AppRadius.lg),
                                  color: AppColors.danger,
                                ),
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                                child: const Icon(Icons.delete_outline, color: Colors.white),
                              ),
                              onDismissed: (_) => c.read<NotificationsCubit>().read(n.id),
                              child: AppCard(
                                onTap: () => c.read<NotificationsCubit>().read(n.id),
                                child: ListTile(
                                  leading: Icon(_typeIcon(n.type), color: Theme.of(c).colorScheme.primary),
                                  title: Text(
                                    n.title,
                                    style: TextStyle(fontWeight: n.read ? FontWeight.w600 : FontWeight.w900),
                                  ),
                                  subtitle: Text(n.message),
                                  trailing: n.read
                                      ? null
                                      : Badge(
                                          text: c.tr('passenger.notificationsUnread'),
                                          color: AppColors.primary),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
            );
          },
        ),
      );
}
