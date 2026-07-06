import 'package:flutter/material.dart';
import 'package:studyflow_ai/core/theme/app_spacing.dart';
import 'package:studyflow_ai/features/topics/application/topic_graph_controller.dart';

/// Collects validated information for a new learning topic.
class TopicFormDialog extends StatefulWidget {
  /// Creates the topic form dialog.
  const TopicFormDialog({super.key});

  @override
  State<TopicFormDialog> createState() => _TopicFormDialogState();
}

class _TopicFormDialogState extends State<TopicFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  int _difficulty = 3;
  int _confidence = 50;
  int _estimatedMinutes = 30;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      TopicDraft(
        title: _titleController.text,
        description: _descriptionController.text,
        difficulty: _difficulty,
        confidence: _confidence,
        estimatedMinutes: _estimatedMinutes,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add topic'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  key: const Key('topicTitleField'),
                  controller: _titleController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  validator: (value) {
                    final title = value?.trim() ?? '';
                    if (title.isEmpty) return 'Enter a topic title';
                    if (title.length < 2) return 'Use at least 2 characters';
                    return null;
                  },
                  decoration: const InputDecoration(
                    labelText: 'Topic title',
                    hintText: 'Binary search trees',
                    prefixIcon: Icon(Icons.topic_outlined),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                TextFormField(
                  controller: _descriptionController,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 180,
                  decoration: const InputDecoration(
                    labelText: 'Notes',
                    hintText: 'What should you understand?',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                _ValueSlider(
                  label: 'Difficulty',
                  value: _difficulty.toDouble(),
                  min: 1,
                  max: 5,
                  divisions: 4,
                  valueLabel: '$_difficulty / 5',
                  onChanged: (value) =>
                      setState(() => _difficulty = value.round()),
                ),
                _ValueSlider(
                  label: 'Confidence',
                  value: _confidence.toDouble(),
                  min: 0,
                  max: 100,
                  divisions: 10,
                  valueLabel: '$_confidence%',
                  onChanged: (value) =>
                      setState(() => _confidence = value.round()),
                ),
                _ValueSlider(
                  label: 'Study estimate',
                  value: _estimatedMinutes.toDouble(),
                  min: 15,
                  max: 120,
                  divisions: 7,
                  valueLabel: '$_estimatedMinutes min',
                  onChanged: (value) =>
                      setState(() => _estimatedMinutes = value.round()),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('saveTopicButton'),
          onPressed: _submit,
          child: const Text('Add topic'),
        ),
      ],
    );
  }
}

class _ValueSlider extends StatelessWidget {
  const _ValueSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.valueLabel,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String valueLabel;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(label, style: Theme.of(context).textTheme.titleSmall),
            ),
            Text(valueLabel, style: Theme.of(context).textTheme.labelLarge),
          ],
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          label: valueLabel,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
