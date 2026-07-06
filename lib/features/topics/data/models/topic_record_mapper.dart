import 'package:studyflow_ai/features/topics/domain/entities/study_topic.dart';
import 'package:studyflow_ai/features/topics/domain/entities/topic_dependency.dart';

/// Serializes topic graph records into Hive-safe maps.
abstract final class TopicRecordMapper {
  /// Converts a topic to a persisted map.
  static Map<String, Object?> topicToMap(StudyTopic topic) {
    return {
      'id': topic.id,
      'subjectId': topic.subjectId,
      'title': topic.title,
      'description': topic.description,
      'difficulty': topic.difficulty,
      'confidence': topic.confidence,
      'estimatedMinutes': topic.estimatedMinutes,
      'completionPercentage': topic.completionPercentage,
      'createdAt': topic.createdAt.toIso8601String(),
      'updatedAt': topic.updatedAt.toIso8601String(),
    };
  }

  /// Restores a topic from a persisted map.
  static StudyTopic topicFromMap(Map<dynamic, dynamic> map) {
    return StudyTopic(
      id: map['id'] as String,
      subjectId: map['subjectId'] as String,
      title: map['title'] as String,
      description: map['description'] as String? ?? '',
      difficulty: map['difficulty'] as int,
      confidence: map['confidence'] as int,
      estimatedMinutes: map['estimatedMinutes'] as int,
      completionPercentage: map['completionPercentage'] as int? ?? 0,
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }

  /// Converts a dependency to a persisted map.
  static Map<String, Object?> dependencyToMap(TopicDependency dependency) {
    return {
      'id': dependency.id,
      'subjectId': dependency.subjectId,
      'prerequisiteTopicId': dependency.prerequisiteTopicId,
      'dependentTopicId': dependency.dependentTopicId,
    };
  }

  /// Restores a dependency from a persisted map.
  static TopicDependency dependencyFromMap(Map<dynamic, dynamic> map) {
    return TopicDependency(
      id: map['id'] as String,
      subjectId: map['subjectId'] as String,
      prerequisiteTopicId: map['prerequisiteTopicId'] as String,
      dependentTopicId: map['dependentTopicId'] as String,
    );
  }
}
