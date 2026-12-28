import 'package:flutter/material.dart';

import '../../../app/theme.dart';

class LoginErrorBanner extends StatelessWidget {
  final String message;

  const LoginErrorBanner({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: error.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: error.withValues(alpha: .25)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: error, size: 20),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: error, fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class GradientAuthButton extends StatelessWidget {
  final bool loading;
  final String label;
  final VoidCallback? onPressed;

  const GradientAuthButton({
    super.key,
    required this.loading,
    required this.label,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: disabled ? null : AppGradients.hero,
        color: disabled ? Theme.of(context).colorScheme.onSurface.withValues(alpha: .12) : null,
        borderRadius: BorderRadius.circular(AppRadius.md),
        boxShadow: disabled ? null : AppShadows.medium(AppColors.primary),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: SizedBox(
            height: 52,
            child: Center(
              child: loading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                    )
                  : Text(
                      label,
                      style: TextStyle(
                        color: disabled
                            ? Theme.of(context).colorScheme.onSurface.withValues(alpha: .45)
                            : Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
