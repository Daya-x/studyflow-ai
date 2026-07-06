/// A directed prerequisite relationship between two topics.
class TopicDependency {
  /// Creates a prerequisite edge.
  const TopicDependency({
    required this.id,
    required this.subjectId,
    required this.prerequisiteTopicId,
    required this.dependentTopicId,
  });

  /// Stable dependency identifier.
  final String id;

  /// Owning subject identifier.
  final String subjectId;

  /// Topic that must be learned first.
  final String prerequisiteTopicId;

  /// Topic unlocked by the prerequisite.
  final String dependentTopicId;
}
