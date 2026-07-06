import 'package:flutter/material.dart';
import 'package:studyflow_ai/core/theme/app_spacing.dart';
import 'package:studyflow_ai/features/subjects/domain/entities/study_subject.dart';
import 'package:studyflow_ai/features/tasks/application/task_manager_controller.dart';
import 'package:studyflow_ai/features/tasks/domain/entities/study_task.dart';
import 'package:studyflow_ai/features/topics/domain/entities/study_topic.dart';

/// Collects validated task data for creation or editing.
class TaskFormDialog extends StatefulWidget {
  /// Creates a task form.
  const TaskFormDialog({
    required this.subjects,
    required this.topics,
    this.task,
    super.key,
  });

  /// Active subjects.
  final List<StudySubject> subjects;

  /// Available topics.
  final List<StudyTopic> topics;

  /// Existing task when editing.
  final StudyTask? task;

  @override
  State<TaskFormDialog> createState() => _TaskFormDialogState();
}

class _TaskFormDialogState extends State<TaskFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late String _subjectId;
  String? _topicId;
  late DateTime _deadline;
  late int _duration;
  late int _difficulty;
  late int _confidence;
  late int _examWeight;

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    _titleController = TextEditingController(text: task?.title);
    _descriptionController = TextEditingController(text: task?.description);
    _subjectId = task?.subjectId ?? widget.subjects.first.id;
    _topicId = task?.topicId;
    _deadline = task?.deadline ?? DateTime.now().add(const Duration(days: 7));
    _duration = task?.estimatedMinutes ?? 30;
    _difficulty = task?.difficulty ?? 3;
    _confidence = task?.confidence ?? 50;
    _examWeight = task?.examWeight ?? 3;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  List<StudyTopic> get _subjectTopics => [
    for (final topic in widget.topics)
      if (topic.subjectId == _subjectId) topic,
  ];

  Future<void> _selectDeadline() async {
    final now = DateTime.now();
    final result = await showDatePicker(
      context: context,
      initialDate: _deadline.isBefore(now) ? now : _deadline,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
    );
    if (result != null) setState(() => _deadline = result);
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      TaskDraft(
        subjectId: _subjectId,
        topicId: _topicId,
        title: _titleController.text,
        description: _descriptionController.text,
        deadline: _deadline,
        estimatedMinutes: _duration,
        difficulty: _difficulty,
        confidence: _confidence,
        examWeight: _examWeight,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.task != null;
    return AlertDialog(
      title: Text(editing ? 'Edit task' : 'Add study task'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  key: const Key('taskTitleField'),
                  controller: _titleController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  validator: (value) {
                    final title = value?.trim() ?? '';
                    if (title.length < 2) return 'Use at least 2 characters';
                    return null;
                  },
                  decoration: const InputDecoration(
                    hintText: 'Task title',
                    prefixIcon: Icon(Icons.task_alt_outlined),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                TextFormField(
                  controller: _descriptionController,
                  minLines: 2,
                  maxLines: 3,
                  maxLength: 180,
                  decoration: const InputDecoration(
                    labelText: 'Notes',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  initialValue: _subjectId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Subject',
                    prefixIcon: Icon(Icons.auto_stories_outlined),
                  ),
                  items: [
                    for (final subject in widget.subjects)
                      DropdownMenuItem(
                        value: subject.id,
                        child: Text(
                          subject.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _subjectId = value;
                        _topicId = null;
                      });
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                DropdownButtonFormField<String?>(
                  key: ValueKey(_subjectId),
                  initialValue: _topicId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Topic (optional)',
                    prefixIcon: Icon(Icons.topic_outlined),
                  ),
                  items: [
                    const DropdownMenuItem(
                      child: Text(
                        'No specific topic',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    for (final topic in _subjectTopics)
                      DropdownMenuItem(
                        value: topic.id,
                        child: Text(
                          topic.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() => _topicId = value),
                ),
                const SizedBox(height: AppSpacing.lg),
                InkWell(
                  onTap: _selectDeadline,
                  borderRadius: BorderRadius.circular(16),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Deadline',
                      prefixIcon: Icon(Icons.event_outlined),
                    ),
                    child: Text(_formatDate(_deadline)),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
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
                  'Estimated duration',
                  _duration,
                  15,
                  120,
                  (value) => _duration = value,
                  suffix: ' min',
                  divisions: 7,
                ),
                _slider(
                  'Exam weight',
                  _examWeight,
                  1,
                  5,
                  (value) => _examWeight = value,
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
          key: const Key('saveTaskButton'),
          onPressed: _submit,
          child: Text(editing ? 'Save changes' : 'Add task'),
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

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
