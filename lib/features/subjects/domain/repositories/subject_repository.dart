import 'package:studyflow_ai/features/subjects/domain/entities/study_subject.dart';

/// Persistence contract for academic subjects.
abstract interface class SubjectRepository {
  /// Returns all subject records, including archived entries.
  Future<List<StudySubject>> getAll();

  /// Inserts or replaces a subject.
  Future<void> save(StudySubject subject);

  /// Permanently removes a subject by identifier.
  Future<void> delete(String id);
}
