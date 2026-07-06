import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:studyflow_ai/core/database/hive_boxes.dart';
import 'package:studyflow_ai/features/subjects/data/repositories/hive_subject_repository.dart';
import 'package:studyflow_ai/features/subjects/domain/entities/study_subject.dart';
import 'package:studyflow_ai/features/subjects/domain/repositories/subject_repository.dart';

/// Supplies the subject persistence implementation.
final subjectRepositoryProvider = Provider<SubjectRepository>(
  (ref) => HiveSubjectRepository(Hive.box<dynamic>(HiveBoxes.subjects)),
);

/// Exposes active subjects and coordinates persistence operations.
final subjectsControllerProvider =
    AsyncNotifierProvider<SubjectsController, List<StudySubject>>(
      SubjectsController.new,
    );

/// Application controller for the Subjects feature.
class SubjectsController extends AsyncNotifier<List<StudySubject>> {
  SubjectRepository get _repository => ref.read(subjectRepositoryProvider);

  @override
  Future<List<StudySubject>> build() => _loadActive();

  /// Creates and persists a new subject.
  Future<void> create(SubjectDraft draft) async {
    final now = DateTime.now();
    final subject = StudySubject(
      id: 'subject-${now.microsecondsSinceEpoch}',
      name: draft.name.trim(),
      description: draft.description.trim(),
      colorValue: draft.colorValue,
      importance: draft.importance,
      examDate: draft.examDate,
      createdAt: now,
      updatedAt: now,
      isArchived: false,
    );
    await _mutate(() => _repository.save(subject));
  }

  /// Updates an existing subject while preserving its identity.
  Future<void> updateSubject(StudySubject subject, SubjectDraft draft) async {
    final updated = subject.copyWith(
      name: draft.name.trim(),
      description: draft.description.trim(),
      colorValue: draft.colorValue,
      importance: draft.importance,
      examDate: draft.examDate,
      clearExamDate: draft.examDate == null,
      updatedAt: DateTime.now(),
    );
    await _mutate(() => _repository.save(updated));
  }

  /// Archives a subject without destroying its data.
  Future<void> archive(StudySubject subject) async {
    final archived = subject.copyWith(
      isArchived: true,
      updatedAt: DateTime.now(),
    );
    await _mutate(() => _repository.save(archived));
  }

  Future<List<StudySubject>> _loadActive() async {
    final subjects = await _repository.getAll();
    return [
      for (final subject in subjects)
        if (!subject.isArchived) subject,
    ];
  }

  Future<void> _mutate(Future<void> Function() operation) async {
    final previous = state;
    state = const AsyncLoading();
    try {
      await operation();
      state = AsyncData(await _loadActive());
    } catch (error, stackTrace) {
      state = previous;
      Error.throwWithStackTrace(error, stackTrace);
    }
  }
}

/// Validated input used to create or update a subject.
class SubjectDraft {
  /// Creates a subject draft.
  const SubjectDraft({
    required this.name,
    required this.description,
    required this.colorValue,
    required this.importance,
    required this.examDate,
  });

  /// Subject name.
  final String name;

  /// Optional description.
  final String description;

  /// Selected ARGB color value.
  final int colorValue;

  /// Importance from one to five.
  final int importance;

  /// Optional exam date.
  final DateTime? examDate;
}
