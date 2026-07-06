import 'package:flutter/material.dart';
import 'package:studyflow_ai/core/theme/app_spacing.dart';
import 'package:studyflow_ai/features/tasks/domain/entities/study_task.dart';

/// Menu actions available for a study task.
enum TaskCardAction {
  /// Opens the editor.
  edit,

  /// Soft-archives the task.
  archive,
}

/// Displays one persisted task and its algorithmic score.
class StudyTaskCard extends StatelessWidget {
  /// Creates a task card.
  const StudyTaskCard({
    required this.task,
    required this.subjectName,
    required this.topicName,
    required this.onToggleCompleted,
    required this.onEdit,
    required this.onArchive,
    super.key,
  });

  /// Task rendered by this card.
  final StudyTask task;

  /// Resolved subject label.
  final String subjectName;

  /// Optional resolved topic label.
  final String? topicName;

  /// Toggles task completion.
  final VoidCallback onToggleCompleted;

  /// Opens the task editor.
  final VoidCallback onEdit;

  /// Archives the task.
  final VoidCallback onArchive;

  @override
  Widget build(BuildContext context) {
    final completed = task.status == StudyTaskStatus.completed;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(value: completed, onChanged: (_) => onToggleCompleted()),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          task.title,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                decoration: completed
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          task.priorityScore.toStringAsFixed(1),
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                color: scheme.onPrimaryContainer,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    [subjectName, ?topicName].join(' • '),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  if (task.description.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      task.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      _TaskChip(
                        icon: Icons.event_outlined,
                        label: _date(task.deadline),
                      ),
                      _TaskChip(
                        icon: Icons.timer_outlined,
                        label: '${task.estimatedMinutes} min',
                      ),
                      _TaskChip(
                        icon: Icons.psychology_outlined,
                        label: '${task.confidence}% confidence',
                      ),
                      _TaskChip(
                        icon: Icons.signal_cellular_alt_rounded,
                        label: 'Difficulty ${task.difficulty}',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            PopupMenuButton<TaskCardAction>(
              tooltip: 'Task actions',
              onSelected: (action) {
                switch (action) {
                  case TaskCardAction.edit:
                    onEdit();
                  case TaskCardAction.archive:
                    onArchive();
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: TaskCardAction.edit,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.edit_outlined),
                    title: Text('Edit'),
                  ),
                ),
                PopupMenuItem(
                  value: TaskCardAction.archive,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.archive_outlined),
                    title: Text('Archive'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _date(DateTime date) => '${date.day}/${date.month}/${date.year}';
}

class _TaskChip extends StatelessWidget {
  const _TaskChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14),
            const SizedBox(width: 5),
            Text(label, style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
      ),
    );
  }
}
