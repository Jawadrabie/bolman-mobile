import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../app/i18n/l10n.dart';
import '../app/theme.dart';
import 'cards.dart';

class StateBox extends StatelessWidget {
  final bool loading;
  final bool empty;
  final String? error;
  final Widget child;
  final String? emptyMessage;
  final String? emptyTitle;
  final String? assetName;
  final Widget? emptyActions;
  final VoidCallback? onRetry;

  const StateBox({
    super.key,
    required this.loading,
    this.empty = false,
    this.error,
    required this.child,
    this.emptyMessage,
    this.emptyTitle,
    this.assetName,
    this.emptyActions,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) return const _LoadingPlaceholder();
    if (error != null) {
      return _StateMessage(
        icon: Icons.error_outline_rounded,
        title: context.tr('common.errorTitle'),
        message: error!,
        color: Theme.of(context).colorScheme.error,
        assetName: assetName,
        actions: onRetry == null
            ? null
            : FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: Text(context.tr('common.retry')),
              ),
      );
    }
    if (empty) {
      return _StateMessage(
        icon: Icons.inbox_outlined,
        title: emptyTitle ?? context.tr('common.emptyTitle'),
        message: emptyMessage ?? context.tr('common.noData'),
        color: Theme.of(context).colorScheme.primary,
        assetName: assetName,
        actions: emptyActions,
      );
    }
    return child;
  }
}

class _LoadingPlaceholder extends StatelessWidget {
  const _LoadingPlaceholder();

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        children: const [
          ShimmerBlock(height: 110),
          SizedBox(height: AppSpacing.md),
          ShimmerBlock(height: 90),
          SizedBox(height: AppSpacing.md),
          ShimmerBlock(height: 90),
        ],
      );
}

class _StateMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Color color;
  final String? assetName;
  final Widget? actions;

  const _StateMessage({
    required this.icon,
    required this.title,
    required this.message,
    required this.color,
    this.assetName,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final hasAsset = assetName != null && assetName!.trim().isNotEmpty;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (hasAsset)
              SizedBox(
                height: 110,
                width: 110,
                child: SvgPicture.asset(assetName!),
              )
            else
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 32),
              ),
            const SizedBox(height: AppSpacing.md),
            Text(title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
            const SizedBox(height: AppSpacing.xs),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: .75),
                  ),
            ),
            if (actions != null) ...[
              const SizedBox(height: AppSpacing.lg),
              actions!,
            ],
          ],
        ),
      ),
    );
  }
}
