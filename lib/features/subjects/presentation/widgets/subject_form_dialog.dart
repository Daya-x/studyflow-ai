import 'package:flutter/material.dart';
import 'package:studyflow_ai/core/theme/app_spacing.dart';
import 'package:studyflow_ai/features/subjects/application/subjects_controller.dart';
import 'package:studyflow_ai/features/subjects/domain/entities/study_subject.dart';

/// Collects validated details for a new or existing subject.
class SubjectFormDialog extends StatefulWidget {
  /// Creates a subject form dialog.
  const SubjectFormDialog({this.subject, super.key});

  /// Existing subject when editing, otherwise null.
  final StudySubject? subject;

  @override
  State<SubjectFormDialog> createState() => _SubjectFormDialogState();
}

class _SubjectFormDialogState extends State<SubjectFormDialog> {
  static const _colors = <Color>[
    Color(0xFF7667F5),
    Color(0xFF2F9EED),
    Color(0xFF20B486),
    Color(0xFFF59F45),
    Color(0xFFEC5B86),
    Color(0xFF9C6ADE),
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late int _importance;
  late int _colorValue;
  DateTime? _examDate;

  @override
  void initState() {
    super.initState();
    final subject = widget.subject;
    _nameController = TextEditingController(text: subject?.name);
    _descriptionController = TextEditingController(text: subject?.description);
    _importance = subject?.importance ?? 3;
    _colorValue = subject?.colorValue ?? _colors.first.toARGB32();
    _examDate = subject?.examDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _selectExamDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _examDate ?? now.add(const Duration(days: 30)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 10),
    );
    if (selected != null) {
      setState(() => _examDate = selected);
    }
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      SubjectDraft(
        name: _nameController.text,
        description: _descriptionController.text,
        colorValue: _colorValue,
        importance: _importance,
        examDate: _examDate,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.subject != null;
    return AlertDialog(
      title: Text(editing ? 'Edit subject' : 'Add a subject'),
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
                  key: const Key('subjectNameField'),
                  controller: _nameController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  validator: (value) {
                    final name = value?.trim() ?? '';
                    if (name.isEmpty) {
                      return 'Enter a subject name';
                    }
                    if (name.length < 2) {
                      return 'Use at least 2 characters';
                    }
                    if (name.length > 60) {
                      return 'Keep the name under 60 characters';
                    }
                    return null;
                  },
                  decoration: const InputDecoration(
                    labelText: 'Subject name',
                    hintText: 'Data Structures',
                    prefixIcon: Icon(Icons.auto_stories_outlined),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                TextFormField(
                  key: const Key('subjectDescriptionField'),
                  controller: _descriptionController,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 180,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'What are you learning?',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Color', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final color in _colors)
                      Semantics(
                        button: true,
                        selected: _colorValue == color.toARGB32(),
                        label: 'Select subject color',
                        child: InkWell(
                          onTap: () =>
                              setState(() => _colorValue = color.toARGB32()),
                          borderRadius: BorderRadius.circular(20),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _colorValue == color.toARGB32()
                                    ? Theme.of(context).colorScheme.onSurface
                                    : Colors.transparent,
                                width: 3,
                              ),
                            ),
                            child: _colorValue == color.toARGB32()
                                ? const Icon(
                                    Icons.check_rounded,
                                    size: 19,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Importance',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    Text(
                      '$_importance / 5',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ],
                ),
                Slider(
                  value: _importance.toDouble(),
                  min: 1,
                  max: 5,
                  divisions: 4,
                  label: '$_importance',
                  onChanged: (value) =>
                      setState(() => _importance = value.round()),
                ),
                const SizedBox(height: AppSpacing.sm),
                InkWell(
                  onTap: _selectExamDate,
                  borderRadius: BorderRadius.circular(16),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Exam date',
                      prefixIcon: Icon(Icons.event_outlined),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _examDate == null
                                ? 'Not scheduled'
                                : _formatDate(_examDate!),
                          ),
                        ),
                        if (_examDate != null)
                          IconButton(
                            tooltip: 'Clear exam date',
                            onPressed: () => setState(() => _examDate = null),
                            icon: const Icon(Icons.close_rounded),
                          ),
                      ],
                    ),
                  ),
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
          key: const Key('saveSubjectButton'),
          onPressed: _submit,
          child: Text(editing ? 'Save changes' : 'Add subject'),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}
