import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/i18n/l10n.dart';
import '../../../app/theme.dart';
import '../../../core/datetime_utils.dart';
import '../../../shared/cards.dart';
import '../../../shared/formatters.dart';
import '../../../shared/state_box.dart';
import '../domain/wallet.dart';
import 'wallet_cubit.dart';

class WalletScreen extends StatelessWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.tr('passenger.myWallet'))),
        body: BlocBuilder<WalletCubit, WalletState>(
          builder: (c, s) => RefreshIndicator(
            onRefresh: () => c.read<WalletCubit>().load(),
            child: StateBox(
              loading: s.loading,
              error: s.error != null ? mapError(s.error!, L10n.of(c)) : null,
              onRetry: () => c.read<WalletCubit>().load(),
              assetName: 'assets/images/empty_wallet.svg',
              child: ListView(
                padding: const EdgeInsets.all(18),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      gradient: AppGradients.wallet,
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                      boxShadow: AppShadows.medium(AppColors.primary),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.tr('passenger.balance'),
                            style: TextStyle(color: Colors.white.withValues(alpha: .75))),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          formatMoney(s.wallet?.balance ?? 0, c.l10n),
                          style:
                              const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 26),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _WalletSummary(txs: s.txs),
                  const SizedBox(height: 12),
                  _WalletGroupedTransactions(grouped: _groupTransactions(s.txs)),
                ],
              ),
            ),
          ),
        ),
      );
}

class _WalletSummary extends StatelessWidget {
  final List<WalletTx> txs;

  const _WalletSummary({required this.txs});

  @override
  Widget build(BuildContext context) {
    final income = txs.where((e) => e.type == 'credit').fold<double>(0, (p, c) => p + c.amount);
    final expense = txs.where((e) => e.type != 'credit').fold<double>(0, (p, c) => p + c.amount);
    return Row(
      children: [
        Expanded(
          child: AppCard(
            child: Column(
              children: [
                Text(context.tr('passenger.walletIncome')),
                const SizedBox(height: AppSpacing.xs),
                Text(formatMoney(income, context.l10n),
                    style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.success)),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: AppCard(
            child: Column(
              children: [
                Text(context.tr('passenger.walletExpense')),
                const SizedBox(height: AppSpacing.xs),
                Text(formatMoney(expense, context.l10n),
                    style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.danger)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

Map<String, List<WalletTx>> _groupTransactions(List<WalletTx> txs) {
  final now = syriaNow();
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = today.subtract(const Duration(days: 1));
  final weekStart = today.subtract(Duration(days: today.weekday - 1));
  final map = <String, List<WalletTx>>{
    'today': [],
    'yesterday': [],
    'week': [],
    'earlier': [],
  };
  for (final tx in txs) {
    final d = DateTime(tx.createdAt.year, tx.createdAt.month, tx.createdAt.day);
    if (d == today) {
      map['today']!.add(tx);
    } else if (d == yesterday) {
      map['yesterday']!.add(tx);
    } else if (d.isAfter(weekStart.subtract(const Duration(days: 1)))) {
      map['week']!.add(tx);
    } else {
      map['earlier']!.add(tx);
    }
  }
  return {
    for (final entry in map.entries)
      if (entry.value.isNotEmpty) entry.key: entry.value,
  };
}

String _groupLabel(BuildContext context, String key) {
  switch (key) {
    case 'today':
      return context.tr('passenger.txToday');
    case 'yesterday':
      return context.tr('passenger.txYesterday');
    case 'week':
      return context.tr('passenger.txThisWeek');
    default:
      return context.tr('passenger.txEarlier');
  }
}

class _WalletGroupedTransactions extends StatelessWidget {
  final Map<String, List<WalletTx>> grouped;

  const _WalletGroupedTransactions({required this.grouped});

  @override
  Widget build(BuildContext context) => Column(
        children: grouped.entries
            .map(
              (entry) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                    child: Text(_groupLabel(context, entry.key),
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  ...entry.value.map(
                    (x) => AppCard(
                      child: ListTile(
                        leading: Icon(
                          x.type == 'credit' ? Icons.add_circle : Icons.remove_circle,
                          color: x.type == 'credit' ? AppColors.success : Colors.red,
                        ),
                        title: Text(context.tr('walletSource.${x.source}')),
                        subtitle: Text(formatDateTime(x.createdAt, context.l10n.languageCode)),
                        trailing: Text(formatMoney(x.amount, context.l10n)),
                      ),
                    ),
                  ),
                ],
              ),
            )
            .toList(),
      );
}
