import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyflow_ai/features/subjects/application/subjects_controller.dart';
import 'package:studyflow_ai/features/subjects/data/models/subject_record_mapper.dart';
import 'package:studyflow_ai/features/subjects/domain/entities/study_subject.dart';
import 'package:studyflow_ai/features/subjects/domain/repositories/subject_repository.dart';

void main() {
  group('SubjectRecordMapper', () {
    test('round-trips every persisted field', () {
      final subject = StudySubject(
        id: 'subject-1',
        name: 'Algorithms',
        description: 'Analysis and design',
        colorValue: 0xFF7667F5,
        importance: 5,
        examDate: DateTime(2026, 9, 20),
        createdAt: DateTime(2026, 6, 1, 10),
        updatedAt: DateTime(2026, 6, 2, 11),
        isArchived: false,
      );

      final restored = SubjectRecordMapper.fromMap(
        SubjectRecordMapper.toMap(subject),
      );

      expect(restored.id, subject.id);
      expect(restored.name, subject.name);
      expect(restored.description, subject.description);
      expect(restored.colorValue, subject.colorValue);
      expect(restored.importance, subject.importance);
      expect(restored.examDate, subject.examDate);
      expect(restored.createdAt, subject.createdAt);
      expect(restored.updatedAt, subject.updatedAt);
      expect(restored.isArchived, isFalse);
    });
  });

  group('SubjectsController', () {
    late _MemorySubjectRepository repository;
    late ProviderContainer container;

    setUp(() {
      repository = _MemorySubjectRepository();
      container = ProviderContainer(
        overrides: [subjectRepositoryProvider.overrideWithValue(repository)],
      );
    });

    tearDown(() => container.dispose());

    test('creates, updates, and archives a subject', () async {
      await container.read(subjectsControllerProvider.future);
      const initialDraft = SubjectDraft(
        name: 'Data Structures',
        description: 'Trees and graphs',
        colorValue: 0xFF7667F5,
        importance: 5,
        examDate: null,
      );

      await container
          .read(subjectsControllerProvider.notifier)
          .create(initialDraft);
      var subjects = container.read(subjectsControllerProvider).requireValue;
      expect(subjects, hasLength(1));
      expect(subjects.single.name, 'Data Structures');

      final created = subjects.single;
      const editedDraft = SubjectDraft(
        name: 'Advanced Data Structures',
        description: 'Balanced trees and graphs',
        colorValue: 0xFF20B486,
        importance: 4,
        examDate: null,
      );
      await container
          .read(subjectsControllerProvider.notifier)
          .updateSubject(created, editedDraft);
      subjects = container.read(subjectsControllerProvider).requireValue;
      expect(subjects.single.name, 'Advanced Data Structures');
      expect(subjects.single.importance, 4);

      await container
          .read(subjectsControllerProvider.notifier)
          .archive(subjects.single);
      subjects = container.read(subjectsControllerProvider).requireValue;
      expect(subjects, isEmpty);
      expect((await repository.getAll()).single.isArchived, isTrue);
    });
  });
}

class _MemorySubjectRepository implements SubjectRepository {
  final Map<String, StudySubject> _subjects = {};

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
