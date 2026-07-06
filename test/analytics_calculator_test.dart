import 'package:flutter_test/flutter_test.dart';
import 'package:studyflow_ai/features/analytics/application/analytics_provider.dart';
import 'package:studyflow_ai/features/subjects/domain/entities/study_subject.dart';
import 'package:studyflow_ai/features/tasks/domain/entities/study_task.dart';
import 'package:studyflow_ai/features/topics/domain/entities/study_topic.dart';

void main() {
  test('calculates persisted progress, workload, and deadline analytics', () {
    final now = DateTime(2026, 6, 29, 14);
    final subjects = [
      _subject('cs', 'Computer Science', 0xFF7667F5),
      _subject('math', 'Mathematics', 0xFF20B486),
    ];
    final topics = [
      _topic('topic-cs', 'cs', 40),
      _topic('topic-math', 'math', 60),
    ];
    final tasks = [
      _task(
        id: 'completed',
        subjectId: 'cs',
        deadline: now,
        minutes: 45,
        status: StudyTaskStatus.completed,
        priority: 80,
      ),
      _task(
        id: 'urgent',
        subjectId: 'cs',
        deadline: now.add(const Duration(days: 2)),
        minutes: 60,
        status: StudyTaskStatus.pending,
        priority: 50,
      ),
      _task(
        id: 'medium',
        subjectId: 'math',
        deadline: now.add(const Duration(days: 10)),
        minutes: 30,
        status: StudyTaskStatus.pending,
        priority: 150,
      ),
    ];

    final snapshot = AnalyticsCalculator.calculate(
      subjects: subjects,
      topics: topics,
      tasks: tasks,
      now: now,
    );

    expect(snapshot.totalTasks, 3);
    expect(snapshot.completedTasks, 1);
    expect(snapshot.pendingTasks, 2);
    expect(snapshot.completionRate, closeTo(1 / 3, 0.001));
    expect(snapshot.completedMinutes, 45);
    expect(snapshot.dueSoonTasks, 1);
    expect(snapshot.averageTopicConfidence, 50);
    expect(snapshot.priorityUrgent, 1);
    expect(snapshot.priorityMedium, 1);
    expect(snapshot.subjects.first.name, 'Computer Science');
    expect(snapshot.subjects.first.pendingMinutes, 60);
    expect(snapshot.deadlineLoad[2].pendingMinutes, 60);
    expect(
      snapshot.insights,
      contains(
        'Computer Science has the largest remaining workload at 60 minutes.',
      ),
    );
  });
}

StudySubject _subject(String id, String name, int color) {
  return StudySubject(
    id: id,
    name: name,
    description: '',
    colorValue: color,
    importance: 4,
    examDate: null,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
    isArchived: false,
  );
}

StudyTopic _topic(String id, String subjectId, int confidence) {
  return StudyTopic(
    id: id,
    subjectId: subjectId,
    title: id,
    description: '',
    difficulty: 3,
    confidence: confidence,
    estimatedMinutes: 30,
    completionPercentage: 0,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );
}

StudyTask _task({
  required String id,
  required String subjectId,
  required DateTime deadline,
  required int minutes,
  required StudyTaskStatus status,
  required double priority,
}) {
  return StudyTask(
    id: id,
    subjectId: subjectId,
    topicId: null,
    title: id,
    description: '',
    deadline: deadline,
    estimatedMinutes: minutes,
    difficulty: 3,
    confidence: 50,
    examWeight: 3,
    status: status,
    priorityScore: priority,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
    completedAt: status == StudyTaskStatus.completed ? DateTime(2026) : null,
  );
}
