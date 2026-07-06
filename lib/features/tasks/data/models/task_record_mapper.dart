import 'package:studyflow_ai/features/tasks/domain/entities/study_task.dart';

/// Converts study tasks to and from Hive-safe maps.
abstract final class TaskRecordMapper {
  /// Serializes a task.
  static Map<String, Object?> toMap(StudyTask task) {
    return {
      'id': task.id,
      'subjectId': task.subjectId,
      'topicId': task.topicId,
      'title': task.title,
      'description': task.description,
      'deadline': task.deadline.toIso8601String(),
      'estimatedMinutes': task.estimatedMinutes,
      'difficulty': task.difficulty,
      'confidence': task.confidence,
      'examWeight': task.examWeight,
      'status': task.status.name,
      'priorityScore': task.priorityScore,
      'createdAt': task.createdAt.toIso8601String(),
      'updatedAt': task.updatedAt.toIso8601String(),
      'completedAt': task.completedAt?.toIso8601String(),
    };
  }

  /// Restores a task.
  static StudyTask fromMap(Map<dynamic, dynamic> map) {
    final statusName = map['status'] as String;
    final completedAt = map['completedAt'] as String?;
    return StudyTask(
      id: map['id'] as String,
      subjectId: map['subjectId'] as String,
      topicId: map['topicId'] as String?,
      title: map['title'] as String,
      description: map['description'] as String? ?? '',
      deadline: DateTime.parse(map['deadline'] as String),
      estimatedMinutes: map['estimatedMinutes'] as int,
      difficulty: map['difficulty'] as int,
      confidence: map['confidence'] as int,
      examWeight: map['examWeight'] as int? ?? 3,
      status: StudyTaskStatus.values.firstWhere(
        (status) => status.name == statusName,
      ),
      priorityScore: (map['priorityScore'] as num).toDouble(),
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
      completedAt: completedAt == null ? null : DateTime.parse(completedAt),
    );
  }
}
