import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studyflow_ai/core/algorithms/custom_merge_sort.dart';
import 'package:studyflow_ai/features/focus/application/focus_timer_controller.dart';
import 'package:studyflow_ai/features/settings/application/settings_controller.dart';
import 'package:studyflow_ai/features/subjects/application/subjects_controller.dart';
import 'package:studyflow_ai/features/subjects/domain/entities/study_subject.dart';
import 'package:studyflow_ai/features/tasks/application/task_manager_controller.dart';
import 'package:studyflow_ai/features/tasks/domain/entities/study_task.dart';

/// Supplies the live local dashboard snapshot used by the command centre.
final dashboardStateProvider = Provider<DashboardState>((ref) {
  final subjects = ref.watch(subjectsControllerProvider).value ?? const [];
  final taskState = ref.watch(taskManagerControllerProvider).value;
  final timer = ref.watch(focusTimerControllerProvider);
  final settings = ref.watch(settingsControllerProvider);
  return DashboardState.fromLiveData(
    subjects: subjects,
    tasks: taskState?.tasks ?? const [],
    focusSessionsToday: timer.completedToday,
    focusMinutes: settings.focusMinutes,
    now: DateTime.now(),
  );
});

/// Immutable information required to compose the dashboard.
class DashboardState {
  /// Creates a dashboard snapshot.
  const DashboardState({
    required this.streakDays,
    required this.completedMinutes,
    required this.dailyGoalMinutes,
    required this.completedTasks,
    required this.totalTasks,
    required this.weeklyStudy,
    required this.plan,
    required this.subjects,
  });

  /// Builds dashboard metrics from persisted subjects, tasks, and focus data.
  factory DashboardState.fromLiveData({
    required List<StudySubject> subjects,
    required List<StudyTask> tasks,
    required int focusSessionsToday,
    required int focusMinutes,
    required DateTime now,
  }) {
    final activeSubjects = [
      for (final subject in subjects)
        if (!subject.isArchived) subject,
    ];
    final activeTasks = [
      for (final task in tasks)
        if (task.status != StudyTaskStatus.archived) task,
    ];
    final today = DateTime(now.year, now.month, now.day);
    final pendingTasks = [
      for (final task in activeTasks)
        if (task.status == StudyTaskStatus.pending) task,
    ];
    final completedTodayTasks = [
      for (final task in activeTasks)
        if (task.status == StudyTaskStatus.completed &&
            task.completedAt != null &&
            _isSameDay(task.completedAt!, today))
          task,
    ];
    final dueTodayOrOverdue = [
      for (final task in pendingTasks)
        if (!DateTime(
          task.deadline.year,
          task.deadline.month,
          task.deadline.day,
        ).isAfter(today))
          task,
    ];
    final planSource = dueTodayOrOverdue.isEmpty
        ? pendingTasks
        : dueTodayOrOverdue;
    final planTasks = customMergeSort(planSource, _comparePlanTasks).take(4);
    final plan = [
      for (final task in planTasks)
        DashboardPlanItem(
          title: task.title,
          subject: _subjectName(task.subjectId, activeSubjects),
          timeLabel: _deadlineLabel(task.deadline, today),
          durationMinutes: task.estimatedMinutes,
          completed: task.status == StudyTaskStatus.completed,
        ),
      if (planSource.isEmpty)
        for (final task in customMergeSort(
          completedTodayTasks,
          _compareCompletedTasks,
        ).take(4))
          DashboardPlanItem(
            title: task.title,
            subject: _subjectName(task.subjectId, activeSubjects),
            timeLabel: 'Done',
            durationMinutes: task.estimatedMinutes,
            completed: true,
          ),
    ];
    final weeklyStudy = _weeklyStudy(
      tasks: activeTasks,
      today: today,
      focusSessionsToday: focusSessionsToday,
      focusMinutes: focusMinutes,
    );
    final completedMinutes =
        completedTodayTasks.fold<int>(
          0,
          (total, task) => total + task.estimatedMinutes,
        ) +
        (focusSessionsToday * focusMinutes);
    final dailyGoalMinutes = focusMinutes <= 0 ? 120 : focusMinutes * 4;
    final subjectProgress = [
      for (final subject in activeSubjects)
        SubjectProgressItem(
          name: subject.name,
          progress: _subjectProgress(subject.id, activeTasks),
        ),
    ];
    final sortedSubjectProgress = customMergeSort(subjectProgress, (
      first,
      second,
    ) {
      final progress = first.progress.compareTo(second.progress);
      if (progress != 0) return progress;
      return first.name.toLowerCase().compareTo(second.name.toLowerCase());
    });
    return DashboardState(
      streakDays: _studyStreak(activeTasks, today, focusSessionsToday),
      completedMinutes: completedMinutes,
      dailyGoalMinutes: dailyGoalMinutes,
      completedTasks: completedTodayTasks.length,
      totalTasks: dueTodayOrOverdue.length,
      weeklyStudy: weeklyStudy,
      plan: plan,
      subjects: sortedSubjectProgress.take(4).toList(),
    );
  }

  /// Number of consecutive study days.
  final int streakDays;

  /// Focused minutes completed today.
  final int completedMinutes;

  /// Target focused minutes for today.
  final int dailyGoalMinutes;

  /// Number of tasks completed today.
  final int completedTasks;

  /// Number of tasks planned today.
  final int totalTasks;

  /// Recent daily study totals.
  final List<StudyDay> weeklyStudy;

  /// Today's illustrative task plan.
  final List<DashboardPlanItem> plan;

  /// Current illustrative subject progress.
  final List<SubjectProgressItem> subjects;
}

/// A study total and its short day label.
class StudyDay {
  /// Creates a daily study entry.
  const StudyDay({required this.label, required this.minutes});

  /// Compact weekday label.
  final String label;

  /// Focused minutes for the day.
  final int minutes;
}

/// An illustrative task row displayed on the dashboard.
class DashboardPlanItem {
  /// Creates a dashboard plan item.
  const DashboardPlanItem({
    required this.title,
    required this.subject,
    required this.timeLabel,
    required this.durationMinutes,
    required this.completed,
  });

  /// Task title.
  final String title;

  /// Owning subject name.
  final String subject;

  /// Friendly scheduled time.
  final String timeLabel;

  /// Estimated task duration.
  final int durationMinutes;

  /// Whether the preview task is complete.
  final bool completed;
}

/// A subject name and normalized completion value.
class SubjectProgressItem {
  /// Creates a subject progress entry.
  const SubjectProgressItem({required this.name, required this.progress});

  /// Subject display name.
  final String name;

  /// Completion value between zero and one.
  final double progress;
}

int _comparePlanTasks(StudyTask first, StudyTask second) {
  final deadline = first.deadline.compareTo(second.deadline);
  if (deadline != 0) return deadline;
  final score = first.priorityScore.compareTo(second.priorityScore);
  if (score != 0) return score;
  return first.title.toLowerCase().compareTo(second.title.toLowerCase());
}

int _compareCompletedTasks(StudyTask first, StudyTask second) {
  final firstCompleted = first.completedAt ?? first.updatedAt;
  final secondCompleted = second.completedAt ?? second.updatedAt;
  final completed = secondCompleted.compareTo(firstCompleted);
  if (completed != 0) return completed;
  return first.title.toLowerCase().compareTo(second.title.toLowerCase());
}

List<StudyDay> _weeklyStudy({
  required List<StudyTask> tasks,
  required DateTime today,
  required int focusSessionsToday,
  required int focusMinutes,
}) {
  return [
    for (var offset = 6; offset >= 0; offset--)
      _studyDay(
        date: today.subtract(Duration(days: offset)),
        today: today,
        tasks: tasks,
        focusSessionsToday: focusSessionsToday,
        focusMinutes: focusMinutes,
      ),
  ];
}

StudyDay _studyDay({
  required DateTime date,
  required DateTime today,
  required List<StudyTask> tasks,
  required int focusSessionsToday,
  required int focusMinutes,
}) {
  var minutes = 0;
  for (final task in tasks) {
    if (task.status == StudyTaskStatus.completed &&
        task.completedAt != null &&
        _isSameDay(task.completedAt!, date)) {
      minutes += task.estimatedMinutes;
    }
  }
  if (_isSameDay(date, today)) {
    minutes += focusSessionsToday * focusMinutes;
  }
  return StudyDay(label: _weekdayLabel(date), minutes: minutes);
}

int _studyStreak(
  List<StudyTask> tasks,
  DateTime today,
  int focusSessionsToday,
) {
  var streak = 0;
  for (var offset = 0; offset < 365; offset++) {
    final date = today.subtract(Duration(days: offset));
    final hasFocusSession = offset == 0 && focusSessionsToday > 0;
    final hasCompletedTask = tasks.any(
      (task) =>
          task.status == StudyTaskStatus.completed &&
          task.completedAt != null &&
          _isSameDay(task.completedAt!, date),
    );
    if (!hasFocusSession && !hasCompletedTask) break;
    streak++;
  }
  return streak;
}

double _subjectProgress(String subjectId, List<StudyTask> tasks) {
  var total = 0;
  var completed = 0;
  for (final task in tasks) {
    if (task.subjectId != subjectId) continue;
    total++;
    if (task.status == StudyTaskStatus.completed) completed++;
  }
  if (total == 0) return 0;
  return completed / total;
}

String _subjectName(String id, List<StudySubject> subjects) {
  for (final subject in subjects) {
    if (subject.id == id) return subject.name;
  }
  return 'Unknown subject';
}

String _deadlineLabel(DateTime deadline, DateTime today) {
  final date = DateTime(deadline.year, deadline.month, deadline.day);
  final days = date.difference(today).inDays;
  if (days < 0) return 'Overdue';
  if (days == 0) return 'Today';
  if (days == 1) return 'Tomorrow';
  if (days <= 6) return _weekdayLabel(date);
  return '${_monthLabel(date.month)} ${date.day}';
}

String _weekdayLabel(DateTime date) {
  const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  return labels[date.weekday - 1];
}

String _monthLabel(int month) {
  const labels = [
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
  return labels[month - 1];
}

bool _isSameDay(DateTime first, DateTime second) =>
    first.year == second.year &&
    first.month == second.month &&
    first.day == second.day;
