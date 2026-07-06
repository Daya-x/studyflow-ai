import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studyflow_ai/core/theme/app_spacing.dart';
import 'package:studyflow_ai/core/theme/theme_controller.dart';
import 'package:studyflow_ai/features/authentication/application/auth_controller.dart';
import 'package:studyflow_ai/features/focus/application/focus_timer_controller.dart';
import 'package:studyflow_ai/features/tasks/application/task_manager_controller.dart';

/// Calm, responsive focus and break countdown workspace.
class FocusTimerScreen extends ConsumerWidget {
  /// Creates the focus timer screen.
  const FocusTimerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timer = ref.watch(focusTimerControllerProvider);
    final controller = ref.read(focusTimerControllerProvider.notifier);
    final taskState = ref.watch(taskManagerControllerProvider).value;
    final recommended = taskState?.recommendedTask;
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            floating: true,
            backgroundColor: Colors.transparent,
            title: const Text('Focus'),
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
                  constraints: const BoxConstraints(maxWidth: 920),
                  child: Column(
                    children: [
                      SegmentedButton<FocusTimerMode>(
                        segments: const [
                          ButtonSegment(
                            value: FocusTimerMode.focus,
                            label: Text('Focus'),
                            icon: Icon(Icons.psychology_outlined),
                          ),
                          ButtonSegment(
                            value: FocusTimerMode.shortBreak,
                            label: Text('Short break'),
                            icon: Icon(Icons.coffee_outlined),
                          ),
                        ],
                        selected: {timer.mode},
                        onSelectionChanged: (selection) =>
                            controller.selectMode(selection.single),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.xxl),
                          child: Column(
                            children: [
                              Semantics(
                                label:
                                    '${_modeLabel(timer.mode)} timer, '
                                    '${_timeLabel(timer.remainingSeconds)} '
                                    'remaining',
                                liveRegion: timer.remainingSeconds == 0,
                                child: SizedBox.square(
                                  dimension: 260,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      SizedBox.expand(
                                        child: CircularProgressIndicator(
                                          value: timer.progress,
                                          strokeWidth: 14,
                                          strokeCap: StrokeCap.round,
                                          backgroundColor: Theme.of(
                                            context,
                                          ).colorScheme.surfaceContainerHighest,
                                        ),
                                      ),
                                      Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            _timeLabel(timer.remainingSeconds),
                                            key: const Key('timerDisplay'),
                                            style: Theme.of(context)
                                                .textTheme
                                                .displayLarge
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w800,
                                                  fontFeatures: const [
                                                    FontFeature.tabularFigures(),
                                                  ],
                                                ),
                                          ),
                                          const SizedBox(height: AppSpacing.sm),
                                          Text(
                                            _statusLabel(timer.status),
                                            style: Theme.of(
                                              context,
                                            ).textTheme.titleMedium,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xl),
                              Wrap(
                                alignment: WrapAlignment.center,
                                spacing: AppSpacing.md,
                                runSpacing: AppSpacing.md,
                                children: [
                                  FilledButton.icon(
                                    key: const Key('timerPrimaryButton'),
                                    onPressed:
                                        timer.status == FocusTimerStatus.running
                                        ? controller.pause
                                        : controller.start,
                                    icon: Icon(
                                      timer.status == FocusTimerStatus.running
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                    ),
                                    label: Text(
                                      timer.status == FocusTimerStatus.running
                                          ? 'Pause'
                                          : timer.status ==
                                                FocusTimerStatus.paused
                                          ? 'Resume'
                                          : 'Start',
                                    ),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: controller.reset,
                                    icon: const Icon(Icons.refresh_rounded),
                                    label: const Text('Reset'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final cards = [
                            _InfoCard(
                              icon: Icons.local_fire_department_outlined,
                              title: '${timer.completedToday}',
                              subtitle: 'Focus sessions today',
                            ),
                            _InfoCard(
                              icon: Icons.auto_awesome_outlined,
                              title: recommended?.title ?? 'You choose',
                              subtitle: recommended == null
                                  ? 'Add a task for a smart suggestion'
                                  : 'Recommended next task',
                            ),
                          ];
                          if (constraints.maxWidth < 620) {
                            return Column(
                              children: [
                                for (final card in cards) ...[
                                  card,
                                  const SizedBox(height: AppSpacing.lg),
                                ],
                              ],
                            );
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final card in cards)
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.sm,
                                    ),
                                    child: card,
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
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

  static String _timeLabel(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  static String _modeLabel(FocusTimerMode mode) =>
      mode == FocusTimerMode.focus ? 'Focus' : 'Short break';

  static String _statusLabel(FocusTimerStatus status) => switch (status) {
    FocusTimerStatus.idle => 'Ready when you are',
    FocusTimerStatus.running => 'Stay with it',
    FocusTimerStatus.paused => 'Paused',
    FocusTimerStatus.completed => 'Session complete',
  };
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Row(
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
