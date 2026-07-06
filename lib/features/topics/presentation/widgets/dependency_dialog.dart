import 'package:flutter/material.dart';
import 'package:studyflow_ai/core/theme/app_spacing.dart';
import 'package:studyflow_ai/features/topics/domain/entities/study_topic.dart';

/// A selected prerequisite and its dependent topic.
class DependencySelection {
  /// Creates a dependency selection.
  const DependencySelection({
    required this.prerequisiteTopicId,
    required this.dependentTopicId,
  });

  /// Topic that must be learned first.
  final String prerequisiteTopicId;

  /// Topic unlocked by the prerequisite.
  final String dependentTopicId;
}

/// Collects one directed prerequisite relationship.
class DependencyDialog extends StatefulWidget {
  /// Creates a dependency dialog for [topics].
  const DependencyDialog({required this.topics, super.key});

  /// Topics available in the selected subject.
  final List<StudyTopic> topics;

  @override
  State<DependencyDialog> createState() => _DependencyDialogState();
}

class _DependencyDialogState extends State<DependencyDialog> {
  String? _prerequisiteId;
  String? _dependentId;
  String? _error;

  void _submit() {
    if (_prerequisiteId == null || _dependentId == null) {
      setState(() => _error = 'Select both topics.');
      return;
    }
    if (_prerequisiteId == _dependentId) {
      setState(() => _error = 'Choose two different topics.');
      return;
    }
    Navigator.of(context).pop(
      DependencySelection(
        prerequisiteTopicId: _prerequisiteId!,
        dependentTopicId: _dependentId!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Connect prerequisite'),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _prerequisiteId,
              decoration: const InputDecoration(
                labelText: 'Learn first',
                prefixIcon: Icon(Icons.looks_one_outlined),
              ),
              items: [
                for (final topic in widget.topics)
                  DropdownMenuItem(value: topic.id, child: Text(topic.title)),
              ],
              onChanged: (value) => setState(() => _prerequisiteId = value),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Icon(Icons.arrow_downward_rounded),
            ),
            DropdownButtonFormField<String>(
              initialValue: _dependentId,
              decoration: const InputDecoration(
                labelText: 'Then learn',
                prefixIcon: Icon(Icons.looks_two_outlined),
              ),
              items: [
                for (final topic in widget.topics)
                  DropdownMenuItem(value: topic.id, child: Text(topic.title)),
              ],
              onChanged: (value) => setState(() => _dependentId = value),
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('saveDependencyButton'),
          onPressed: _submit,
          child: const Text('Connect topics'),
        ),
      ],
    );
  }
}
