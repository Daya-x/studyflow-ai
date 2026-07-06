import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:studyflow_ai/features/topics/application/topic_graph_controller.dart';
import 'package:studyflow_ai/features/topics/domain/entities/study_topic.dart';
import 'package:studyflow_ai/features/topics/domain/entities/topic_dependency.dart';
import 'package:studyflow_ai/features/topics/domain/repositories/topic_repository.dart';

void main() {
  test(
    'persists valid edges and rejects an edge that creates a cycle',
    () async {
      final repository = _MemoryTopicRepository();
      final container = ProviderContainer(
        overrides: [topicRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      await container.read(topicGraphControllerProvider.future);
      final controller = container.read(topicGraphControllerProvider.notifier);

      await controller.createTopic('subject-1', _draft('Fundamentals'));
      await controller.createTopic('subject-1', _draft('OOP'));
      await controller.createTopic('subject-1', _draft('Inheritance'));
      final topics = container
          .read(topicGraphControllerProvider)
          .requireValue
          .topics;

      await controller.addDependency(
        subjectId: 'subject-1',
        prerequisiteTopicId: topics[0].id,
        dependentTopicId: topics[1].id,
      );
      await controller.addDependency(
        subjectId: 'subject-1',
        prerequisiteTopicId: topics[1].id,
        dependentTopicId: topics[2].id,
      );

      await expectLater(
        controller.addDependency(
          subjectId: 'subject-1',
          prerequisiteTopicId: topics[2].id,
          dependentTopicId: topics[0].id,
        ),
        throwsA(isA<TopicGraphValidationException>()),
      );

      expect(repository.dependencies, hasLength(2));
      expect(controller.learningPath('subject-1').map((topic) => topic.title), [
        'Fundamentals',
        'OOP',
        'Inheritance',
      ]);
    },
  );
}

TopicDraft _draft(String title) {
  return TopicDraft(
    title: title,
    description: '',
    difficulty: 3,
    confidence: 50,
    estimatedMinutes: 30,
  );
}

class _MemoryTopicRepository implements TopicRepository {
  final List<StudyTopic> topics = [];
  final List<TopicDependency> dependencies = [];

  @override
  Future<void> deleteDependency(String id) async {
    dependencies.removeWhere((dependency) => dependency.id == id);
  }

  @override
  Future<List<TopicDependency>> getAllDependencies() async =>
      List.of(dependencies);

  @override
  Future<List<StudyTopic>> getAllTopics() async => List.of(topics);

  @override
  Future<void> saveDependency(TopicDependency dependency) async {
    dependencies.add(dependency);
  }

  @override
  Future<void> saveTopic(StudyTopic topic) async {
    topics.add(topic);
  }
}
