import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studyflow_ai/features/recommendations/domain/entities/study_recommendation.dart';
import 'package:studyflow_ai/features/recommendations/domain/services/rule_based_recommendation_engine.dart';
import 'package:studyflow_ai/features/recommendations/domain/services/study_recommendation_engine.dart';
import 'package:studyflow_ai/features/subjects/application/subjects_controller.dart';
import 'package:studyflow_ai/features/subjects/domain/entities/study_subject.dart';
import 'package:studyflow_ai/features/tasks/application/task_manager_controller.dart';
import 'package:studyflow_ai/features/tasks/domain/entities/study_task.dart';
import 'package:studyflow_ai/features/topics/application/topic_graph_controller.dart';
import 'package:studyflow_ai/features/topics/domain/entities/study_topic.dart';

/// Supplies the replaceable recommendation implementation.
final studyRecommendationEngineProvider = Provider<StudyRecommendationEngine>(
  (ref) => const RuleBasedRecommendationEngine(),
);

/// Produces a live recommendation from persisted application state.
final studyRecommendationProvider = Provider<StudyRecommendation?>((ref) {
  final tasksState = ref.watch(taskManagerControllerProvider).value;
  final topicsState = ref.watch(topicGraphControllerProvider).value;
  final subjects = ref.watch(subjectsControllerProvider).value;
  if (tasksState == null || topicsState == null || subjects == null) {
    return null;
  }
  final candidates = <RecommendationCandidate>[];
  final now = DateTime.now();
  for (final task in tasksState.tasks) {
    if (task.status != StudyTaskStatus.pending) continue;
    final subject = _subject(task.subjectId, subjects);
    final topic = _topic(task.topicId, topicsState.topics);
    final confidence = topic == null
        ? task.confidence
        : ((task.confidence + topic.confidence) / 2).round();
    candidates.add(
      RecommendationCandidate(
        taskId: task.id,
        topicId: task.topicId,
        title: topic?.title ?? task.title,
        subjectName: subject?.name ?? 'Unknown subject',
        daysUntilDeadline: _daysUntil(now, task.deadline),
        daysUntilExam: subject?.examDate == null
            ? 60
            : _daysUntil(now, subject!.examDate!),
        difficulty: topic == null
            ? task.difficulty
            : task.difficulty > topic.difficulty
            ? task.difficulty
            : topic.difficulty,
        confidence: confidence,
        examWeight: task.examWeight,
        estimatedMinutes: task.estimatedMinutes,
        existingPriorityScore: task.priorityScore,
        topicCompletionPercentage: topic?.completionPercentage ?? 0,
        completedTopicsInSubject: _completedTopics(
          task.subjectId,
          topicsState.topics,
          tasksState.tasks,
        ),
        recentStudyMinutes: _recentMinutes(
          task.subjectId,
          tasksState.tasks,
          now,
        ),
        prerequisitesReady: _prerequisitesReady(
          task.topicId,
          topicsState,
          tasksState.tasks,
        ),
        hasTopicContext: topic != null,
      ),
    );
  }
  return ref
      .watch(studyRecommendationEngineProvider)
      .recommend(RecommendationContext(candidates: candidates));
});

StudySubject? _subject(String id, List<StudySubject> subjects) {
  for (final subject in subjects) {
    if (subject.id == id) return subject;
  }
  return null;
}

StudyTopic? _topic(String? id, List<StudyTopic> topics) {
  if (id == null) return null;
  for (final topic in topics) {
    if (topic.id == id) return topic;
  }
  return null;
}

bool _prerequisitesReady(
  String? topicId,
  TopicGraphState graph,
  List<StudyTask> tasks,
) {
  if (topicId == null) return true;
  for (final dependency in graph.dependencies) {
    if (dependency.dependentTopicId != topicId) continue;
    final prerequisite = _topic(dependency.prerequisiteTopicId, graph.topics);
    if (prerequisite?.completionPercentage == 100) continue;
    var completedByTask = false;
    for (final task in tasks) {
      if (task.topicId == dependency.prerequisiteTopicId &&
          task.status == StudyTaskStatus.completed) {
        completedByTask = true;
        break;
      }
    }
    if (!completedByTask) return false;
  }
  return true;
}

int _completedTopics(
  String subjectId,
  List<StudyTopic> topics,
  List<StudyTask> tasks,
) {
  var count = 0;
  for (final topic in topics) {
    if (topic.subjectId != subjectId) continue;
    var completed = topic.completionPercentage == 100;
    if (!completed) {
      for (final task in tasks) {
        if (task.topicId == topic.id &&
            task.status == StudyTaskStatus.completed) {
          completed = true;
          break;
        }
      }
    }
    if (completed) count++;
  }
  return count;
}

int _recentMinutes(String subjectId, List<StudyTask> tasks, DateTime now) {
  var minutes = 0;
  final threshold = now.subtract(const Duration(days: 7));
  for (final task in tasks) {
    if (task.subjectId == subjectId &&
        task.status == StudyTaskStatus.completed &&
        task.completedAt != null &&
        task.completedAt!.isAfter(threshold)) {
      minutes += task.estimatedMinutes;
    }
  }
  return minutes;
}

int _daysUntil(DateTime from, DateTime to) {
  final start = DateTime(from.year, from.month, from.day);
  final end = DateTime(to.year, to.month, to.day);
  final days = end.difference(start).inDays;
  return days < 0 ? 0 : days;
}
