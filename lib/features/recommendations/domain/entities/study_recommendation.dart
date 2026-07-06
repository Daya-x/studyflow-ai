/// Confidence bands for a rule-based recommendation.
enum RecommendationConfidence {
  /// Limited contextual evidence was available.
  low,

  /// Most contextual evidence was available.
  medium,

  /// Rich task, topic, prerequisite, and history evidence was available.
  high,
}

/// One explainable recommendation produced by the engine.
class StudyRecommendation {
  /// Creates a study recommendation.
  const StudyRecommendation({
    required this.taskId,
    required this.topicId,
    required this.title,
    required this.subjectName,
    required this.recommendedMinutes,
    required this.priorityScore,
    required this.confidence,
    required this.reasons,
    required this.blockedCandidateCount,
  });

  /// Recommended task identifier.
  final String taskId;

  /// Related topic identifier when available.
  final String? topicId;

  /// Recommended task or topic title.
  final String title;

  /// Human-readable subject name.
  final String subjectName;

  /// Suggested focused-study duration.
  final int recommendedMinutes;

  /// Composite score where lower values indicate stronger urgency.
  final double priorityScore;

  /// Confidence in the available evidence.
  final RecommendationConfidence confidence;

  /// Human-readable reasons supporting the selection.
  final List<String> reasons;

  /// Tasks excluded because prerequisites were incomplete.
  final int blockedCandidateCount;
}
