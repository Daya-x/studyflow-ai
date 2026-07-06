import 'package:studyflow_ai/features/topics/domain/entities/study_topic.dart';
import 'package:studyflow_ai/features/topics/domain/entities/topic_dependency.dart';

/// Persistence contract for topics and prerequisite edges.
abstract interface class TopicRepository {
  /// Returns all topics.
  Future<List<StudyTopic>> getAllTopics();

  /// Returns all prerequisite dependencies.
  Future<List<TopicDependency>> getAllDependencies();

  /// Inserts or replaces a topic.
  Future<void> saveTopic(StudyTopic topic);

  /// Inserts or replaces a dependency.
  Future<void> saveDependency(TopicDependency dependency);

  /// Removes one dependency.
  Future<void> deleteDependency(String id);
}
