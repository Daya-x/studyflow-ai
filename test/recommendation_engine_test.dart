import 'package:flutter_test/flutter_test.dart';
import 'package:studyflow_ai/features/recommendations/domain/entities/study_recommendation.dart';
import 'package:studyflow_ai/features/recommendations/domain/services/rule_based_recommendation_engine.dart';
import 'package:studyflow_ai/features/recommendations/domain/services/study_recommendation_engine.dart';

void main() {
  const engine = RuleBasedRecommendationEngine();

  test('excludes a more urgent candidate when prerequisites are blocked', () {
    final result = engine.recommend(
      RecommendationContext(
        candidates: [
          _candidate(
            id: 'blocked',
            title: 'Blocked advanced topic',
            deadlineDays: 0,
            prerequisitesReady: false,
          ),
          _candidate(id: 'ready', title: 'Ready fundamentals', deadlineDays: 4),
        ],
      ),
    );

    expect(result?.taskId, 'ready');
    expect(result?.blockedCandidateCount, 1);
  });

  test('favors urgent difficult low-confidence exam work', () {
    final result = engine.recommend(
      RecommendationContext(
        candidates: [
          _candidate(
            id: 'urgent',
            title: 'Urgent algorithms',
            deadlineDays: 1,
            difficulty: 5,
            confidence: 20,
            examWeight: 5,
          ),
          _candidate(
            id: 'relaxed',
            title: 'Relaxed reading',
            deadlineDays: 20,
            difficulty: 1,
            confidence: 90,
            examWeight: 1,
          ),
        ],
      ),
    );

    expect(result?.taskId, 'urgent');
    expect(result?.recommendedMinutes, 50);
    expect(result?.reasons, contains('Confidence is currently low'));
    expect(result?.confidence, RecommendationConfidence.medium);
  });

  test('returns null when every candidate is prerequisite blocked', () {
    final result = engine.recommend(
      RecommendationContext(
        candidates: [
          _candidate(
            id: 'blocked',
            title: 'Blocked',
            deadlineDays: 0,
            prerequisitesReady: false,
          ),
        ],
      ),
    );

    expect(result, isNull);
  });
}

RecommendationCandidate _candidate({
  required String id,
  required String title,
  required int deadlineDays,
  int difficulty = 3,
  int confidence = 50,
  int examWeight = 3,
  bool prerequisitesReady = true,
}) {
  return RecommendationCandidate(
    taskId: id,
    topicId: 'topic-$id',
    title: title,
    subjectName: 'Computer Science',
    daysUntilDeadline: deadlineDays,
    daysUntilExam: 10,
    difficulty: difficulty,
    confidence: confidence,
    examWeight: examWeight,
    estimatedMinutes: 30,
    existingPriorityScore: 50,
    topicCompletionPercentage: 0,
    completedTopicsInSubject: 1,
    recentStudyMinutes: 0,
    prerequisitesReady: prerequisitesReady,
    hasTopicContext: true,
  );
}
