import 'package:flutter/material.dart';
import 'package:studyflow_ai/core/algorithms/study_priority_score.dart';
import 'package:studyflow_ai/core/theme/app_spacing.dart';

/// Validated candidate input returned by the lab dialog.
class CandidateDraft {
  /// Creates a candidate draft.
  const CandidateDraft({
    required this.title,
    required this.subject,
    required this.factors,
  });

  /// Candidate title.
  final String title;

  /// Subject label.
  final String subject;

  /// Priority factors.
  final StudyPriorityFactors factors;
}

/// Collects a study candidate and all six scoring inputs.
class CandidateFormDialog extends StatefulWidget {
  /// Creates the candidate form.
  const CandidateFormDialog({super.key});

  @override
  State<CandidateFormDialog> createState() => _CandidateFormDialogState();
}

class _CandidateFormDialogState extends State<CandidateFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _subjectController = TextEditingController();
  int _examDays = 14;
  int _deadlineDays = 5;
  int _difficulty = 3;
  int _confidence = 50;
  int _importance = 3;
  int _duration = 30;

  @override
  void dispose() {
    _titleController.dispose();
    _subjectController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      CandidateDraft(
        title: _titleController.text.trim(),
        subject: _subjectController.text.trim(),
        factors: StudyPriorityFactors(
          daysUntilExam: _examDays,
          daysUntilDeadline: _deadlineDays,
          difficulty: _difficulty,
          confidence: _confidence,
          subjectImportance: _importance,
          estimatedMinutes: _duration,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Insert study candidate'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  key: const Key('candidateTitleField'),
                  controller: _titleController,
                  validator: _required,
                  decoration: const InputDecoration(
                    labelText: 'Task title',
                    prefixIcon: Icon(Icons.task_alt_outlined),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                TextFormField(
                  controller: _subjectController,
                  validator: _required,
                  decoration: const InputDecoration(
                    labelText: 'Subject',
                    prefixIcon: Icon(Icons.auto_stories_outlined),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                _slider(
                  'Days until exam',
                  _examDays,
                  0,
                  60,
                  (value) => _examDays = value,
                ),
                _slider(
                  'Days until deadline',
                  _deadlineDays,
                  0,
                  30,
                  (value) => _deadlineDays = value,
                ),
                _slider(
                  'Difficulty',
                  _difficulty,
                  1,
                  5,
                  (value) => _difficulty = value,
                ),
                _slider(
                  'Confidence',
                  _confidence,
                  0,
                  100,
                  (value) => _confidence = value,
                  suffix: '%',
                  divisions: 10,
                ),
                _slider(
                  'Subject importance',
                  _importance,
                  1,
                  5,
                  (value) => _importance = value,
                ),
                _slider(
                  'Estimated duration',
                  _duration,
                  15,
                  120,
                  (value) => _duration = value,
                  suffix: ' min',
                  divisions: 7,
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
          key: const Key('insertCandidateButton'),
          onPressed: _submit,
          child: const Text('Insert'),
        ),
      ],
    );
  }

  Widget _slider(
    String label,
    int value,
    int min,
    int max,
    ValueChanged<int> update, {
    String suffix = '',
    int? divisions,
  }) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Text(label)),
            Text('$value$suffix'),
          ],
        ),
        Slider(
          value: value.toDouble(),
          min: min.toDouble(),
          max: max.toDouble(),
          divisions: divisions ?? max - min,
          label: '$value$suffix',
          onChanged: (next) => setState(() => update(next.round())),
        ),
      ],
    );
  }

  String? _required(String? value) {
    if ((value?.trim() ?? '').length < 2) return 'Use at least 2 characters';
    return null;
  }
}
