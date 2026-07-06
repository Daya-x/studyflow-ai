import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studyflow_ai/core/theme/app_spacing.dart';
import 'package:studyflow_ai/features/authentication/domain/entities/authenticated_user.dart';
import 'package:studyflow_ai/features/authentication/domain/repositories/account_repository.dart';

/// Displays a clear error returned by account authentication.
class AuthErrorBanner extends StatelessWidget {
  /// Creates an authentication error banner.
  const AuthErrorBanner({required this.auth, super.key});

  /// Current authentication state.
  final AsyncValue<AuthenticatedUser?> auth;

  @override
  Widget build(BuildContext context) {
    return auth.when(
      data: (_) => const SizedBox.shrink(),
      loading: () => const SizedBox.shrink(),
      error: (error, stackTrace) {
        final message = error is AuthFailure
            ? error.message
            : 'Authentication failed. Please try again.';
        final scheme = Theme.of(context).colorScheme;
        return Container(
          key: const Key('authErrorBanner'),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: scheme.errorContainer,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(Icons.error_outline_rounded, color: scheme.onErrorContainer),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(color: scheme.onErrorContainer),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
