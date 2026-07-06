import 'package:hive/hive.dart';
import 'package:studyflow_ai/features/tasks/data/models/task_record_mapper.dart';
import 'package:studyflow_ai/features/tasks/domain/entities/study_task.dart';
import 'package:studyflow_ai/features/tasks/domain/repositories/task_repository.dart';

/// Hive implementation of task persistence.
class HiveTaskRepository implements TaskRepository {
  /// Creates a repository around an open task box.
  const HiveTaskRepository(this._box);

  final Box<dynamic> _box;

  @override
  Future<void> delete(String id) => _box.delete(id);

  @override
  Future<List<StudyTask>> getAll() async {
    return [
      for (final value in _box.values)
        TaskRecordMapper.fromMap(value as Map<dynamic, dynamic>),
    ];
  }

  @override
  Future<void> save(StudyTask task) {
    return _box.put(task.id, TaskRecordMapper.toMap(task));
  }
}
