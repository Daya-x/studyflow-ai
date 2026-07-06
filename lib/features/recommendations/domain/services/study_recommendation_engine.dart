import 'package:studyflow_ai/features/recommendations/domain/entities/study_recommendation.dart';

/// Replaceable recommendation-engine contract.
abstract interface class StudyRecommendationEngine {
  /// Selects the strongest prerequisite-ready study candidate.
  StudyRecommendation? recommend(RecommendationContext context);
}

/// Immutable input for one recommendation run.
class RecommendationContext {
  /// Creates recommendation context.
  const RecommendationContext({required this.candidates});

  /// Pending study candidates.
  final List<RecommendationCandidate> candidates;
}

/// A normalized candidate consumed by any recommendation implementation.
class RecommendationCandidate {
  /// Creates a candidate.
  const RecommendationCandidate({
    required this.taskId,
    required this.topicId,
    required this.title,
    required this.subjectName,
    required this.daysUntilDeadline,
    required this.daysUntilExam,
    required this.difficulty,
    required this.confidence,
    required this.examWeight,
    required this.estimatedMinutes,
    required this.existingPriorityScore,
    required this.topicCompletionPercentage,
    required this.completedTopicsInSubject,
    required this.recentStudyMinutes,
    required this.prerequisitesReady,
    required this.hasTopicContext,
  });

  /// Task identifier.
  final String taskId;

  /// Optional topic identifier.
  final String? topicId;

  /// Candidate title.
  final String title;

  /// Resolved subject name.
  final String subjectName;

  /// Non-negative remaining deadline days.
  final int daysUntilDeadline;

  /// Non-negative remaining exam days.
  final int daysUntilExam;

  /// Difficulty from one to five.
  final int difficulty;

  /// Combined task/topic confidence from zero to one hundred.
  final int confidence;

  /// Exam contribution from one to five.
  final int examWeight;

  /// Estimated task duration.
  final int estimatedMinutes;

  /// Existing six-factor task priority.
  final double existingPriorityScore;

  /// Related topic completion percentage.
  final int topicCompletionPercentage;

  /// Completed topics in the owning subject.
  final int completedTopicsInSubject;

  /// Recently completed task minutes in the owning subject.
  final int recentStudyMinutes;

  /// Whether all direct prerequisites are complete.
  final bool prerequisitesReady;

  /// Whether a related topic supplied richer context.
  final bool hasTopicContext;
}
