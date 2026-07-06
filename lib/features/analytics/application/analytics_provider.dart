import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studyflow_ai/core/algorithms/custom_merge_sort.dart';
import 'package:studyflow_ai/core/data_structures/custom_hash_map.dart';
import 'package:studyflow_ai/features/subjects/application/subjects_controller.dart';
import 'package:studyflow_ai/features/subjects/domain/entities/study_subject.dart';
import 'package:studyflow_ai/features/tasks/application/task_manager_controller.dart';
import 'package:studyflow_ai/features/tasks/domain/entities/study_task.dart';
import 'package:studyflow_ai/features/topics/application/topic_graph_controller.dart';
import 'package:studyflow_ai/features/topics/domain/entities/study_topic.dart';

/// Produces live analytics from persisted feature state.
final analyticsProvider = Provider<AnalyticsSnapshot?>((ref) {
  final subjects = ref.watch(subjectsControllerProvider).value;
  final topics = ref.watch(topicGraphControllerProvider).value;
  final tasks = ref.watch(taskManagerControllerProvider).value;
  if (subjects == null || topics == null || tasks == null) return null;
  return AnalyticsCalculator.calculate(
    subjects: subjects,
    topics: topics.topics,
    tasks: tasks.tasks,
    now: DateTime.now(),
  );
});

/// Pure analytics calculations over persisted domain entities.
abstract final class AnalyticsCalculator {
  /// Builds a complete analytics snapshot.
  ///
  /// Subject lookup and accumulation use [CustomHashMap]. Subject ranking uses
  /// stable custom Merge Sort rather than Dart's `sort()`.
  static AnalyticsSnapshot calculate({
    required List<StudySubject> subjects,
    required List<StudyTopic> topics,
    required List<StudyTask> tasks,
    required DateTime now,
  }) {
    final accumulators = CustomHashMap<String, _SubjectAccumulator>();
    for (final subject in subjects) {
      accumulators.put(
        subject.id,
        _SubjectAccumulator(
          id: subject.id,
          name: subject.name,
          colorValue: subject.colorValue,
        ),
      );
    }

    var completedTasks = 0;
    var pendingTasks = 0;
    var completedMinutes = 0;
    var dueSoon = 0;
    var priorityUrgent = 0;
    var priorityMedium = 0;
    var priorityLater = 0;
    for (final task in tasks) {
      if (task.status == StudyTaskStatus.archived) continue;
      final accumulator = accumulators[task.subjectId];
      accumulator?.totalTasks++;
      if (task.status == StudyTaskStatus.completed) {
        completedTasks++;
        completedMinutes += task.estimatedMinutes;
        accumulator?.completedTasks++;
      } else if (task.status == StudyTaskStatus.pending) {
        pendingTasks++;
        accumulator?.pendingMinutes += task.estimatedMinutes;
        final days = _daysUntil(now, task.deadline);
        if (days <= 7) dueSoon++;
        if (task.priorityScore < 100) {
          priorityUrgent++;
        } else if (task.priorityScore < 220) {
          priorityMedium++;
        } else {
          priorityLater++;
        }
      }
    }

    var confidenceTotal = 0;
    for (final topic in topics) {
      final accumulator = accumulators[topic.subjectId];
      accumulator?.topicCount++;
      accumulator?.confidenceTotal += topic.confidence;
      if (topic.completionPercentage == 100) {
        accumulator?.completedTopics++;
      }
      confidenceTotal += topic.confidence;
    }

    final subjectAnalytics = <SubjectAnalytics>[];
    accumulators.forEachEntry((id, accumulator) {
      subjectAnalytics.add(accumulator.snapshot());
    });
    final rankedSubjects = customMergeSort(
      subjectAnalytics,
      (first, second) => second.pendingMinutes.compareTo(first.pendingMinutes),
    );
    final deadlineLoad = _deadlineLoad(tasks, now);
    final totalTasks = completedTasks + pendingTasks;
    final completionRate = totalTasks == 0 ? 0.0 : completedTasks / totalTasks;
    final averageConfidence = topics.isEmpty
        ? 0.0
        : confidenceTotal / topics.length;

    return AnalyticsSnapshot(
      totalTasks: totalTasks,
      completedTasks: completedTasks,
      pendingTasks: pendingTasks,
      completionRate: completionRate,
      completedMinutes: completedMinutes,
      dueSoonTasks: dueSoon,
      averageTopicConfidence: averageConfidence,
      activeSubjects: subjects.length,
      subjects: rankedSubjects,
      deadlineLoad: deadlineLoad,
      priorityUrgent: priorityUrgent,
      priorityMedium: priorityMedium,
      priorityLater: priorityLater,
      insights: _insights(
        completionRate: completionRate,
        dueSoon: dueSoon,
        rankedSubjects: rankedSubjects,
        averageConfidence: averageConfidence,
      ),
    );
  }

  static List<DeadlineLoad> _deadlineLoad(List<StudyTask> tasks, DateTime now) {
    final start = DateTime(now.year, now.month, now.day);
    final result = [
      for (var offset = 0; offset < 7; offset++)
        DeadlineLoad(
          date: start.add(Duration(days: offset)),
          taskCount: 0,
          pendingMinutes: 0,
        ),
    ];
    for (final task in tasks) {
      if (task.status != StudyTaskStatus.pending) continue;
      final offset = DateTime(
        task.deadline.year,
        task.deadline.month,
        task.deadline.day,
      ).difference(start).inDays;
      if (offset >= 0 && offset < result.length) {
        final existing = result[offset];
        result[offset] = DeadlineLoad(
          date: existing.date,
          taskCount: existing.taskCount + 1,
          pendingMinutes: existing.pendingMinutes + task.estimatedMinutes,
        );
      }
    }
    return result;
  }

  static List<String> _insights({
    required double completionRate,
    required int dueSoon,
    required List<SubjectAnalytics> rankedSubjects,
    required double averageConfidence,
  }) {
    final insights = <String>[];
    if (dueSoon > 0) {
      insights.add('$dueSoon pending tasks are due within the next 7 days.');
    }
    if (completionRate >= 0.7) {
      insights.add(
        'Task completion is strong at '
        '${(completionRate * 100).round()}%.',
      );
    } else if (completionRate > 0) {
      insights.add(
        'Completion is ${(completionRate * 100).round()}%; '
        'protect time for the pending queue.',
      );
    }
    if (rankedSubjects.isNotEmpty && rankedSubjects.first.pendingMinutes > 0) {
      insights.add(
        '${rankedSubjects.first.name} has the largest remaining '
        'workload at ${rankedSubjects.first.pendingMinutes} minutes.',
      );
    }
    if (averageConfidence > 0 && averageConfidence < 50) {
      insights.add('Average topic confidence is below 50%; prioritize review.');
    }
    if (insights.isEmpty) {
      insights.add('Add and complete tasks to unlock personalized trends.');
    }
    return insights;
  }

  static int _daysUntil(DateTime from, DateTime to) {
    final start = DateTime(from.year, from.month, from.day);
    final end = DateTime(to.year, to.month, to.day);
    final days = end.difference(start).inDays;
    return days < 0 ? 0 : days;
  }
}

/// Complete immutable analytics output.
class AnalyticsSnapshot {
  /// Creates an analytics snapshot.
  const AnalyticsSnapshot({
    required this.totalTasks,
    required this.completedTasks,
    required this.pendingTasks,
    required this.completionRate,
    required this.completedMinutes,
    required this.dueSoonTasks,
    required this.averageTopicConfidence,
    required this.activeSubjects,
    required this.subjects,
    required this.deadlineLoad,
    required this.priorityUrgent,
    required this.priorityMedium,
    required this.priorityLater,
    required this.insights,
  });

  /// Number of non-archived tasks.
  final int totalTasks;

  /// Completed task count.
  final int completedTasks;

  /// Pending task count.
  final int pendingTasks;

  /// Completed-to-total task ratio.
  final double completionRate;

  /// Estimated minutes represented by completed tasks.
  final int completedMinutes;

  /// Pending tasks due in seven days.
  final int dueSoonTasks;

  /// Mean confidence across topics.
  final double averageTopicConfidence;

  /// Active subject count.
  final int activeSubjects;

  /// Subject metrics ranked by pending workload.
  final List<SubjectAnalytics> subjects;

  /// Seven-day pending deadline load.
  final List<DeadlineLoad> deadlineLoad;

  /// Pending tasks in the urgent priority band.
  final int priorityUrgent;

  /// Pending tasks in the medium priority band.
  final int priorityMedium;

  /// Pending tasks in the later priority band.
  final int priorityLater;

  /// Generated human-readable observations.
  final List<String> insights;
}

/// Aggregated metrics for one subject.
class SubjectAnalytics {
  /// Creates subject analytics.
  const SubjectAnalytics({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.totalTasks,
    required this.completedTasks,
    required this.pendingMinutes,
    required this.topicCount,
    required this.completedTopics,
    required this.averageConfidence,
  });

  /// Subject identifier.
  final String id;

  /// Subject name.
  final String name;

  /// Subject ARGB color.
  final int colorValue;

  /// Total active tasks.
  final int totalTasks;

  /// Completed tasks.
  final int completedTasks;

  /// Pending estimated minutes.
  final int pendingMinutes;

  /// Total topics.
  final int topicCount;

  /// Completed topics.
  final int completedTopics;

  /// Mean topic confidence.
  final double averageConfidence;

  /// Task completion ratio.
  double get completionRate =>
      totalTasks == 0 ? 0 : completedTasks / totalTasks;
}

/// Pending workload on one upcoming date.
class DeadlineLoad {
  /// Creates deadline load.
  const DeadlineLoad({
    required this.date,
    required this.taskCount,
    required this.pendingMinutes,
  });

  /// Calendar date.
  final DateTime date;

  /// Pending task count.
  final int taskCount;

  /// Pending estimated minutes.
  final int pendingMinutes;
}

class _SubjectAccumulator {
  _SubjectAccumulator({
    required this.id,
    required this.name,
    required this.colorValue,
  });

  final String id;
  final String name;
  final int colorValue;
  int totalTasks = 0;
  int completedTasks = 0;
  int pendingMinutes = 0;
  int topicCount = 0;
  int completedTopics = 0;
  int confidenceTotal = 0;

  SubjectAnalytics snapshot() {
    return SubjectAnalytics(
      id: id,
      name: name,
      colorValue: colorValue,
      totalTasks: totalTasks,
      completedTasks: completedTasks,
      pendingMinutes: pendingMinutes,
      topicCount: topicCount,
      completedTopics: completedTopics,
      averageConfidence: topicCount == 0 ? 0 : confidenceTotal / topicCount,
    );
  }
}
