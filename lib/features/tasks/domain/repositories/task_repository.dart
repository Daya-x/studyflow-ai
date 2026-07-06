import 'package:studyflow_ai/features/tasks/domain/entities/study_task.dart';

/// Persistence contract for study tasks.
abstract interface class TaskRepository {
  /// Returns all task records, including archived entries.
  Future<List<StudyTask>> getAll();

  /// Inserts or replaces a task.
  Future<void> save(StudyTask task);

  /// Permanently removes a task, used to undo task creation.
  Future<void> delete(String id);
}
