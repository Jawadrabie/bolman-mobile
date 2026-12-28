import 'package:flutter/material.dart';

import '../../app/theme.dart';

class SegmentOption<T> {
  final T value;
  final String label;
  final IconData? icon;

  const SegmentOption({required this.value, required this.label, this.icon});
}

/// Sliding-pill segmented control with spring-like animation.
class AnimatedSegmentBar<T> extends StatelessWidget {
  final List<SegmentOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final double height;

  const AnimatedSegmentBar({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.height = 44,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final selectedIndex = options.indexWhere((o) => o.value == selected).clamp(0, options.length - 1);

    return Container(
      height: height,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: dark ? AppColors.surfaceDark : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: dark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tabWidth = constraints.maxWidth / options.length;
          final isRtl = Directionality.of(context) == TextDirection.rtl;
          final pillStart =
              isRtl ? tabWidth * (options.length - 1 - selectedIndex) : tabWidth * selectedIndex;
          return Stack(
            alignment: Alignment.center,
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                left: pillStart,
                top: 0,
                bottom: 0,
                width: tabWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: AppGradients.hero,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    boxShadow: AppShadows.subtle(AppColors.primary),
                  ),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: options.map((opt) {
                  final isSelected = opt.value == selected;
                  return Expanded(
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => onChanged(opt.value),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 220),
                            // From the theme, so the app font is used here too.
                            style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                                  fontSize: 13,
                                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                  color: isSelected ? Colors.white : scheme.onSurface.withValues(alpha: .72),
                                ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (opt.icon != null) ...[
                                  Icon(
                                    opt.icon,
                                    size: 16,
                                    color:
                                        isSelected ? Colors.white : scheme.onSurface.withValues(alpha: .55),
                                  ),
                                  const SizedBox(width: 5),
                                ],
                                Flexible(
                                  child: Text(
                                    opt.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          );
        },
      ),
    );
  }
}
