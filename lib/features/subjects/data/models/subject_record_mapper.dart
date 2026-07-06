import 'package:studyflow_ai/features/subjects/domain/entities/study_subject.dart';

/// Converts between Hive-safe maps and domain subjects.
abstract final class SubjectRecordMapper {
  /// Serializes a subject without coupling the entity to Hive annotations.
  static Map<String, Object?> toMap(StudySubject subject) {
    return {
      'id': subject.id,
      'name': subject.name,
      'description': subject.description,
      'colorValue': subject.colorValue,
      'importance': subject.importance,
      'examDate': subject.examDate?.toIso8601String(),
      'createdAt': subject.createdAt.toIso8601String(),
      'updatedAt': subject.updatedAt.toIso8601String(),
      'isArchived': subject.isArchived,
    };
  }

  /// Restores a subject from a persisted map.
  static StudySubject fromMap(Map<dynamic, dynamic> map) {
    final examDate = map['examDate'] as String?;
    return StudySubject(
      id: map['id'] as String,
      name: map['name'] as String,
      description: map['description'] as String? ?? '',
      colorValue: map['colorValue'] as int,
      importance: map['importance'] as int,
      examDate: examDate == null ? null : DateTime.parse(examDate),
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
      isArchived: map['isArchived'] as bool? ?? false,
    );
  }
}
