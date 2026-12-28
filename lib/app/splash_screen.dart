import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/auth/presentation/auth_cubit.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import 'splash_effects.dart';
import 'theme.dart';

/// Gradient-only shell shown while [GoRouter] initializes — matches native launch screen.
class SplashBootstrap extends StatelessWidget {
  const SplashBootstrap({super.key});

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(gradient: AppGradients.hero),
      child: SizedBox.expand(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  static const _minSplash = Duration(milliseconds: 3500);

  late final AnimationController _master;
  late final AnimationController _pulse;
  late final AnimationController _ripple;
  late final AnimationController _shimmer;
  late final AnimationController _lines;

  @override
  void initState() {
    super.initState();

    _master = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))
      ..repeat(reverse: true);
    _ripple = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();
    _shimmer = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat();
    _lines = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();

    unawaited(_master.forward());
    unawaited(_resolve());
  }

  Future<void> _resolve() async {
    final started = DateTime.now();
    final auth = context.read<AuthCubit>();

    if (auth.state.loading) {
      await auth.stream.firstWhere((s) => !s.loading);
    }

    final elapsed = DateTime.now().difference(started);
    if (elapsed < _minSplash) {
      await Future<void>.delayed(_minSplash - elapsed);
    }

    if (!mounted) return;

    final a = auth.state;
    if (a.authed) {
      context.go(a.isDriver ? '/driver' : '/home');
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getBool(OnboardingScreen.seenKey) ?? false;
    if (!mounted) return;
    context.go(seen ? '/login' : '/onboarding');
  }

  @override
  void dispose() {
    _master.dispose();
    _pulse.dispose();
    _ripple.dispose();
    _shimmer.dispose();
    _lines.dispose();
    super.dispose();
  }

  double _progress(double t, double start, double end) {
    if (t <= start) return 0;
    if (t >= end) return 1;
    return (t - start) / (end - start);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final logoSize = math.min(size.width * 0.64, 270.0);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(decoration: BoxDecoration(gradient: AppGradients.hero)),
          ..._backgroundOrbs(size),
          SpeedLines(controller: _lines),
          AnimatedBuilder(
            animation: Listenable.merge([_master, _pulse, _ripple]),
            builder: (context, _) {
              final t = _master.value;
              final logoScale = TweenSequence<double>([
                TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.14), weight: 55),
                TweenSequenceItem(tween: Tween(begin: 1.14, end: 1.0), weight: 45),
              ]).transform(t.clamp(0.0, 1.0));
              final logoOpacity = Curves.easeOut.transform(_progress(t, 0, 0.25));
              final titleOpacity = Curves.easeOut.transform(_progress(t, 0.38, 0.78));
              final titleDy = (1 - Curves.easeOutCubic.transform(_progress(t, 0.38, 0.82))) * 28;
              final breathe = 1 + (_pulse.value * 0.04);

              return Stack(
                fit: StackFit.expand,
                children: [
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: logoSize * 1.35,
                          height: logoSize * 1.35,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              for (var i = 0; i < 3; i++)
                                RippleRing(
                                  progress: (_ripple.value + i * 0.33) % 1.0,
                                  size: logoSize,
                                ),
                              Transform.scale(
                                scale: logoScale * breathe,
                                child: Opacity(
                                  opacity: logoOpacity,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.white.withValues(alpha: 0.35 + _pulse.value * 0.15),
                                          blurRadius: logoSize * 0.38,
                                          spreadRadius: logoSize * 0.02,
                                        ),
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.22),
                                          blurRadius: 32,
                                          offset: const Offset(0, 16),
                                        ),
                                      ],
                                    ),
                                    child: SvgPicture.asset(
                                      'assets/images/app_logo.svg',
                                      width: logoSize,
                                      height: logoSize,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 32 + titleDy * 0.15),
                        Opacity(
                          opacity: titleOpacity,
                          child: Transform.translate(
                            offset: Offset(0, titleDy),
                            child: ShimmerTitle(
                              controller: _shimmer,
                              opacity: titleOpacity,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 52,
                    child: Opacity(
                      opacity: titleOpacity,
                      child: LoadingBar(progress: (_ripple.value + _pulse.value * 0.15) % 1.0),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  List<Widget> _backgroundOrbs(Size size) {
    return [
      FloatingOrb(
        top: size.height * 0.06,
        left: -size.width * 0.14,
        size: size.width * 0.58,
        opacity: 0.11,
        duration: const Duration(seconds: 8),
      ),
      FloatingOrb(
        bottom: size.height * 0.12,
        right: -size.width * 0.2,
        size: size.width * 0.66,
        opacity: 0.09,
        duration: const Duration(seconds: 10),
        reverse: true,
      ),
      FloatingOrb(
        top: size.height * 0.38,
        right: size.width * 0.02,
        size: size.width * 0.24,
        opacity: 0.13,
        duration: const Duration(seconds: 6),
      ),
    ];
  }
}
