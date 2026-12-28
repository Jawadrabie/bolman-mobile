import 'package:flutter/material.dart';

import '../../../../app/i18n/l10n.dart';
import '../../../../app/theme.dart';
import '../../../../shared/city_visual.dart';
import '../../../../shared/formatters.dart';
import '../../domain/trip.dart';

class SearchForm extends StatelessWidget {
  final City? from;
  final City? to;
  final DateTime date;
  final int? activeQuickDate;
  final bool loading;
  final VoidCallback onFromTap;
  final VoidCallback onToTap;
  final VoidCallback? onSwap;
  final ValueChanged<int> onQuickDate;
  final VoidCallback onPickDate;
  final VoidCallback? onSearch;

  const SearchForm({
    super.key,
    required this.from,
    required this.to,
    required this.date,
    required this.activeQuickDate,
    required this.loading,
    required this.onFromTap,
    required this.onToTap,
    required this.onSwap,
    required this.onQuickDate,
    required this.onPickDate,
    required this.onSearch,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final quickLabels = [
      context.tr('passenger.quickToday'),
      context.tr('passenger.quickTomorrow'),
      context.tr('passenger.quickWeekend'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _CityPickerField(
                title: context.tr('passenger.from'),
                value: from?.name,
                onTap: onFromTap,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 18),
              child: _SwapButton(onPressed: onSwap),
            ),
            Expanded(
              child: _CityPickerField(
                title: context.tr('passenger.to'),
                value: to?.name,
                onTap: onToTap,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest.withValues(alpha: .45),
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.tr('passenger.date'),
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: List.generate(quickLabels.length, (i) {
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsetsDirectional.only(
                        start: i == 0 ? 0 : AppSpacing.xxs,
                        end: i == quickLabels.length - 1 ? 0 : AppSpacing.xxs,
                      ),
                      child: _QuickDatePill(
                        label: quickLabels[i],
                        selected: activeQuickDate == i,
                        onTap: () => onQuickDate(i),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: AppSpacing.sm),
              _DatePickerTile(date: date, onTap: onPickDate),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: 52,
          child: FilledButton.icon(
            icon: loading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: scheme.onPrimary,
                    ),
                  )
                : const Icon(Icons.search_rounded),
            onPressed: onSearch,
            label: Text(
              context.tr('passenger.search'),
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
          ),
        ),
      ],
    );
  }
}

class _SwapButton extends StatefulWidget {
  final VoidCallback? onPressed;

  const _SwapButton({required this.onPressed});

  @override
  State<_SwapButton> createState() => _SwapButtonState();
}

class _SwapButtonState extends State<_SwapButton> with SingleTickerProviderStateMixin {
  late final AnimationController _spin;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(vsync: this, duration: const Duration(milliseconds: 380));
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (widget.onPressed == null) return;
    _spin.forward(from: 0).then((_) {
      if (mounted) _spin.value = 0;
    });
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.primaryContainer,
      shape: const CircleBorder(),
      elevation: widget.onPressed != null ? 1 : 0,
      shadowColor: scheme.primary.withValues(alpha: .25),
      child: InkWell(
        onTap: widget.onPressed == null ? null : _handleTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 40,
          height: 40,
          child: RotationTransition(
            turns: Tween<double>(begin: 0, end: .5)
                .animate(CurvedAnimation(parent: _spin, curve: Curves.easeOutBack)),
            child: Icon(
              Icons.swap_vert_rounded,
              size: 22,
              color: widget.onPressed != null ? scheme.primary : scheme.onSurface.withValues(alpha: .35),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickDatePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _QuickDatePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: selected ? scheme.primary : scheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(
              color: selected ? scheme.primary : scheme.outline.withValues(alpha: .7),
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected ? scheme.onPrimary : scheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _DatePickerTile extends StatelessWidget {
  final DateTime date;
  final VoidCallback onTap;

  const _DatePickerTile({required this.date, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: scheme.outline.withValues(alpha: .7)),
          ),
          child: Row(
            children: [
              Icon(Icons.calendar_month_rounded, size: 20, color: scheme.primary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  formatSearchDate(date),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
                      ),
                ),
              ),
              Icon(Icons.chevron_left_rounded, color: scheme.onSurfaceVariant, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}

class _CityPickerField extends StatelessWidget {
  final String title;
  final String? value;
  final VoidCallback onTap;

  const _CityPickerField({
    required this.title,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final filled = value != null;

    return Material(
      color: scheme.surfaceContainerHighest.withValues(alpha: .5),
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  if (filled)
                    CityThumbnail(cityName: value!, size: 28)
                  else
                    Icon(
                      Icons.location_on_outlined,
                      size: 17,
                      color: scheme.onSurfaceVariant,
                    ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      value ?? '—',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: filled ? scheme.onSurface : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Icon(Icons.keyboard_arrow_down_rounded, size: 22, color: scheme.onSurfaceVariant),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
