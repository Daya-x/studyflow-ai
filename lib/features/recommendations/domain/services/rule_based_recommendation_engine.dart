import 'package:studyflow_ai/core/data_structures/custom_min_heap.dart';
import 'package:studyflow_ai/features/recommendations/domain/entities/study_recommendation.dart';
import 'package:studyflow_ai/features/recommendations/domain/services/study_recommendation_engine.dart';

/// Explainable initial implementation of [StudyRecommendationEngine].
///
/// Prerequisite-blocked work is excluded. Eligible candidates are inserted
/// into the custom min heap using a composite score of urgency, difficulty,
/// confidence, exam weight, existing priority, topic completion, and recent
/// study balance.
///
/// Time: O(n log n), dominated by heap insertion.
/// Space: O(n).
class RuleBasedRecommendationEngine implements StudyRecommendationEngine {
  /// Creates the rule-based engine.
  const RuleBasedRecommendationEngine();

  @override
  StudyRecommendation? recommend(RecommendationContext context) {
    final heap = CustomMinHeap<_ScoredCandidate>();
    var blockedCount = 0;
    for (final candidate in context.candidates) {
      if (!candidate.prerequisitesReady) {
        blockedCount++;
        continue;
      }
      final scored = _score(candidate);
      heap.insert(id: candidate.taskId, value: scored, priority: scored.score);
    }
    final selected = heap.peek()?.value;
    if (selected == null) return null;
    final candidate = selected.candidate;
    return StudyRecommendation(
      taskId: candidate.taskId,
      topicId: candidate.topicId,
      title: candidate.title,
      subjectName: candidate.subjectName,
      recommendedMinutes: _duration(candidate),
      priorityScore: selected.score,
      confidence: _confidence(candidate),
      reasons: _reasons(candidate),
      blockedCandidateCount: blockedCount,
    );
  }

  _ScoredCandidate _score(RecommendationCandidate candidate) {
    final score =
        candidate.daysUntilDeadline.clamp(0, 30) * 3.0 +
        candidate.daysUntilExam.clamp(0, 60) * 1.0 +
        (5 - candidate.difficulty) * 8.0 +
        candidate.confidence * 0.20 +
        (5 - candidate.examWeight) * 10.0 +
        candidate.existingPriorityScore * 0.15 +
        candidate.topicCompletionPercentage * 0.10 +
        candidate.recentStudyMinutes * 0.05;
    return _ScoredCandidate(candidate: candidate, score: score);
  }

  int _duration(RecommendationCandidate candidate) {
    var duration = candidate.estimatedMinutes;
    if (candidate.confidence < 40) duration += 10;
    if (candidate.difficulty >= 4) duration += 10;
    return duration.clamp(25, 90);
  }

  RecommendationConfidence _confidence(RecommendationCandidate candidate) {
    if (candidate.hasTopicContext && candidate.recentStudyMinutes > 0) {
      return RecommendationConfidence.high;
    }
    if (candidate.hasTopicContext || candidate.recentStudyMinutes > 0) {
      return RecommendationConfidence.medium;
    }
    return RecommendationConfidence.low;
  }

  List<String> _reasons(RecommendationCandidate candidate) {
    final reasons = <String>[];
    if (candidate.daysUntilDeadline <= 3) {
      reasons.add('Deadline is ${candidate.daysUntilDeadline} days away');
    }
    if (candidate.daysUntilExam <= 7) {
      reasons.add('Exam is approaching');
    }
    if (candidate.confidence < 50) {
      reasons.add('Confidence is currently low');
    }
    if (candidate.difficulty >= 4) {
      reasons.add('This is a high-difficulty item');
    }
    if (candidate.examWeight >= 4) {
      reasons.add('It carries strong exam weight');
    }
    if (candidate.recentStudyMinutes == 0) {
      reasons.add('This subject has had little recent attention');
    }
    if (candidate.completedTopicsInSubject > 0) {
      reasons.add(
        '${candidate.completedTopicsInSubject} related topics are complete',
      );
    }
    if (reasons.isEmpty) {
      reasons.add('It has the strongest balanced priority score');
    }
    return reasons;
  }
}

class _ScoredCandidate {
  const _ScoredCandidate({required this.candidate, required this.score});

  final RecommendationCandidate candidate;
  final double score;
}
