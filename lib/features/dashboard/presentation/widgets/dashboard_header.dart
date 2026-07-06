import 'package:flutter/material.dart';
import 'package:studyflow_ai/core/theme/app_spacing.dart';

/// Presents the personalized greeting and daily goal progress.
class DashboardHeader extends StatelessWidget {
  /// Creates the dashboard header.
  const DashboardHeader({
    required this.displayName,
    required this.completedMinutes,
    required this.goalMinutes,
    this.currentTime,
    super.key,
  });

  /// Signed-in student's display name.
  final String displayName;

  /// Focused minutes completed today.
  final int completedMinutes;

  /// Daily study goal in minutes.
  final int goalMinutes;

  /// Optional clock value used for deterministic previews and tests.
  final DateTime? currentTime;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final progress = (completedMinutes / goalMinutes).clamp(0.0, 1.0);
    final greetingText = greetingForHour((currentTime ?? DateTime.now()).hour);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: [
            scheme.primary,
            Color.lerp(scheme.primary, scheme.tertiary, 0.65)!,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.2),
            blurRadius: 32,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final narrow = constraints.maxWidth < 560;
          final greeting = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$greetingText, ${_firstName(displayName)}',
                style: Theme.of(
                  context,
                ).textTheme.headlineMedium?.copyWith(color: scheme.onPrimary),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'A little focused progress today will make tomorrow easier.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: scheme.onPrimary.withValues(alpha: 0.82),
                ),
              ),
            ],
          );
          final goal = _GoalProgress(
            completedMinutes: completedMinutes,
            goalMinutes: goalMinutes,
            progress: progress,
          );

          if (narrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                greeting,
                const SizedBox(height: AppSpacing.xl),
                goal,
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: greeting),
              const SizedBox(width: AppSpacing.xl),
              goal,
            ],
          );
        },
      ),
    );
  }

  String _firstName(String name) {
    final normalized = name.trim();
    return normalized.isEmpty ? 'Student' : normalized.split(' ').first;
  }

  /// Returns a greeting that matches the device's local hour.
  static String greetingForHour(int hour) {
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }
}

class _GoalProgress extends StatelessWidget {
  const _GoalProgress({
    required this.completedMinutes,
    required this.goalMinutes,
    required this.progress,
  });

  final int completedMinutes;
  final int goalMinutes;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    return Semantics(
      label: '$completedMinutes of $goalMinutes study minutes complete',
      child: SizedBox.square(
        dimension: 112,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.square(
              dimension: 104,
              child: CircularProgressIndicator(
                value: progress,
                strokeWidth: 9,
                color: onPrimary,
                backgroundColor: onPrimary.withValues(alpha: 0.2),
                strokeCap: StrokeCap.round,
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$completedMinutes',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: onPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'of $goalMinutes min',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: onPrimary.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
