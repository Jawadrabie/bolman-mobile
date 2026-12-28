import 'package:flutter/material.dart';

import '../app/theme.dart';

class BookingStepIndicator extends StatelessWidget {
  final int currentStep;
  final List<String> labels;

  const BookingStepIndicator({
    super.key,
    required this.currentStep,
    required this.labels,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, AppSpacing.md),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: theme.dividerColor.withValues(alpha: .6)),
      ),
      child: Row(
        children: List.generate(labels.length, (index) {
          final done = index <= currentStep;
          final isLast = index == labels.length - 1;
          return Expanded(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: _line(theme, visible: index > 0, done: done)),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: done ? AppColors.primary : theme.colorScheme.surfaceContainerHighest,
                      ),
                      child: Text(
                        '${index + 1}',
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          color: done ? Colors.white : theme.colorScheme.onSurface.withValues(alpha: .7),
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Expanded(child: _line(theme, visible: !isLast, done: index < currentStep)),
                  ],
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    labels[index],
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: done ? AppColors.primary : theme.colorScheme.onSurface.withValues(alpha: .65),
                      fontWeight: done ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _line(ThemeData theme, {required bool visible, required bool done}) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        height: 2,
        color: !visible
            ? Colors.transparent
            : done
                ? AppColors.primary
                : theme.dividerColor.withValues(alpha: .6),
      );
}
