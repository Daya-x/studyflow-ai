import 'package:hive/hive.dart';
import 'package:studyflow_ai/features/subjects/data/models/subject_record_mapper.dart';
import 'package:studyflow_ai/features/subjects/domain/entities/study_subject.dart';
import 'package:studyflow_ai/features/subjects/domain/repositories/subject_repository.dart';

/// Persists subjects as version-friendly maps in a Hive box.
class HiveSubjectRepository implements SubjectRepository {
  /// Creates a repository around an already-open box.
  const HiveSubjectRepository(this._box);

  final Box<dynamic> _box;

  @override
  Future<void> delete(String id) => _box.delete(id);

  @override
  Future<List<StudySubject>> getAll() async {
    return [
      for (final value in _box.values)
        SubjectRecordMapper.fromMap(value as Map<dynamic, dynamic>),
    ];
  }

  @override
  Future<void> save(StudySubject subject) {
    return _box.put(subject.id, SubjectRecordMapper.toMap(subject));
  }
}
