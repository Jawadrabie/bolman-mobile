import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:shimmer/shimmer.dart';

import '../app/theme.dart';

class AppCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  const AppCard({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(18)});

  @override
  Widget build(BuildContext context) {
    final card = Card(child: Padding(padding: padding, child: child));
    return onTap == null ? card : InkWell(borderRadius: BorderRadius.circular(24), onTap: onTap, child: card);
  }
}

class ShimmerBlock extends StatelessWidget {
  final double height;
  final double? width;
  final BorderRadius? borderRadius;
  final EdgeInsets margin;

  const ShimmerBlock({
    super.key,
    required this.height,
    this.width,
    this.borderRadius,
    this.margin = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = dark ? AppColors.shimmerBaseDark : AppColors.shimmerBaseLight;
    final highlight = dark ? AppColors.shimmerHighlightDark : AppColors.shimmerHighlightLight;
    return Container(
      margin: margin,
      child: Shimmer.fromColors(
        baseColor: base,
        highlightColor: highlight,
        child: Container(
          height: height,
          width: width,
          decoration: BoxDecoration(
            color: base,
            borderRadius: borderRadius ?? BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
    );
  }
}

class AnimatedListItem extends StatelessWidget {
  final Widget child;
  final int index;
  final EdgeInsetsGeometry? padding;

  const AnimatedListItem({
    super.key,
    required this.child,
    required this.index,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final content = padding != null ? Padding(padding: padding!, child: child) : child;
    return AnimationConfiguration.staggeredList(
      position: index,
      duration: const Duration(milliseconds: 360),
      child: SlideAnimation(
        verticalOffset: 26,
        child: FadeInAnimation(child: content),
      ),
    );
  }
}

class AnimatedAppCard extends StatelessWidget {
  final Widget child;
  final int index;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  const AnimatedAppCard({
    super.key,
    required this.child,
    required this.index,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
  });

  @override
  Widget build(BuildContext context) => AnimationConfiguration.staggeredList(
        position: index,
        duration: const Duration(milliseconds: 360),
        child: SlideAnimation(
          verticalOffset: 26,
          child: FadeInAnimation(
            child: AppCard(
              padding: padding,
              onTap: onTap,
              child: child,
            ),
          ),
        ),
      );
}

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(AppRadius.lg);
    final content = Padding(padding: padding, child: child);

    // A Material, not a coloured Container: ListTile (and any InkWell) paints its
    // background and ink splash onto the nearest Material ancestor, so a coloured
    // box in between hides those effects entirely.
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: AppShadows.subtle(AppColors.primary),
      ),
      child: Material(
        color: dark ? Colors.white.withValues(alpha: .06) : Colors.white.withValues(alpha: .7),
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: Colors.white.withValues(alpha: dark ? .18 : .7)),
        ),
        child: onTap == null ? content : InkWell(borderRadius: radius, onTap: onTap, child: content),
      ),
    );
  }
}
