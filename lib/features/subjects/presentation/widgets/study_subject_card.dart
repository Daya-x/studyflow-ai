import 'package:flutter/material.dart';
import 'package:studyflow_ai/core/theme/app_spacing.dart';
import 'package:studyflow_ai/features/subjects/domain/entities/study_subject.dart';

/// Actions available from a subject card.
enum SubjectCardAction {
  /// Opens the subject editor.
  edit,

  /// Hides the subject while preserving its record.
  archive,
}

/// Displays the primary metadata for one active subject.
class StudySubjectCard extends StatelessWidget {
  /// Creates a subject card.
  const StudySubjectCard({
    required this.subject,
    required this.onEdit,
    required this.onOpen,
    required this.onArchive,
    super.key,
  });

  /// Subject rendered by the card.
  final StudySubject subject;

  /// Called when editing is requested.
  final VoidCallback onEdit;

  /// Opens the subject's topic graph.
  final VoidCallback onOpen;

  /// Called when archiving is requested.
  final VoidCallback onArchive;

  @override
  Widget build(BuildContext context) {
    final accent = Color(subject.colorValue);
    final scheme = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(Icons.auto_stories_rounded, color: accent),
                  ),
                  const Spacer(),
                  PopupMenuButton<SubjectCardAction>(
                    tooltip: 'Subject actions',
                    onSelected: (action) {
                      switch (action) {
                        case SubjectCardAction.edit:
                          onEdit();
                        case SubjectCardAction.archive:
                          onArchive();
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: SubjectCardAction.edit,
                        child: ListTile(
                          leading: Icon(Icons.edit_outlined),
                          title: Text('Edit'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      PopupMenuItem(
                        value: SubjectCardAction.archive,
                        child: ListTile(
                          leading: Icon(Icons.archive_outlined),
                          title: Text('Archive'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                subject.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                subject.description.isEmpty
                    ? 'Ready for topics and learning paths.'
                    : subject.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const Spacer(),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  _MetadataChip(
                    icon: Icons.priority_high_rounded,
                    label: 'Importance ${subject.importance}',
                    color: accent,
                  ),
                  if (subject.examDate != null)
                    _MetadataChip(
                      icon: Icons.event_rounded,
                      label: _formatDate(subject.examDate!),
                      color: accent,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

class _MetadataChip extends StatelessWidget {
  const _MetadataChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 5),
            Text(label, style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
      ),
    );
  }
}
