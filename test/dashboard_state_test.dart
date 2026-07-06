import 'package:flutter_test/flutter_test.dart';
import 'package:studyflow_ai/features/dashboard/application/dashboard_state.dart';
import 'package:studyflow_ai/features/subjects/domain/entities/study_subject.dart';
import 'package:studyflow_ai/features/tasks/domain/entities/study_task.dart';

void main() {
  group('DashboardState.fromLiveData', () {
    test(
      'derives today plan, metrics, weekly minutes, and subject progress',
      () {
        final now = DateTime(2026, 6, 29, 10);
        final subjects = [
          _subject(id: 'algorithms', name: 'Algorithms'),
          _subject(id: 'databases', name: 'Databases'),
        ];
        final tasks = [
          _task(
            id: 'overdue',
            subjectId: 'algorithms',
            title: 'Finish graph worksheet',
            deadline: DateTime(2026, 6, 28),
            estimatedMinutes: 45,
            priorityScore: 9,
          ),
          _task(
            id: 'today',
            subjectId: 'databases',
            title: 'Normalize sample schema',
            deadline: DateTime(2026, 6, 29),
            estimatedMinutes: 30,
            priorityScore: 3,
          ),
          _task(
            id: 'completed',
            subjectId: 'algorithms',
            title: 'Review Dijkstra',
            deadline: DateTime(2026, 6, 29),
            estimatedMinutes: 25,
            priorityScore: 5,
            status: StudyTaskStatus.completed,
            completedAt: DateTime(2026, 6, 29, 9),
          ),
        ];

        final dashboard = DashboardState.fromLiveData(
          subjects: subjects,
          tasks: tasks,
          focusSessionsToday: 1,
          focusMinutes: 25,
          now: now,
        );

        expect(dashboard.completedMinutes, 50);
        expect(dashboard.dailyGoalMinutes, 100);
        expect(dashboard.completedTasks, 1);
        expect(dashboard.totalTasks, 2);
        expect(dashboard.streakDays, 1);
        expect(dashboard.weeklyStudy.last.label, 'Mon');
        expect(dashboard.weeklyStudy.last.minutes, 50);
        expect(
          dashboard.plan.map((item) => '${item.timeLabel}:${item.title}'),
          ['Overdue:Finish graph worksheet', 'Today:Normalize sample schema'],
        );
        expect(dashboard.subjects.first.name, 'Databases');
        expect(dashboard.subjects.first.progress, 0);
        expect(dashboard.subjects.last.name, 'Algorithms');
        expect(dashboard.subjects.last.progress, 0.5);
      },
    );

    test('falls back to upcoming pending tasks when nothing is due today', () {
      final now = DateTime(2026, 6, 29, 10);
      final dashboard = DashboardState.fromLiveData(
        subjects: [_subject(id: 'math', name: 'Math')],
        tasks: [
          _task(
            id: 'tomorrow',
            subjectId: 'math',
            title: 'Practice induction',
            deadline: DateTime(2026, 6, 30),
            priorityScore: 4,
          ),
        ],
        focusSessionsToday: 0,
        focusMinutes: 25,
        now: now,
      );

      expect(dashboard.plan.single.title, 'Practice induction');
      expect(dashboard.plan.single.timeLabel, 'Tomorrow');
      expect(dashboard.totalTasks, 0);
      expect(dashboard.completedMinutes, 0);
    });
  });
}

StudySubject _subject({required String id, required String name}) {
  final now = DateTime(2026);
  return StudySubject(
    id: id,
    name: name,
    description: '',
    colorValue: 0xFF6750A4,
    importance: 3,
    examDate: null,
    createdAt: now,
    updatedAt: now,
    isArchived: false,
  );
}

StudyTask _task({
  required String id,
  required String subjectId,
  required String title,
  required DateTime deadline,
  double priorityScore = 10,
  int estimatedMinutes = 20,
  StudyTaskStatus status = StudyTaskStatus.pending,
  DateTime? completedAt,
}) {
  final now = DateTime(2026);
  return StudyTask(
    id: id,
    subjectId: subjectId,
    topicId: null,
    title: title,
    description: '',
    deadline: deadline,
    estimatedMinutes: estimatedMinutes,
    difficulty: 3,
    confidence: 50,
    examWeight: 3,
    status: status,
    priorityScore: priorityScore,
    createdAt: now,
    updatedAt: now,
    completedAt: completedAt,
  );
}
