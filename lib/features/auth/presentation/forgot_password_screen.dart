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
import 'password_reset_cubit.dart';

/// Forgot password: email → recovery code → new password, all in-app.
///
/// Uses Supabase's recovery OTP rather than the emailed link, so the flow needs
/// no deep-link/URL-scheme setup. [AuthRepository.confirmPasswordReset] also accepts a
/// pasted reset link, which keeps this working with the default email template.
class ForgotScreen extends StatelessWidget {
  const ForgotScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (c) => PasswordResetCubit(c.read()),
        child: const _ForgotView(),
      );
}

class _ForgotView extends StatefulWidget {
  const _ForgotView();

  @override
  State<_ForgotView> createState() => _ForgotViewState();
}

class _ForgotViewState extends State<_ForgotView> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _hidePassword = true;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _sendCode() {
    FocusScope.of(context).unfocus();
    if (!_email.text.contains('@')) {
      showAppSnack(context, context.tr('auth.errorEmailInvalid'), type: AppSnackType.error);
      return;
    }
    context.read<PasswordResetCubit>().sendCode(_email.text);
  }

  void _confirmReset() {
    FocusScope.of(context).unfocus();
    if (_code.text.trim().isEmpty) {
      showAppSnack(context, context.tr('auth.errorCodeRequired'), type: AppSnackType.error);
      return;
    }
    if (_password.text.length < 8) {
      showAppSnack(context, context.tr('auth.errorPasswordShort'), type: AppSnackType.error);
      return;
    }
    if (_password.text != _confirm.text) {
      showAppSnack(context, context.tr('auth.errorPasswordMismatch'), type: AppSnackType.error);
      return;
    }
    context.read<PasswordResetCubit>().confirm(code: _code.text, newPassword: _password.text);
  }

  Future<void> _resend(BuildContext c) async {
    final ok = await c.read<PasswordResetCubit>().resendCode();
    if (ok && mounted) showAppSnack(context, context.tr('auth.codeSent'), type: AppSnackType.success);
  }

  void _back(BuildContext c) {
    final cubit = c.read<PasswordResetCubit>();
    if (cubit.state.step == ResetStep.enterCode) {
      _code.clear();
      _password.clear();
      _confirm.clear();
      cubit.backToEmail();
      return;
    }
    if (c.canPop()) {
      c.pop();
    } else {
      c.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) => AuthScaffold(
        child: BlocConsumer<PasswordResetCubit, PasswordResetState>(
          listener: (c, s) {
            if (s.error != null) {
              showAppSnack(c, mapError(s.error!, L10n.of(c)), type: AppSnackType.error);
            }
            if (s.step == ResetStep.enterCode && s.error == null && !s.loading) {
              showAppSnack(c, c.tr('auth.codeSent'), type: AppSnackType.success);
            }
            if (s.step == ResetStep.done) {
              showAppSnack(c, c.tr('auth.passwordResetSuccess'), type: AppSnackType.success);
              // verifyOTP opened a session; loading the profile lets the router
              // land the user on their home screen.
              c.read<AuthCubit>().refreshSession();
            }
          },
          listenWhen: (prev, s) => prev.step != s.step || (prev.error != s.error && s.error != null),
          builder: (c, s) {
            final theme = Theme.of(c);
            final muted = theme.colorScheme.onSurface.withValues(alpha: .65);
            final codeStep = s.step == ResetStep.enterCode;
            final doneStep = s.step == ResetStep.done;

            return Scaffold(
              backgroundColor: Colors.transparent,
              appBar: AppBar(
                automaticallyImplyLeading: false,
                leading: doneStep ? null : BackButton(onPressed: () => _back(c)),
                title: Text(c.tr('auth.forgotTitle')),
              ),
              body: ListView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                children: [
                  Icon(
                    doneStep
                        ? Icons.check_circle_outline_rounded
                        : codeStep
                            ? Icons.mark_email_read_outlined
                            : Icons.lock_reset_rounded,
                    size: 56,
                    color: doneStep ? AppColors.success : theme.colorScheme.primary,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    c.tr(doneStep
                        ? 'auth.passwordResetSuccess'
                        : codeStep
                            ? 'auth.enterCodeTitle'
                            : 'auth.forgotSubtitle'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                  ),
                  if (codeStep && s.email != null) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      s.email!,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  GlassCard(
                    child: doneStep
                        ? _doneCard(c)
                        : codeStep
                            ? _codeForm(c, s)
                            : _emailForm(c, s),
                  ),
                  if (!doneStep) const AuthPreferencesBar(),
                ],
              ),
            );
          },
        ),
      );

  Widget _emailForm(BuildContext c, PasswordResetState s) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _sendCode(),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.mail_outline),
              labelText: c.tr('auth.email'),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          GradientAuthButton(
            loading: s.loading,
            label: c.tr('auth.sendReset'),
            onPressed: s.loading ? null : _sendCode,
          ),
        ],
      );

  /// The password is already changed here. The session opened by verifyOTP is
  /// valid, so this only waits for the profile load that lets the router move on
  /// — and offers a retry when that load times out instead of silently falling
  /// back to the email form.
  Widget _doneCard(BuildContext c) => BlocBuilder<AuthCubit, AuthState>(
        builder: (c, auth) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (auth.loading)
              Column(
                children: [
                  const SizedBox(
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    c.tr('auth.signingIn'),
                    textAlign: TextAlign.center,
                    style: Theme.of(c).textTheme.bodySmall,
                  ),
                ],
              )
            else
              GradientAuthButton(
                loading: false,
                label: c.tr('auth.continueToApp'),
                onPressed: () => c.read<AuthCubit>().refreshSession(),
              ),
            const SizedBox(height: AppSpacing.xs),
            TextButton(
              onPressed: () async {
                await c.read<AuthCubit>().logout();
                if (c.mounted) c.go('/login');
              },
              child: Text(c.tr('auth.backToLogin')),
            ),
          ],
        ),
      );

  Widget _codeForm(BuildContext c, PasswordResetState s) {
    final theme = Theme.of(c);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _code,
          // Numeric pad for the emailed code, but still a text field so a pasted
          // reset link works as a fallback.
          keyboardType: const TextInputType.numberWithOptions(signed: false, decimal: false),
          textInputAction: TextInputAction.next,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.pin_outlined),
            labelText: c.tr('auth.resetCode'),
            helperText: c.tr('auth.resetCodeHint'),
            helperMaxLines: 3,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: _password,
          obscureText: _hidePassword,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.lock_outline),
            labelText: c.tr('profile.newPassword'),
            hintText: c.tr('auth.passwordHint'),
            suffixIcon: IconButton(
              onPressed: () => setState(() => _hidePassword = !_hidePassword),
              icon: Icon(_hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: _confirm,
          obscureText: _hidePassword,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _confirmReset(),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.verified_user_outlined),
            labelText: c.tr('auth.confirmPassword'),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        GradientAuthButton(
          loading: s.loading,
          label: c.tr('auth.setNewPassword'),
          onPressed: s.loading ? null : _confirmReset,
        ),
        const SizedBox(height: AppSpacing.xs),
        TextButton(
          onPressed: s.loading ? null : () => _resend(c),
          child: Text(
            c.tr('auth.resendCode'),
            style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
