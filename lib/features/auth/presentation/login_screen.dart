import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../app/i18n/l10n.dart';
import '../../../app/theme.dart';
import '../../../shared/auth_scaffold.dart';
import '../../../shared/cards.dart';
import '../../../shared/formatters.dart';
import '../../demo/demo_widgets.dart';
import 'auth_cubit.dart';
import 'auth_widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginState();
}

class _LoginState extends State<LoginScreen> {
  final e = TextEditingController();
  final p = TextEditingController();
  bool _loginAttempt = false;
  bool _hidePassword = true;

  @override
  void dispose() {
    e.dispose();
    p.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AuthScaffold(
        child: BlocConsumer<AuthCubit, AuthState>(
          listenWhen: (prev, s) => _loginAttempt && prev.loading && !s.loading && s.error != null,
          listener: (c, s) {
            ScaffoldMessenger.of(c).showSnackBar(
              SnackBar(content: Text(mapError(s.error!, L10n.of(c)))),
            );
          },
          builder: (c, s) {
            final theme = Theme.of(c);
            final muted = theme.colorScheme.onSurface.withValues(alpha: .65);

            return AnimationLimiter(
              child: ListView(
                padding:
                    const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, AppSpacing.xl),
                children: AnimationConfiguration.toStaggeredList(
                  duration: const Duration(milliseconds: 420),
                  childAnimationBuilder: (widget) => SlideAnimation(
                    verticalOffset: 28,
                    child: FadeInAnimation(child: widget),
                  ),
                  children: [
                    const _LoginLogo(),
                    const SizedBox(height: AppSpacing.lg),
                    const _LoginHero(),
                    const SizedBox(height: AppSpacing.xl),
                    GlassCard(
                      padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg, AppSpacing.xl, AppSpacing.lg, AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            c.tr('auth.loginTitle'),
                            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            c.tr('auth.loginSubtitle'),
                            style: theme.textTheme.bodySmall?.copyWith(color: muted),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          TextField(
                            controller: e,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              prefixIcon: const Icon(Icons.mail_outline_rounded),
                              labelText: c.tr('auth.email'),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          TextField(
                            controller: p,
                            obscureText: _hidePassword,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _submit(c, s),
                            decoration: InputDecoration(
                              prefixIcon: const Icon(Icons.lock_outline_rounded),
                              labelText: c.tr('auth.password'),
                              hintText: c.tr('auth.passwordHint'),
                              suffixIcon: IconButton(
                                onPressed: () => setState(() => _hidePassword = !_hidePassword),
                                icon: Icon(_hidePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined),
                              ),
                            ),
                          ),
                          if (_loginAttempt && s.error != null && !s.loading) ...[
                            const SizedBox(height: AppSpacing.sm),
                            LoginErrorBanner(message: mapError(s.error!, L10n.of(c))),
                          ],
                          const SizedBox(height: AppSpacing.xs),
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: TextButton(
                              onPressed: () => c.push('/forgot'),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                                visualDensity: VisualDensity.compact,
                              ),
                              child: Text(c.tr('auth.forgotPassword')),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          GradientAuthButton(
                            loading: s.loading,
                            label: s.loading ? c.tr('auth.loggingIn') : c.tr('auth.login'),
                            onPressed: s.loading ? null : () => _submit(c, s),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Row(
                            children: [
                              Expanded(child: Divider(color: muted.withValues(alpha: .35))),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                                child: Text(
                                  c.tr('auth.orContinue'),
                                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                                ),
                              ),
                              Expanded(child: Divider(color: muted.withValues(alpha: .35))),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          OutlinedButton.icon(
                            onPressed: () => c.go('/register'),
                            icon: const Icon(Icons.person_add_outlined, size: 20),
                            label: Text(c.tr('auth.register')),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              side: BorderSide(color: theme.colorScheme.primary.withValues(alpha: .45)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const DemoLoginPanel(),
                    const AuthPreferencesBar(),
                  ],
                ),
              ),
            );
          },
        ),
      );

  void _submit(BuildContext c, AuthState s) {
    if (s.loading) return;
    setState(() => _loginAttempt = true);
    c.read<AuthCubit>().login(e.text, p.text);
  }
}

class _LoginLogo extends StatelessWidget {
  const _LoginLogo();

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.primary.withValues(alpha: dark ? .28 : .18),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              gradient: AppGradients.hero,
              borderRadius: BorderRadius.circular(26),
              boxShadow: AppShadows.elevated(AppColors.primary),
            ),
            padding: const EdgeInsets.all(20),
            child: SvgPicture.asset('assets/images/app_logo.svg'),
          ),
        ],
      ),
    );
  }
}

class _LoginHero extends StatelessWidget {
  const _LoginHero();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        Text(
          context.tr('auth.welcomeBack'),
          style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          context.tr('auth.heroSubtitle'),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: .7),
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
