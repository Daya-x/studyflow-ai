import 'package:studyflow_ai/core/algorithms/custom_merge_sort.dart';
import 'package:studyflow_ai/features/subjects/domain/entities/study_subject.dart';
import 'package:studyflow_ai/features/tasks/domain/entities/study_task.dart';

/// Types of dated academic events shown by the calendar.
enum CalendarEventType {
  /// A task deadline.
  task,

  /// A subject examination.
  exam,
}

/// A normalized calendar entry derived from persisted feature data.
class CalendarEvent {
  /// Creates a calendar event.
  const CalendarEvent({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.date,
    required this.type,
    required this.colorValue,
    required this.isCompleted,
  });

  /// Stable source-derived identifier.
  final String id;

  /// Primary event label.
  final String title;

  /// Supporting subject or event label.
  final String subtitle;

  /// Local calendar day.
  final DateTime date;

  /// Event category.
  final CalendarEventType type;

  /// Subject color.
  final int colorValue;

  /// Whether the underlying task is complete.
  final bool isCompleted;
}

/// Converts subjects and tasks into one chronologically sorted agenda.
abstract final class CalendarAgenda {
  /// Builds events without mutating source collections.
  static List<CalendarEvent> build({
    required List<StudySubject> subjects,
    required List<StudyTask> tasks,
  }) {
    final subjectById = {for (final subject in subjects) subject.id: subject};
    final events = <CalendarEvent>[
      for (final subject in subjects)
        if (!subject.isArchived && subject.examDate != null)
          CalendarEvent(
            id: 'exam-${subject.id}',
            title: '${subject.name} exam',
            subtitle: 'Examination',
            date: _dateOnly(subject.examDate!),
            type: CalendarEventType.exam,
            colorValue: subject.colorValue,
            isCompleted: false,
          ),
      for (final task in tasks)
        if (task.status != StudyTaskStatus.archived)
          CalendarEvent(
            id: task.id,
            title: task.title,
            subtitle: subjectById[task.subjectId]?.name ?? 'Unknown subject',
            date: _dateOnly(task.deadline),
            type: CalendarEventType.task,
            colorValue: subjectById[task.subjectId]?.colorValue ?? 0xFF6366F1,
            isCompleted: task.status == StudyTaskStatus.completed,
          ),
    ];
    return customMergeSort(events, (first, second) {
      final dateOrder = first.date.compareTo(second.date);
      if (dateOrder != 0) return dateOrder;
      final typeOrder = first.type.index.compareTo(second.type.index);
      if (typeOrder != 0) return typeOrder;
      return first.title.toLowerCase().compareTo(second.title.toLowerCase());
    });
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);
}
