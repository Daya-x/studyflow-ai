/// A framework-independent academic subject.
class StudySubject {
  /// Creates a subject.
  const StudySubject({
    required this.id,
    required this.name,
    required this.description,
    required this.colorValue,
    required this.importance,
    required this.examDate,
    required this.createdAt,
    required this.updatedAt,
    required this.isArchived,
  });

  /// Stable application-generated identifier.
  final String id;

  /// Subject display name.
  final String name;

  /// Optional learning context.
  final String description;

  /// ARGB color value selected by the student.
  final int colorValue;

  /// Importance from one to five.
  final int importance;

  /// Optional scheduled examination date.
  final DateTime? examDate;

  /// Creation timestamp.
  final DateTime createdAt;

  /// Last modification timestamp.
  final DateTime updatedAt;

  /// Whether the subject is hidden from active study views.
  final bool isArchived;

  /// Creates a modified immutable copy.
  StudySubject copyWith({
    String? name,
    String? description,
    int? colorValue,
    int? importance,
    DateTime? examDate,
    bool clearExamDate = false,
    DateTime? updatedAt,
    bool? isArchived,
  }) {
    return StudySubject(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      colorValue: colorValue ?? this.colorValue,
      importance: importance ?? this.importance,
      examDate: clearExamDate ? null : examDate ?? this.examDate,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isArchived: isArchived ?? this.isArchived,
    );
  }
}
