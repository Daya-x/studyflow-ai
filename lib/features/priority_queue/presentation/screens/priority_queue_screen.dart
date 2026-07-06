import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studyflow_ai/core/theme/app_spacing.dart';
import 'package:studyflow_ai/core/theme/theme_controller.dart';
import 'package:studyflow_ai/features/authentication/application/auth_controller.dart';
import 'package:studyflow_ai/features/priority_queue/application/priority_queue_controller.dart';
import 'package:studyflow_ai/features/priority_queue/presentation/widgets/candidate_form_dialog.dart';

/// Interactive visualization of the custom indexed min heap.
class PriorityQueueScreen extends ConsumerWidget {
  /// Creates the priority queue laboratory.
  const PriorityQueueScreen({super.key});

  Future<void> _openInsertDialog(BuildContext context, WidgetRef ref) async {
    final draft = await showDialog<CandidateDraft>(
      context: context,
      builder: (context) => const CandidateFormDialog(),
    );
    if (draft == null) return;
    ref
        .read(priorityQueueControllerProvider.notifier)
        .insert(
          title: draft.title,
          subject: draft.subject,
          factors: draft.factors,
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(priorityQueueControllerProvider);
    final controller = ref.read(priorityQueueControllerProvider.notifier);
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            floating: true,
            backgroundColor: Colors.transparent,
            title: const Text('Priority queue'),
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Custom min-heap laboratory',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Lower scores mean greater urgency. This queue is '
                        'in-memory until the Task Manager arrives in Phase 8.',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Wrap(
                        spacing: AppSpacing.md,
                        runSpacing: AppSpacing.md,
                        children: [
                          FilledButton.icon(
                            key: const Key('insertHeapEntryButton'),
                            onPressed: () => _openInsertDialog(context, ref),
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Insert candidate'),
                          ),
                          OutlinedButton.icon(
                            onPressed: queue.entries.isEmpty
                                ? null
                                : controller.deleteMinimum,
                            icon: const Icon(Icons.vertical_align_top_rounded),
                            label: const Text('Delete minimum'),
                          ),
                          TextButton.icon(
                            onPressed: controller.reset,
                            icon: const Icon(Icons.restart_alt_rounded),
                            label: const Text('Reset sample'),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      if (queue.lastRemoved != null) ...[
                        _RemovedBanner(candidate: queue.lastRemoved!),
                        const SizedBox(height: AppSpacing.xl),
                      ],
                      _NextCandidateCard(candidate: queue.nextCandidate),
                      const SizedBox(height: AppSpacing.xl),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final heap = _HeapStructureCard(
                            queue: queue,
                            onIncreaseUrgency: controller.increaseUrgency,
                          );
                          const complexity = _ComplexityCard();
                          if (constraints.maxWidth < 840) {
                            return Column(
                              children: [
                                heap,
                                const SizedBox(height: AppSpacing.xl),
                                complexity,
                              ],
                            );
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 5, child: heap),
                              const SizedBox(width: AppSpacing.xl),
                              const Expanded(flex: 3, child: complexity),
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
}

class _NextCandidateCard extends StatelessWidget {
  const _NextCandidateCard({required this.candidate});

  final PriorityCandidate? candidate;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (candidate == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Center(
            child: Text(
              'The heap is empty. Insert a candidate to continue.',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ),
      );
    }
    final item = candidate!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: [
            scheme.primary,
            Color.lerp(scheme.primary, scheme.tertiary, 0.65)!,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PEEK • NEXT RECOMMENDED',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: scheme.onPrimary.withValues(alpha: 0.8),
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            item.title,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: scheme.onPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${item.subject} • Score ${item.score.total.toStringAsFixed(1)}',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: scheme.onPrimary.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _FactorPill(label: 'Exam ${item.factors.daysUntilExam}d'),
              _FactorPill(label: 'Deadline ${item.factors.daysUntilDeadline}d'),
              _FactorPill(label: 'Difficulty ${item.factors.difficulty}/5'),
              _FactorPill(label: 'Confidence ${item.factors.confidence}%'),
              _FactorPill(
                label: 'Importance ${item.factors.subjectImportance}/5',
              ),
              _FactorPill(label: '${item.factors.estimatedMinutes} min'),
            ],
          ),
        ],
      ),
    );
  }
}

class _FactorPill extends StatelessWidget {
  const _FactorPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: onPrimary.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: onPrimary),
        ),
      ),
    );
  }
}

class _HeapStructureCard extends StatelessWidget {
  const _HeapStructureCard({
    required this.queue,
    required this.onIncreaseUrgency,
  });

  final PriorityQueueState queue;
  final ValueChanged<String> onIncreaseUrgency;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Level-order heap',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Icon(
                  queue.invariantsValid
                      ? Icons.verified_rounded
                      : Icons.warning_rounded,
                  color: queue.invariantsValid ? Colors.teal : scheme.error,
                ),
                const SizedBox(width: 5),
                Text(queue.invariantsValid ? 'Valid' : 'Invalid'),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Array index and parent relationships',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (queue.entries.isEmpty)
              const Text('No heap nodes.')
            else
              for (var index = 0; index < queue.entries.length; index++)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _HeapNodeTile(
                    index: index,
                    title: queue.entries[index].value.title,
                    score: queue.entries[index].priority,
                    onIncreaseUrgency: () =>
                        onIncreaseUrgency(queue.entries[index].id),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _HeapNodeTile extends StatelessWidget {
  const _HeapNodeTile({
    required this.index,
    required this.title,
    required this.score,
    required this.onIncreaseUrgency,
  });

  final int index;
  final String title;
  final double score;
  final VoidCallback onIncreaseUrgency;

  @override
  Widget build(BuildContext context) {
    final parent = index == 0 ? 'root' : 'parent ${(index - 1) ~/ 2}';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: ListTile(
        leading: CircleAvatar(child: Text('$index')),
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('$parent • score ${score.toStringAsFixed(1)}'),
        trailing: IconButton(
          tooltip: 'Increase urgency',
          onPressed: onIncreaseUrgency,
          icon: const Icon(Icons.priority_high_rounded),
        ),
      ),
    );
  }
}

class _ComplexityCard extends StatelessWidget {
  const _ComplexityCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Complexity contract',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.lg),
            const _ComplexityRow(operation: 'Peek', complexity: 'O(1)'),
            const _ComplexityRow(operation: 'Insert', complexity: 'O(log n)'),
            const _ComplexityRow(
              operation: 'Delete minimum',
              complexity: 'O(log n)',
            ),
            const _ComplexityRow(
              operation: 'Update priority',
              complexity: 'O(log n)',
            ),
            const Divider(height: 28),
            Text(
              'Index lookup uses the custom hash map. Heap restoration uses '
              'parent i=(n−1)/2 and children 2i+1, 2i+2.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ComplexityRow extends StatelessWidget {
  const _ComplexityRow({required this.operation, required this.complexity});

  final String operation;
  final String complexity;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(child: Text(operation)),
          Text(
            complexity,
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _RemovedBanner extends StatelessWidget {
  const _RemovedBanner({required this.candidate});

  final PriorityCandidate candidate;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.check_circle_outline_rounded),
        title: const Text('Delete-minimum removed'),
        subtitle: Text(candidate.title),
      ),
    );
  }
}
