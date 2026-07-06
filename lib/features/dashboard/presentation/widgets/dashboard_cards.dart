import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:studyflow_ai/app/router/app_routes.dart';
import 'package:studyflow_ai/core/theme/app_spacing.dart';
import 'package:studyflow_ai/features/dashboard/application/dashboard_state.dart';
import 'package:studyflow_ai/features/recommendations/domain/entities/study_recommendation.dart';

/// Presents the live rule-based study recommendation.
class FocusRecommendationCard extends StatelessWidget {
  /// Creates a recommendation card.
  const FocusRecommendationCard({required this.recommendation, super.key});

  /// Current engine result, or null when no eligible task exists.
  final StudyRecommendation? recommendation;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.secondaryContainer.withValues(alpha: 0.55),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.auto_awesome_rounded, color: scheme.secondary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'STUDYFLOW INTELLIGENCE',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: scheme.secondary,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            if (recommendation == null) ...[
              Text(
                'No eligible task yet',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Add a pending task or complete its topic prerequisites to '
                'receive an explainable recommendation.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              OutlinedButton.icon(
                onPressed: () => context.go(AppRoutes.tasks),
                icon: const Icon(Icons.add_task_rounded),
                label: const Text('Open tasks'),
              ),
            ] else ...[
              Text(
                recommendation!.title,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                '${recommendation!.subjectName} • '
                '${recommendation!.recommendedMinutes} min • '
                'score ${recommendation!.priorityScore.toStringAsFixed(1)}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              for (final reason in recommendation!.reasons.take(3))
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        size: 17,
                        color: scheme.secondary,
                      ),
                      const SizedBox(width: 7),
                      Expanded(child: Text(reason)),
                    ],
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              FilledButton.icon(
                onPressed: () => context.go(AppRoutes.timer),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Start recommended session'),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                _confidenceLabel(recommendation!),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _confidenceLabel(StudyRecommendation value) {
    final blocked = value.blockedCandidateCount == 0
        ? ''
        : ' • ${value.blockedCandidateCount} blocked';
    return '${value.confidence.name} evidence confidence$blocked';
  }
}

/// Displays today's read-only plan.
class TodayPlanCard extends StatelessWidget {
  /// Creates today's plan card.
  const TodayPlanCard({required this.items, super.key});

  /// Ordered preview plan items.
  final List<DashboardPlanItem> items;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CardHeading(
              title: "Today's plan",
              actionLabel: 'View tasks',
              onAction: () => context.go(AppRoutes.tasks),
            ),
            const SizedBox(height: AppSpacing.md),
            if (items.isEmpty)
              _EmptyDashboardSection(
                icon: Icons.playlist_add_check_rounded,
                title: 'No plan yet',
                message:
                    'Add a task with a deadline and StudyFlow will build this '
                    'list from your real priorities.',
                actionLabel: 'Add tasks',
                onAction: () => context.go(AppRoutes.tasks),
              )
            else
              for (var index = 0; index < items.length; index++) ...[
                _PlanRow(item: items[index]),
                if (index != items.length - 1) const Divider(height: 1),
              ],
          ],
        ),
      ),
    );
  }
}

class _PlanRow extends StatelessWidget {
  const _PlanRow({required this.item});

  final DashboardPlanItem item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        children: [
          Icon(
            item.completed
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: item.completed ? scheme.primary : scheme.outline,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    decoration: item.completed
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${item.subject} • ${item.durationMinutes} min',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(item.timeLabel, style: Theme.of(context).textTheme.labelMedium),
        ],
      ),
    );
  }
}

/// Summarizes completion across active subjects.
class SubjectProgressCard extends StatelessWidget {
  /// Creates the subject progress card.
  const SubjectProgressCard({required this.subjects, super.key});

  /// Preview subject progress entries.
  final List<SubjectProgressItem> subjects;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CardHeading(
              title: 'Subject progress',
              actionLabel: 'View all',
              onAction: () => context.go(AppRoutes.subjects),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (subjects.isEmpty)
              _EmptyDashboardSection(
                icon: Icons.auto_stories_outlined,
                title: 'No subjects yet',
                message:
                    'Create subjects first, then task completion will turn '
                    'into visible progress here.',
                actionLabel: 'Add subject',
                onAction: () => context.go(AppRoutes.subjects),
              )
            else
              for (final subject in subjects) ...[
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        subject.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    Text(
                      '${(subject.progress * 100).round()}%',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                LinearProgressIndicator(
                  value: subject.progress,
                  minHeight: 7,
                  borderRadius: BorderRadius.circular(8),
                  color: subject.progress == 0
                      ? scheme.outline
                      : scheme.primary,
                  backgroundColor: scheme.surfaceContainerHighest,
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
          ],
        ),
      ),
    );
  }
}

/// Provides direct navigation to common study actions.
class QuickActionsCard extends StatelessWidget {
  /// Creates the quick actions card.
  const QuickActionsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Quick actions',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                _ActionChip(
                  label: 'Add task',
                  icon: Icons.add_task_rounded,
                  onTap: () => context.go(AppRoutes.tasks),
                ),
                _ActionChip(
                  label: 'Start timer',
                  icon: Icons.timer_rounded,
                  onTap: () => context.go(AppRoutes.timer),
                ),
                _ActionChip(
                  label: 'Calendar',
                  icon: Icons.calendar_month_rounded,
                  onTap: () => context.go(AppRoutes.calendar),
                ),
                _ActionChip(
                  label: 'Learning path',
                  icon: Icons.route_rounded,
                  onTap: () => context.go(AppRoutes.learningPath),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyDashboardSection extends StatelessWidget {
  const _EmptyDashboardSection({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: scheme.primary),
          const SizedBox(height: AppSpacing.md),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
      onPressed: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
    );
  }
}

class _CardHeading extends StatelessWidget {
  const _CardHeading({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        TextButton(onPressed: onAction, child: Text(actionLabel)),
      ],
    );
  }
}
