import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/i18n/l10n.dart';
import '../../../app/theme.dart';
import '../../../shared/auth_scaffold.dart';
import '../../../shared/cards.dart';
import '../../../shared/formatters.dart';
import '../../../shared/widgets.dart';
import 'auth_cubit.dart';
import 'auth_widgets.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterState();
}

class _RegisterState extends State<RegisterScreen> {
  final n = TextEditingController();
  final ph = TextEditingController();
  final e = TextEditingController();
  final p = TextEditingController();
  final cp = TextEditingController();
  bool _hidePassword = true;
  bool _hideConfirmPassword = true;
  bool _registerAttempt = false;

  @override
  void dispose() {
    n.dispose();
    ph.dispose();
    e.dispose();
    p.dispose();
    cp.dispose();
    super.dispose();
  }

  void _submit(BuildContext c, AuthState s) {
    if (s.loading) return;

    FocusScope.of(c).unfocus();

    if (n.text.trim().length < 2) {
      showAppSnack(c, c.tr('auth.errorNameShort'), type: AppSnackType.error);
      return;
    }
    if (!e.text.contains('@')) {
      showAppSnack(c, c.tr('auth.errorEmailInvalid'), type: AppSnackType.error);
      return;
    }
    if (ph.text.trim().isEmpty) {
      showAppSnack(c, c.tr('auth.validateData'), type: AppSnackType.error);
      return;
    }
    if (p.text.length < 8) {
      showAppSnack(c, c.tr('auth.errorPasswordShort'), type: AppSnackType.error);
      return;
    }
    if (p.text != cp.text) {
      showAppSnack(c, c.tr('auth.errorPasswordMismatch'), type: AppSnackType.error);
      return;
    }

    setState(() => _registerAttempt = true);
    c.read<AuthCubit>().register(n.text, ph.text, e.text, p.text);
  }

  @override
  Widget build(BuildContext context) => AuthScaffold(
        child: BlocConsumer<AuthCubit, AuthState>(
          listenWhen: (prev, s) => _registerAttempt && prev.loading && !s.loading && s.error != null,
          listener: (c, s) {
            ScaffoldMessenger.of(c).showSnackBar(
              SnackBar(content: Text(mapError(s.error!, L10n.of(c)))),
            );
          },
          builder: (c, s) {
            final theme = Theme.of(c);

            return Scaffold(
              backgroundColor: Colors.transparent,
              appBar: AppBar(
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => context.go('/login'),
                ),
                title: Text(context.tr('auth.register')),
              ),
              body: ListView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                children: [
                  Text(
                    context.tr('passenger.travelWithComfort'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: .7),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: n,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.person_outline),
                            labelText: context.tr('auth.fullName'),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        TextField(
                          controller: ph,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.phone_outlined),
                            labelText: context.tr('auth.phone'),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        TextField(
                          controller: e,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.mail_outline),
                            labelText: context.tr('auth.email'),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        TextField(
                          controller: p,
                          obscureText: _hidePassword,
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.lock_outline),
                            labelText: context.tr('auth.password'),
                            hintText: context.tr('auth.passwordHint'),
                            suffixIcon: IconButton(
                              onPressed: () => setState(() => _hidePassword = !_hidePassword),
                              icon: Icon(_hidePassword ? Icons.visibility : Icons.visibility_off),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        TextField(
                          controller: cp,
                          obscureText: _hideConfirmPassword,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _submit(c, s),
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.verified_user_outlined),
                            labelText: context.tr('auth.confirmPassword'),
                            suffixIcon: IconButton(
                              onPressed: () => setState(() => _hideConfirmPassword = !_hideConfirmPassword),
                              icon: Icon(_hideConfirmPassword ? Icons.visibility : Icons.visibility_off),
                            ),
                          ),
                        ),
                        if (_registerAttempt && s.error != null && !s.loading) ...[
                          const SizedBox(height: AppSpacing.sm),
                          LoginErrorBanner(message: mapError(s.error!, L10n.of(c))),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        GradientAuthButton(
                          loading: s.loading,
                          label: context.tr('auth.register'),
                          onPressed: s.loading ? null : () => _submit(c, s),
                        ),
                      ],
                    ),
                  ),
                  const AuthPreferencesBar(),
                ],
              ),
            );
          },
        ),
      );
}
