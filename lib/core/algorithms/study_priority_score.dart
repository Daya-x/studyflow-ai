/// Inputs used by the transparent study-priority scoring rule.
class StudyPriorityFactors {
  /// Creates validated priority factors.
  const StudyPriorityFactors({
    required this.daysUntilExam,
    required this.daysUntilDeadline,
    required this.difficulty,
    required this.confidence,
    required this.subjectImportance,
    required this.estimatedMinutes,
  }) : assert(daysUntilExam >= 0),
       assert(daysUntilDeadline >= 0),
       assert(difficulty >= 1 && difficulty <= 5),
       assert(confidence >= 0 && confidence <= 100),
       assert(subjectImportance >= 1 && subjectImportance <= 5),
       assert(estimatedMinutes > 0);

  /// Non-negative days remaining before the exam.
  final int daysUntilExam;

  /// Non-negative days remaining before the task deadline.
  final int daysUntilDeadline;

  /// Difficulty from one to five.
  final int difficulty;

  /// Confidence from zero to one hundred.
  final int confidence;

  /// Subject importance from one to five.
  final int subjectImportance;

  /// Estimated completion duration.
  final int estimatedMinutes;

  /// Creates a modified immutable copy.
  StudyPriorityFactors copyWith({
    int? daysUntilExam,
    int? daysUntilDeadline,
    int? difficulty,
    int? confidence,
    int? subjectImportance,
    int? estimatedMinutes,
  }) {
    return StudyPriorityFactors(
      daysUntilExam: daysUntilExam ?? this.daysUntilExam,
      daysUntilDeadline: daysUntilDeadline ?? this.daysUntilDeadline,
      difficulty: difficulty ?? this.difficulty,
      confidence: confidence ?? this.confidence,
      subjectImportance: subjectImportance ?? this.subjectImportance,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
    );
  }
}

/// A transparent breakdown of the final priority score.
class PriorityScoreBreakdown {
  /// Creates a score breakdown.
  const PriorityScoreBreakdown({
    required this.examComponent,
    required this.deadlineComponent,
    required this.difficultyComponent,
    required this.confidenceComponent,
    required this.importanceComponent,
    required this.durationComponent,
  });

  /// Exam proximity contribution.
  final double examComponent;

  /// Deadline proximity contribution.
  final double deadlineComponent;

  /// Difficulty contribution.
  final double difficultyComponent;

  /// Confidence contribution.
  final double confidenceComponent;

  /// Subject importance contribution.
  final double importanceComponent;

  /// Estimated duration contribution.
  final double durationComponent;

  /// Final score; lower values are more urgent.
  double get total =>
      examComponent +
      deadlineComponent +
      difficultyComponent +
      confidenceComponent +
      importanceComponent +
      durationComponent;
}

/// Calculates a deterministic, explainable task-priority score.
///
/// Lower scores indicate higher urgency. Near deadlines and exams lower the
/// score, as do greater difficulty, lower confidence, and greater subject
/// importance. Duration adds a small feasibility cost so it cannot overwhelm
/// academic urgency.
///
/// Time: O(1). Space: O(1).
abstract final class StudyPriorityScore {
  /// Calculates every weighted score component.
  static PriorityScoreBreakdown calculate(StudyPriorityFactors factors) {
    return PriorityScoreBreakdown(
      examComponent: factors.daysUntilExam.clamp(0, 120) * 1.5,
      deadlineComponent: factors.daysUntilDeadline.clamp(0, 60) * 4,
      difficultyComponent: (5 - factors.difficulty) * 8,
      confidenceComponent: factors.confidence * 0.25,
      importanceComponent: (5 - factors.subjectImportance) * 12,
      durationComponent: factors.estimatedMinutes * 0.08,
    );
  }
}
