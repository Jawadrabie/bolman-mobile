import 'package:flutter/material.dart';

import '../../app/theme.dart';
import 'infinite_marquee.dart';
import 'typewriter_text.dart';

/// Gradient hero banner with subtle floating orbs and entrance fade.
class HomeHeroBanner extends StatefulWidget {
  final String title;
  final List<String> typewriterPhrases;
  final List<String> marqueeItems;

  const HomeHeroBanner({
    super.key,
    required this.title,
    required this.typewriterPhrases,
    required this.marqueeItems,
  });

  @override
  State<HomeHeroBanner> createState() => _HomeHeroBannerState();
}

class _HomeHeroBannerState extends State<HomeHeroBanner> with SingleTickerProviderStateMixin {
  late final AnimationController _float;

  @override
  void initState() {
    super.initState();
    _float = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, (1 - t) * 16), child: child),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: DecoratedBox(
          decoration: const BoxDecoration(gradient: AppGradients.hero),
          child: Stack(
            children: [
              AnimatedBuilder(
                animation: _float,
                builder: (context, _) => Positioned(
                  top: -20 + _float.value * 12,
                  right: -10,
                  child: _orb(90, .14),
                ),
              ),
              AnimatedBuilder(
                animation: _float,
                builder: (context, _) => Positioned(
                  bottom: -24 + (1 - _float.value) * 10,
                  left: -16,
                  child: _orb(72, .10),
                ),
              ),
              Padding(
                padding:
                    const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .16),
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          child:
                              const Icon(Icons.directions_bus_filled_rounded, color: Colors.white, size: 22),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            widget.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 18,
                              height: 1.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    TypewriterRotatingText(
                      phrases: widget.typewriterPhrases,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .92),
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    if (widget.marqueeItems.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                          child: InfiniteMarquee(items: widget.marqueeItems),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _orb(double size, double alpha) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: alpha),
        ),
      );
}
