import 'package:flutter/material.dart';
import 'package:studyflow_ai/core/theme/app_spacing.dart';
import 'package:studyflow_ai/features/topics/domain/entities/study_topic.dart';

/// Renders a topologically ordered learning path.
class LearningPathView extends StatelessWidget {
  /// Creates a learning path.
  const LearningPathView({required this.topics, super.key});

  /// Topics in prerequisite-safe order.
  final List<StudyTopic> topics;

  @override
  Widget build(BuildContext context) {
    if (topics.isEmpty) {
      return const _EmptyPath();
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Generated learning path',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              'Study from top to bottom. Required topics come first.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            for (var index = 0; index < topics.length; index++) ...[
              _PathNode(topic: topics[index], position: index + 1),
              if (index != topics.length - 1)
                Padding(
                  padding: const EdgeInsets.only(left: 23),
                  child: Container(
                    width: 2,
                    height: 24,
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PathNode extends StatelessWidget {
  const _PathNode({required this.topic, required this.position});

  final StudyTopic topic;
  final int position;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Text(
            '$position',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: scheme.onPrimaryContainer),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(topic.title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 3),
              Text(
                'Difficulty ${topic.difficulty}/5 • '
                '${topic.estimatedMinutes} min • '
                '${topic.confidence}% confidence',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EmptyPath extends StatelessWidget {
  const _EmptyPath();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 52, horizontal: 24),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.account_tree_outlined,
                size: 48,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'No topics yet',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              const Text(
                'Add topics, then connect their prerequisites.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
