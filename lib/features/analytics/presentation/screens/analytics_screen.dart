import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studyflow_ai/core/theme/app_spacing.dart';
import 'package:studyflow_ai/core/theme/theme_controller.dart';
import 'package:studyflow_ai/features/analytics/application/analytics_provider.dart';
import 'package:studyflow_ai/features/analytics/presentation/widgets/analytics_charts.dart';
import 'package:studyflow_ai/features/authentication/application/auth_controller.dart';

/// Responsive analytics workspace backed by persisted application data.
class AnalyticsScreen extends ConsumerWidget {
  /// Creates the analytics screen.
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analytics = ref.watch(analyticsProvider);
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            floating: true,
            backgroundColor: Colors.transparent,
            title: const Text('Analytics'),
            actions: [
              IconButton(
                tooltip: 'Toggle theme',
                onPressed: ref.read(themeModeProvider.notifier).toggle,
                icon: Icon(
                  Theme.of(context).brightness == Brightness.dark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                ),
              ),
              IconButton(
                tooltip: 'Sign out',
                onPressed: ref.read(authControllerProvider.notifier).signOut,
                icon: const Icon(Icons.logout_rounded),
              ),
              const SizedBox(width: AppSpacing.sm),
            ],
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.sm,
              AppSpacing.xl,
              AppSpacing.xxl,
            ),
            sliver: SliverToBoxAdapter(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppSpacing.maxContentWidth,
                  ),
                  child: analytics == null
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(56),
                            child: CircularProgressIndicator(),
                          ),
                        )
                      : _AnalyticsContent(analytics: analytics),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AnalyticsContent extends StatelessWidget {
  const _AnalyticsContent({required this.analytics});

  final AnalyticsSnapshot analytics;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Progress intelligence',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Live statistics from persisted subjects, topics, and tasks.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        _MetricGrid(analytics: analytics),
        const SizedBox(height: AppSpacing.xl),
        LayoutBuilder(
          builder: (context, constraints) {
            final completion = SubjectCompletionChart(
              subjects: analytics.subjects,
            );
            final deadlines = DeadlineForecastChart(
              load: analytics.deadlineLoad,
            );
            if (constraints.maxWidth < 820) {
              return Column(
                children: [
                  completion,
                  const SizedBox(height: AppSpacing.xl),
                  deadlines,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: completion),
                const SizedBox(width: AppSpacing.xl),
                Expanded(child: deadlines),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.xl),
        LayoutBuilder(
          builder: (context, constraints) {
            final distribution = PriorityDistributionChart(
              urgent: analytics.priorityUrgent,
              medium: analytics.priorityMedium,
              later: analytics.priorityLater,
            );
            final insights = _InsightsCard(insights: analytics.insights);
            if (constraints.maxWidth < 760) {
              return Column(
                children: [
                  distribution,
                  const SizedBox(height: AppSpacing.xl),
                  insights,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 4, child: distribution),
                const SizedBox(width: AppSpacing.xl),
                Expanded(flex: 5, child: insights),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(
          'Completed-study minutes are estimated from completed tasks. '
          'Recorded session duration will replace this proxy when study '
          'sessions are implemented.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.analytics});

  final AnalyticsSnapshot analytics;

  @override
  Widget build(BuildContext context) {
    final metrics = [
      (
        icon: Icons.task_alt_rounded,
        value: '${(analytics.completionRate * 100).round()}%',
        label: 'Task completion',
      ),
      (
        icon: Icons.timer_rounded,
        value: '${analytics.completedMinutes}m',
        label: 'Completed estimate',
      ),
      (
        icon: Icons.event_busy_rounded,
        value: '${analytics.dueSoonTasks}',
        label: 'Due in 7 days',
      ),
      (
        icon: Icons.psychology_rounded,
        value: '${analytics.averageTopicConfidence.round()}%',
        label: 'Topic confidence',
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth < 600
            ? (constraints.maxWidth - AppSpacing.md) / 2
            : (constraints.maxWidth - AppSpacing.md * 3) / 4;
        return Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            for (final metric in metrics)
              SizedBox(
                width: width,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          metric.icon,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          metric.value,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          metric.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _InsightsCard extends StatelessWidget {
  const _InsightsCard({required this.insights});

  final List<String> insights;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'Generated insights',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            for (final insight in insights)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.arrow_right_rounded),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: Text(insight)),
                  ],
                ),
              ),
            const Divider(height: 28),
            Text(
              'Aggregation uses the custom hash map. Subject ranking uses '
              'stable Merge Sort: O(n log n).',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
