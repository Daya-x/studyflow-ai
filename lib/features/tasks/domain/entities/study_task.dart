/// Lifecycle states for a study task.
enum StudyTaskStatus {
  /// Work that remains actionable.
  pending,

  /// Work completed by the student.
  completed,

  /// Soft-deleted work hidden from active views.
  archived,
}

/// A persisted unit of planned study work.
class StudyTask {
  /// Creates a study task.
  const StudyTask({
    required this.id,
    required this.subjectId,
    required this.topicId,
    required this.title,
    required this.description,
    required this.deadline,
    required this.estimatedMinutes,
    required this.difficulty,
    required this.confidence,
    required this.examWeight,
    required this.status,
    required this.priorityScore,
    required this.createdAt,
    required this.updatedAt,
    required this.completedAt,
  });

  /// Stable task identifier.
  final String id;

  /// Owning subject identifier.
  final String subjectId;

  /// Optional related topic identifier.
  final String? topicId;

  /// Task title.
  final String title;

  /// Optional task notes.
  final String description;

  /// Required completion deadline.
  final DateTime deadline;

  /// Estimated focused minutes.
  final int estimatedMinutes;

  /// Difficulty from one to five.
  final int difficulty;

  /// Confidence from zero to one hundred.
  final int confidence;

  /// Exam contribution from one to five, reserved for Phase 9 intelligence.
  final int examWeight;

  /// Current task lifecycle state.
  final StudyTaskStatus status;

  /// Explainable min-heap score where lower means more urgent.
  final double priorityScore;

  /// Creation timestamp.
  final DateTime createdAt;

  /// Last modification timestamp.
  final DateTime updatedAt;

  /// Completion timestamp when completed.
  final DateTime? completedAt;

  /// Creates a modified immutable copy.
  StudyTask copyWith({
    String? subjectId,
    String? topicId,
    bool clearTopicId = false,
    String? title,
    String? description,
    DateTime? deadline,
    int? estimatedMinutes,
    int? difficulty,
    int? confidence,
    int? examWeight,
    StudyTaskStatus? status,
    double? priorityScore,
    DateTime? updatedAt,
    DateTime? completedAt,
    bool clearCompletedAt = false,
  }) {
    return StudyTask(
      id: id,
      subjectId: subjectId ?? this.subjectId,
      topicId: clearTopicId ? null : topicId ?? this.topicId,
      title: title ?? this.title,
      description: description ?? this.description,
      deadline: deadline ?? this.deadline,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
      difficulty: difficulty ?? this.difficulty,
      confidence: confidence ?? this.confidence,
      examWeight: examWeight ?? this.examWeight,
      status: status ?? this.status,
      priorityScore: priorityScore ?? this.priorityScore,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      completedAt: clearCompletedAt ? null : completedAt ?? this.completedAt,
    );
  }
}
