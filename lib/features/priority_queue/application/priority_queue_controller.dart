import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:studyflow_ai/core/algorithms/study_priority_score.dart';
import 'package:studyflow_ai/core/data_structures/custom_min_heap.dart';

/// Exposes the interactive Phase 7 min-heap laboratory.
final priorityQueueControllerProvider =
    NotifierProvider<PriorityQueueController, PriorityQueueState>(
      PriorityQueueController.new,
    );

/// Coordinates score calculation and custom heap operations.
class PriorityQueueController extends Notifier<PriorityQueueState> {
  late CustomMinHeap<PriorityCandidate> _heap;
  int _nextId = 1;

  @override
  PriorityQueueState build() {
    _heap = CustomMinHeap();
    _seed();
    return _snapshot();
  }

  /// Calculates and inserts a new candidate.
  void insert({
    required String title,
    required String subject,
    required StudyPriorityFactors factors,
  }) {
    _insertInternal(title: title, subject: subject, factors: factors);
    state = _snapshot();
  }

  void _insertInternal({
    required String title,
    required String subject,
    required StudyPriorityFactors factors,
  }) {
    final candidate = _candidate(
      id: 'candidate-${_nextId++}',
      title: title,
      subject: subject,
      factors: factors,
    );
    _heap.insert(
      id: candidate.id,
      value: candidate,
      priority: candidate.score.total,
    );
  }

  /// Removes the most urgent candidate.
  void deleteMinimum() {
    final removed = _heap.deleteMinimum();
    state = _snapshot(lastRemoved: removed?.value);
  }

  /// Makes a candidate's deadline two days nearer and updates its heap index.
  void increaseUrgency(String id) {
    PriorityCandidate? candidate;
    for (final entry in _heap.levelOrderSnapshot()) {
      if (entry.id == id) {
        candidate = entry.value;
        break;
      }
    }
    if (candidate == null) return;
    final days = candidate.factors.daysUntilDeadline;
    final updated = _candidate(
      id: candidate.id,
      title: candidate.title,
      subject: candidate.subject,
      factors: candidate.factors.copyWith(
        daysUntilDeadline: days >= 2 ? days - 2 : 0,
      ),
    );
    _heap.updatePriority(id, updated.score.total, updatedValue: updated);
    state = _snapshot();
  }

  /// Restores the initial demonstration queue.
  void reset() {
    _heap = CustomMinHeap();
    _nextId = 1;
    _seed();
    state = _snapshot();
  }

  void _seed() {
    _insertInternal(
      title: 'Practice AVL tree rotations',
      subject: 'Data Structures',
      factors: const StudyPriorityFactors(
        daysUntilExam: 8,
        daysUntilDeadline: 2,
        difficulty: 5,
        confidence: 35,
        subjectImportance: 5,
        estimatedMinutes: 45,
      ),
    );
    _insertInternal(
      title: 'Review database normalization',
      subject: 'Database Systems',
      factors: const StudyPriorityFactors(
        daysUntilExam: 14,
        daysUntilDeadline: 5,
        difficulty: 3,
        confidence: 65,
        subjectImportance: 4,
        estimatedMinutes: 30,
      ),
    );
    _insertInternal(
      title: 'Summarize polymorphism',
      subject: 'Object-Oriented Programming',
      factors: const StudyPriorityFactors(
        daysUntilExam: 20,
        daysUntilDeadline: 3,
        difficulty: 3,
        confidence: 55,
        subjectImportance: 3,
        estimatedMinutes: 25,
      ),
    );
  }

  PriorityCandidate _candidate({
    required String id,
    required String title,
    required String subject,
    required StudyPriorityFactors factors,
  }) {
    return PriorityCandidate(
      id: id,
      title: title,
      subject: subject,
      factors: factors,
      score: StudyPriorityScore.calculate(factors),
    );
  }

  PriorityQueueState _snapshot({PriorityCandidate? lastRemoved}) {
    final entries = _heap.levelOrderSnapshot();
    return PriorityQueueState(
      entries: entries,
      nextCandidate: entries.isEmpty ? null : _heap.peek()?.value,
      lastRemoved: lastRemoved,
      invariantsValid: _heap.validateInvariants(),
    );
  }
}

/// Immutable view state for the priority queue laboratory.
class PriorityQueueState {
  /// Creates a queue snapshot.
  const PriorityQueueState({
    required this.entries,
    required this.nextCandidate,
    required this.lastRemoved,
    required this.invariantsValid,
  });

  /// Entries in internal level order.
  final List<MinHeapEntry<PriorityCandidate>> entries;

  /// Current minimum candidate.
  final PriorityCandidate? nextCandidate;

  /// Candidate most recently removed by delete-minimum.
  final PriorityCandidate? lastRemoved;

  /// Whether heap and index-map invariants currently hold.
  final bool invariantsValid;
}

/// A scored study candidate stored in the custom heap.
class PriorityCandidate {
  /// Creates a scored candidate.
  const PriorityCandidate({
    required this.id,
    required this.title,
    required this.subject,
    required this.factors,
    required this.score,
  });

  /// Stable heap identifier.
  final String id;

  /// Candidate title.
  final String title;

  /// Subject label.
  final String subject;

  /// Inputs used to calculate priority.
  final StudyPriorityFactors factors;

  /// Explainable priority score.
  final PriorityScoreBreakdown score;
}
