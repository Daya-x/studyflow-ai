import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:studyflow_ai/core/algorithms/study_priority_score.dart';
import 'package:studyflow_ai/core/data_structures/custom_min_heap.dart';
import 'package:studyflow_ai/core/data_structures/custom_stack.dart';
import 'package:studyflow_ai/core/database/hive_boxes.dart';
import 'package:studyflow_ai/features/subjects/application/subjects_controller.dart';
import 'package:studyflow_ai/features/subjects/domain/entities/study_subject.dart';
import 'package:studyflow_ai/features/tasks/data/repositories/hive_task_repository.dart';
import 'package:studyflow_ai/features/tasks/domain/entities/study_task.dart';
import 'package:studyflow_ai/features/tasks/domain/repositories/task_repository.dart';

/// Supplies the task persistence implementation.
final taskRepositoryProvider = Provider<TaskRepository>(
  (ref) => HiveTaskRepository(Hive.box<dynamic>(HiveBoxes.tasks)),
);

/// Exposes active tasks, heap recommendations, and history availability.
final taskManagerControllerProvider =
    AsyncNotifierProvider<TaskManagerController, TaskManagerState>(
      TaskManagerController.new,
    );

/// Coordinates persisted task mutations and reversible history.
class TaskManagerController extends AsyncNotifier<TaskManagerState> {
  late CustomStack<_TaskHistoryEntry> _undoStack;
  late CustomStack<_TaskHistoryEntry> _redoStack;

  TaskRepository get _repository => ref.read(taskRepositoryProvider);

  @override
  Future<TaskManagerState> build() async {
    _undoStack = CustomStack();
    _redoStack = CustomStack();
    return _loadState();
  }

  /// Creates, scores, persists, and records a task.
  Future<void> create(TaskDraft draft) async {
    final now = DateTime.now();
    final score = await _calculateScore(draft);
    final task = StudyTask(
      id: 'task-${now.microsecondsSinceEpoch}',
      subjectId: draft.subjectId,
      topicId: draft.topicId,
      title: draft.title.trim(),
      description: draft.description.trim(),
      deadline: draft.deadline,
      estimatedMinutes: draft.estimatedMinutes,
      difficulty: draft.difficulty,
      confidence: draft.confidence,
      examWeight: draft.examWeight,
      status: StudyTaskStatus.pending,
      priorityScore: score,
      createdAt: now,
      updatedAt: now,
      completedAt: null,
    );
    await _commit(_TaskHistoryEntry(before: null, after: task));
  }

  /// Updates and re-scores an existing task.
  Future<void> updateTask(StudyTask task, TaskDraft draft) async {
    final score = await _calculateScore(draft);
    final updated = task.copyWith(
      subjectId: draft.subjectId,
      topicId: draft.topicId,
      clearTopicId: draft.topicId == null,
      title: draft.title.trim(),
      description: draft.description.trim(),
      deadline: draft.deadline,
      estimatedMinutes: draft.estimatedMinutes,
      difficulty: draft.difficulty,
      confidence: draft.confidence,
      examWeight: draft.examWeight,
      priorityScore: score,
      updatedAt: DateTime.now(),
    );
    await _commit(_TaskHistoryEntry(before: task, after: updated));
  }

  /// Toggles completion while preserving a reversible snapshot.
  Future<void> toggleCompleted(StudyTask task) async {
    final completing = task.status != StudyTaskStatus.completed;
    final updated = task.copyWith(
      status: completing ? StudyTaskStatus.completed : StudyTaskStatus.pending,
      completedAt: completing ? DateTime.now() : null,
      clearCompletedAt: !completing,
      updatedAt: DateTime.now(),
    );
    await _commit(_TaskHistoryEntry(before: task, after: updated));
  }

  /// Soft-archives a task.
  Future<void> archive(StudyTask task) async {
    final archived = task.copyWith(
      status: StudyTaskStatus.archived,
      updatedAt: DateTime.now(),
    );
    await _commit(_TaskHistoryEntry(before: task, after: archived));
  }

  /// Reverses the latest mutation using the custom undo stack.
  Future<void> undo() async {
    final entry = _undoStack.pop();
    if (entry == null) return;
    state = const AsyncLoading();
    if (entry.before == null) {
      await _repository.delete(entry.after.id);
    } else {
      await _repository.save(entry.before!);
    }
    _redoStack.push(entry);
    state = AsyncData(await _loadState());
  }

  /// Reapplies the latest undone mutation using the custom redo stack.
  Future<void> redo() async {
    final entry = _redoStack.pop();
    if (entry == null) return;
    state = const AsyncLoading();
    await _repository.save(entry.after);
    _undoStack.push(entry);
    state = AsyncData(await _loadState());
  }

  Future<void> _commit(_TaskHistoryEntry entry) async {
    state = const AsyncLoading();
    try {
      await _repository.save(entry.after);
      _undoStack.push(entry);
      _redoStack.clear();
      state = AsyncData(await _loadState());
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }

  Future<TaskManagerState> _loadState() async {
    final allTasks = await _repository.getAll();
    final activeTasks = [
      for (final task in allTasks)
        if (task.status != StudyTaskStatus.archived) task,
    ];
    final heap = CustomMinHeap<StudyTask>();
    for (final task in activeTasks) {
      if (task.status == StudyTaskStatus.pending) {
        heap.insert(id: task.id, value: task, priority: task.priorityScore);
      }
    }
    return TaskManagerState(
      tasks: activeTasks,
      recommendedTask: heap.peek()?.value,
      heapLevelOrder: heap.levelOrderSnapshot(),
      heapInvariantsValid: heap.validateInvariants(),
      canUndo: !_undoStack.isEmpty,
      canRedo: !_redoStack.isEmpty,
    );
  }

  Future<double> _calculateScore(TaskDraft draft) async {
    final subjects = await ref.read(subjectRepositoryProvider).getAll();
    StudySubject? subject;
    for (final candidate in subjects) {
      if (candidate.id == draft.subjectId) {
        subject = candidate;
        break;
      }
    }
    final now = DateTime.now();
    final factors = StudyPriorityFactors(
      daysUntilExam: subject?.examDate == null
          ? 120
          : _daysUntil(now, subject!.examDate!),
      daysUntilDeadline: _daysUntil(now, draft.deadline),
      difficulty: draft.difficulty,
      confidence: draft.confidence,
      subjectImportance: subject?.importance ?? 3,
      estimatedMinutes: draft.estimatedMinutes,
    );
    return StudyPriorityScore.calculate(factors).total;
  }

  int _daysUntil(DateTime from, DateTime to) {
    final fromDate = DateTime(from.year, from.month, from.day);
    final toDate = DateTime(to.year, to.month, to.day);
    final days = toDate.difference(fromDate).inDays;
    return days < 0 ? 0 : days;
  }
}

/// Immutable task screen state.
class TaskManagerState {
  /// Creates task manager state.
  const TaskManagerState({
    required this.tasks,
    required this.recommendedTask,
    required this.heapLevelOrder,
    required this.heapInvariantsValid,
    required this.canUndo,
    required this.canRedo,
  });

  /// Active pending and completed tasks.
  final List<StudyTask> tasks;

  /// Current minimum pending task.
  final StudyTask? recommendedTask;

  /// Internal heap representation for algorithm inspection.
  final List<MinHeapEntry<StudyTask>> heapLevelOrder;

  /// Whether the integrated heap invariants hold.
  final bool heapInvariantsValid;

  /// Whether undo history exists.
  final bool canUndo;

  /// Whether redo history exists.
  final bool canRedo;
}

/// Validated input for task creation or editing.
class TaskDraft {
  /// Creates a task draft.
  const TaskDraft({
    required this.subjectId,
    required this.topicId,
    required this.title,
    required this.description,
    required this.deadline,
    required this.estimatedMinutes,
    required this.difficulty,
    required this.confidence,
    required this.examWeight,
  });

  /// Owning subject identifier.
  final String subjectId;

  /// Optional topic identifier.
  final String? topicId;

  /// Task title.
  final String title;

  /// Optional notes.
  final String description;

  /// Required deadline.
  final DateTime deadline;

  /// Estimated focused minutes.
  final int estimatedMinutes;

  /// Difficulty from one to five.
  final int difficulty;

  /// Confidence from zero to one hundred.
  final int confidence;

  /// Exam contribution from one to five.
  final int examWeight;
}

class _TaskHistoryEntry {
  const _TaskHistoryEntry({required this.before, required this.after});

  final StudyTask? before;
  final StudyTask after;
}
