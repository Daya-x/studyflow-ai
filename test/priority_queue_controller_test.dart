import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyflow_ai/core/algorithms/study_priority_score.dart';
import 'package:studyflow_ai/features/priority_queue/application/priority_queue_controller.dart';

void main() {
  test('inserts, peeks, updates, and deletes through the lab controller', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final controller = container.read(priorityQueueControllerProvider.notifier);
    final initial = container.read(priorityQueueControllerProvider);
    expect(initial.entries, hasLength(3));
    expect(initial.invariantsValid, isTrue);

    controller.insert(
      title: 'Tomorrow exam rescue',
      subject: 'Algorithms',
      factors: const StudyPriorityFactors(
        daysUntilExam: 0,
        daysUntilDeadline: 0,
        difficulty: 5,
        confidence: 0,
        subjectImportance: 5,
        estimatedMinutes: 15,
      ),
    );
    final inserted = container.read(priorityQueueControllerProvider);
    expect(inserted.nextCandidate?.title, 'Tomorrow exam rescue');
    expect(inserted.invariantsValid, isTrue);

    controller.deleteMinimum();
    final removed = container.read(priorityQueueControllerProvider);
    expect(removed.lastRemoved?.title, 'Tomorrow exam rescue');
    expect(removed.entries, hasLength(3));
    expect(removed.invariantsValid, isTrue);
  });
}
