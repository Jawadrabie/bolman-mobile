import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'i18n/l10n.dart';

class ShimmerTitle extends StatelessWidget {
  const ShimmerTitle({super.key, required this.controller, required this.opacity});

  final AnimationController controller;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(-1.5 + controller.value * 3, 0),
              end: Alignment(-0.5 + controller.value * 3, 0),
              colors: [
                Colors.white.withValues(alpha: 0.75),
                Colors.white,
                Colors.white.withValues(alpha: 0.75),
              ],
              stops: const [0.2, 0.5, 0.8],
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: Column(
        children: [
          Text(
            context.tr('auth.heroTitle'),
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4,
                ),
          ),
          const SizedBox(height: 10),
          Text(
            context.tr('auth.heroSubtitle'),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.84 * opacity),
                  fontWeight: FontWeight.w500,
                ),
          ),
        ],
      ),
    );
  }
}

class RippleRing extends StatelessWidget {
  const RippleRing({super.key, required this.progress, required this.size});

  final double progress;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scale = 0.85 + progress * 0.55;
    final opacity = (1 - progress) * 0.28;

    return Transform.scale(
      scale: scale,
      child: Opacity(
        opacity: opacity,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: 0.55), width: 2),
          ),
        ),
      ),
    );
  }
}

class SpeedLines extends StatelessWidget {
  const SpeedLines({super.key, required this.controller});

  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return CustomPaint(
          size: size,
          painter: _SpeedLinesPainter(controller.value),
        );
      },
    );
  }
}

class _SpeedLinesPainter extends CustomPainter {
  _SpeedLinesPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 6; i++) {
      final baseY = size.height * (0.18 + i * 0.12);
      final offset = ((t + i * 0.14) % 1.0) * size.width;
      final lineW = size.width * (0.08 + (i % 3) * 0.03);
      canvas.drawLine(
        Offset(offset - lineW, baseY),
        Offset(offset, baseY),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SpeedLinesPainter oldDelegate) => oldDelegate.t != t;
}

class LoadingBar extends StatelessWidget {
  const LoadingBar({super.key, required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 120,
        height: 3,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: Stack(
            children: [
              Container(color: Colors.white.withValues(alpha: 0.18)),
              FractionallySizedBox(
                widthFactor: 0.35 + progress * 0.45,
                alignment: Alignment(-1 + progress * 2, 0),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.white.withValues(alpha: 0.2),
                        Colors.white.withValues(alpha: 0.95),
                        Colors.white.withValues(alpha: 0.2),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FloatingOrb extends StatefulWidget {
  const FloatingOrb({
    super.key,
    required this.size,
    required this.opacity,
    required this.duration,
    this.top,
    this.left,
    this.right,
    this.bottom,
    this.reverse = false,
  });

  final double size;
  final double opacity;
  final Duration duration;
  final double? top;
  final double? left;
  final double? right;
  final double? bottom;
  final bool reverse;

  @override
  State<FloatingOrb> createState() => _FloatingOrbState();
}

class _FloatingOrbState extends State<FloatingOrb> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: widget.top,
      left: widget.left,
      right: widget.right,
      bottom: widget.bottom,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final v = widget.reverse ? 1 - _controller.value : _controller.value;
          return Transform.translate(
            offset: Offset(math.sin(v * math.pi) * 12, (v - 0.5) * 22),
            child: Opacity(
              opacity: widget.opacity * (0.7 + v * 0.3),
              child: child,
            ),
          );
        },
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.16),
          ),
        ),
      ),
    );
  }
}
