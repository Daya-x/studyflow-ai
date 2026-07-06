import 'package:flutter/material.dart';
import 'package:studyflow_ai/core/responsive/window_size_class.dart';
import 'package:studyflow_ai/core/theme/app_spacing.dart';
import 'package:studyflow_ai/core/widgets/deeplink_branding.dart';

/// Provides the shared responsive composition for authentication screens.
class AuthPageFrame extends StatelessWidget {
  /// Creates the authentication page frame.
  const AuthPageFrame({required this.form, super.key});

  /// Sign-in or registration card.
  final Widget form;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final expanded =
        WindowSizeClass.fromWidth(size.width) == WindowSizeClass.expanded;

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: _AuthBackground()),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (expanded)
                        Row(
                          children: [
                            const Expanded(child: _BrandStory()),
                            const SizedBox(width: 72),
                            SizedBox(width: 440, child: form),
                          ],
                        )
                      else
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 440),
                          child: Column(
                            children: [
                              const _CompactBrand(),
                              const SizedBox(height: AppSpacing.xl),
                              form,
                            ],
                          ),
                        ),
                      const SizedBox(height: AppSpacing.xl),
                      const PoweredByDeepLink(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthBackground extends StatelessWidget {
  const _AuthBackground();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(-0.75, -0.75),
          radius: 1.35,
          colors: [
            colors.primary.withValues(alpha: 0.22),
            Theme.of(context).scaffoldBackgroundColor,
          ],
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({this.size = 48});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        borderRadius: BorderRadius.circular(size * 0.3),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Icon(
        Icons.auto_awesome_rounded,
        color: Theme.of(context).colorScheme.onPrimary,
        size: size * 0.5,
      ),
    );
  }
}

class _CompactBrand extends StatelessWidget {
  const _CompactBrand();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const _BrandMark(size: 42),
        const SizedBox(width: 12),
        Text('StudyFlow AI', style: Theme.of(context).textTheme.titleLarge),
      ],
    );
  }
}

class _BrandStory extends StatelessWidget {
  const _BrandStory();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const _BrandMark(size: 58),
          const SizedBox(height: AppSpacing.xxl),
          Text(
            'Study smarter.\nMove with purpose.',
            style: textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -1.8,
              height: 1.08,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'StudyFlow turns deadlines, confidence, difficulty, and learning '
            'dependencies into a plan you can actually follow.',
            style: textTheme.bodyLarge?.copyWith(color: muted, height: 1.6),
          ),
          const SizedBox(height: AppSpacing.xxl),
          const _FeatureLine(
            icon: Icons.bolt_rounded,
            text: 'Algorithm-powered task recommendations',
          ),
          const SizedBox(height: AppSpacing.lg),
          const _FeatureLine(
            icon: Icons.route_rounded,
            text: 'Clear prerequisite learning paths',
          ),
          const SizedBox(height: AppSpacing.lg),
          const _FeatureLine(
            icon: Icons.insights_rounded,
            text: 'Progress signals that keep you moving',
          ),
        ],
      ),
    );
  }
}

class _FeatureLine extends StatelessWidget {
  const _FeatureLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.titleMedium),
        ),
      ],
    );
  }
}
