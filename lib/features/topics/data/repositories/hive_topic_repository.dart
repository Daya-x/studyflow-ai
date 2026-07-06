import 'package:hive/hive.dart';
import 'package:studyflow_ai/features/topics/data/models/topic_record_mapper.dart';
import 'package:studyflow_ai/features/topics/domain/entities/study_topic.dart';
import 'package:studyflow_ai/features/topics/domain/entities/topic_dependency.dart';
import 'package:studyflow_ai/features/topics/domain/repositories/topic_repository.dart';

/// Hive implementation of topic and prerequisite persistence.
class HiveTopicRepository implements TopicRepository {
  /// Creates a repository around open topic and dependency boxes.
  const HiveTopicRepository(this._topics, this._dependencies);

  final Box<dynamic> _topics;
  final Box<dynamic> _dependencies;

  @override
  Future<void> deleteDependency(String id) => _dependencies.delete(id);

  @override
  Future<List<TopicDependency>> getAllDependencies() async {
    return [
      for (final value in _dependencies.values)
        TopicRecordMapper.dependencyFromMap(value as Map<dynamic, dynamic>),
    ];
  }

  @override
  Future<List<StudyTopic>> getAllTopics() async {
    return [
      for (final value in _topics.values)
        TopicRecordMapper.topicFromMap(value as Map<dynamic, dynamic>),
    ];
  }

  @override
  Future<void> saveDependency(TopicDependency dependency) {
    return _dependencies.put(
      dependency.id,
      TopicRecordMapper.dependencyToMap(dependency),
    );
  }

  @override
  Future<void> saveTopic(StudyTopic topic) {
    return _topics.put(topic.id, TopicRecordMapper.topicToMap(topic));
  }
}
