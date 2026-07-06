/// A learning topic that belongs to one academic subject.
class StudyTopic {
  /// Creates a topic.
  const StudyTopic({
    required this.id,
    required this.subjectId,
    required this.title,
    required this.description,
    required this.difficulty,
    required this.confidence,
    required this.estimatedMinutes,
    required this.completionPercentage,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Stable topic identifier.
  final String id;

  /// Identifier of the owning subject.
  final String subjectId;

  /// Topic display title.
  final String title;

  /// Optional learning notes.
  final String description;

  /// Difficulty from one to five.
  final int difficulty;

  /// Student confidence from zero to one hundred.
  final int confidence;

  /// Estimated study duration.
  final int estimatedMinutes;

  /// Completion percentage from zero to one hundred.
  final int completionPercentage;

  /// Creation timestamp.
  final DateTime createdAt;

  /// Last modification timestamp.
  final DateTime updatedAt;
}
