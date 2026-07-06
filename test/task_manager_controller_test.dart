import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyflow_ai/features/subjects/application/subjects_controller.dart';
import 'package:studyflow_ai/features/subjects/domain/entities/study_subject.dart';
import 'package:studyflow_ai/features/subjects/domain/repositories/subject_repository.dart';
import 'package:studyflow_ai/features/tasks/application/task_manager_controller.dart';
import 'package:studyflow_ai/features/tasks/data/models/task_record_mapper.dart';
import 'package:studyflow_ai/features/tasks/domain/entities/study_task.dart';
import 'package:studyflow_ai/features/tasks/domain/repositories/task_repository.dart';

void main() {
  test('task maps round-trip persisted fields', () {
    final task = StudyTask(
      id: 'task-1',
      subjectId: 'subject-1',
      topicId: 'topic-1',
      title: 'Practice heaps',
      description: 'Insert and delete-min',
      deadline: DateTime(2026, 7, 2),
      estimatedMinutes: 45,
      difficulty: 5,
      confidence: 30,
      examWeight: 5,
      status: StudyTaskStatus.pending,
      priorityScore: 22.4,
      createdAt: DateTime(2026, 6, 29),
      updatedAt: DateTime(2026, 6, 29),
      completedAt: null,
    );

    final restored = TaskRecordMapper.fromMap(TaskRecordMapper.toMap(task));
    expect(restored.id, task.id);
    expect(restored.topicId, task.topicId);
    expect(restored.deadline, task.deadline);
    expect(restored.priorityScore, task.priorityScore);
    expect(restored.status, StudyTaskStatus.pending);
  });

  test('heap recommendation follows completion, undo, and redo', () async {
    final tasks = _MemoryTaskRepository();
    final subjects = _MemorySubjectRepository([
      StudySubject(
        id: 'subject-1',
        name: 'Algorithms',
        description: '',
        colorValue: 0xFF7667F5,
        importance: 5,
        examDate: DateTime.now().add(const Duration(days: 5)),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        isArchived: false,
      ),
    ]);
    final container = ProviderContainer(
      overrides: [
        taskRepositoryProvider.overrideWithValue(tasks),
        subjectRepositoryProvider.overrideWithValue(subjects),
      ],
    );
    addTearDown(container.dispose);
    await container.read(taskManagerControllerProvider.future);
    final controller = container.read(taskManagerControllerProvider.notifier);

    await controller.create(
      TaskDraft(
        subjectId: 'subject-1',
        topicId: null,
        title: 'Urgent heap practice',
        description: '',
        deadline: DateTime.now(),
        estimatedMinutes: 30,
        difficulty: 5,
        confidence: 10,
        examWeight: 5,
      ),
    );
    await controller.create(
      TaskDraft(
        subjectId: 'subject-1',
        topicId: null,
        title: 'Relaxed reading',
        description: '',
        deadline: DateTime.now().add(const Duration(days: 20)),
        estimatedMinutes: 30,
        difficulty: 1,
        confidence: 90,
        examWeight: 2,
      ),
    );
    var state = container.read(taskManagerControllerProvider).requireValue;
    expect(state.recommendedTask?.title, 'Urgent heap practice');
    expect(state.heapInvariantsValid, isTrue);

    final urgent = state.recommendedTask!;
    await controller.toggleCompleted(urgent);
    state = container.read(taskManagerControllerProvider).requireValue;
    expect(state.recommendedTask?.title, 'Relaxed reading');
    expect(state.canUndo, isTrue);

    await controller.undo();
    state = container.read(taskManagerControllerProvider).requireValue;
    expect(state.recommendedTask?.title, 'Urgent heap practice');
    expect(state.canRedo, isTrue);

    await controller.redo();
    state = container.read(taskManagerControllerProvider).requireValue;
    expect(state.recommendedTask?.title, 'Relaxed reading');
    expect(state.heapInvariantsValid, isTrue);
  });
}

class _MemoryTaskRepository implements TaskRepository {
  final Map<String, StudyTask> _tasks = {};

  @override
  Future<void> delete(String id) async {
    _tasks.remove(id);
  }

  @override
  Future<List<StudyTask>> getAll() async => _tasks.values.toList();

  @override
  Future<void> save(StudyTask task) async {
    _tasks[task.id] = task;
  }
}

class _MemorySubjectRepository implements SubjectRepository {
  _MemorySubjectRepository(List<StudySubject> subjects)
    : _subjects = {for (final subject in subjects) subject.id: subject};

  final Map<String, StudySubject> _subjects;

  @override
  Future<void> delete(String id) async {
    _subjects.remove(id);
  }

  @override
  Future<List<StudySubject>> getAll() async => _subjects.values.toList();

  @override
  Future<void> save(StudySubject subject) async {
    _subjects[subject.id] = subject;
  }
}
