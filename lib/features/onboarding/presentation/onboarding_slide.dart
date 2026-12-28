import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../app/theme.dart';
import '../../../shared/cards.dart';

class OnboardItem {
  final String title;
  final String body;
  final String asset;
  final IconData icon;
  final List<Color> gradient;

  const OnboardItem({
    required this.title,
    required this.body,
    required this.asset,
    required this.icon,
    required this.gradient,
  });
}

class OnboardingSlide extends StatefulWidget {
  final OnboardItem item;
  final bool active;
  final Animation<double> floatAnimation;

  const OnboardingSlide({
    super.key,
    required this.item,
    required this.active,
    required this.floatAnimation,
  });

  @override
  State<OnboardingSlide> createState() => _OnboardingSlideState();
}

class _OnboardingSlideState extends State<OnboardingSlide> with SingleTickerProviderStateMixin {
  late final AnimationController _enterController;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _enterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 680),
    );
    _fade = CurvedAnimation(parent: _enterController, curve: Curves.easeOutCubic);
    _slide = Tween<Offset>(begin: const Offset(0, .08), end: Offset.zero).animate(
      CurvedAnimation(parent: _enterController, curve: Curves.easeOutCubic),
    );
    if (widget.active) _enterController.forward();
  }

  @override
  void didUpdateWidget(covariant OnboardingSlide oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _enterController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _enterController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: .72);

    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, 0),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: AnimatedBuilder(
                    animation: widget.floatAnimation,
                    builder: (context, child) {
                      final t = widget.floatAnimation.value;
                      final dy = math.sin(t * math.pi) * 10;
                      final scale = 1 + (math.sin(t * math.pi) * .02);
                      return Transform.translate(
                        offset: Offset(0, dy),
                        child: Transform.scale(scale: scale, child: child),
                      );
                    },
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 260,
                          height: 260,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                widget.item.gradient.first.withValues(alpha: .22),
                                widget.item.gradient.last.withValues(alpha: 0),
                              ],
                            ),
                          ),
                        ),
                        GlassCard(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: Stack(
                            children: [
                              Positioned(
                                top: 0,
                                right: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(AppSpacing.sm),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(colors: widget.item.gradient),
                                    borderRadius: BorderRadius.circular(AppRadius.md),
                                    boxShadow: AppShadows.subtle(widget.item.gradient.first),
                                  ),
                                  child: Icon(widget.item.icon, color: Colors.white, size: 22),
                                ),
                              ),
                              Center(
                                child: SvgPicture.asset(
                                  widget.item.asset,
                                  height: 220,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                widget.item.title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  height: 1.2,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                widget.item.body,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: muted,
                  height: 1.55,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
