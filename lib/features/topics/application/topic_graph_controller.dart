import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:studyflow_ai/core/data_structures/directed_graph.dart';
import 'package:studyflow_ai/core/database/hive_boxes.dart';
import 'package:studyflow_ai/features/topics/data/repositories/hive_topic_repository.dart';
import 'package:studyflow_ai/features/topics/domain/entities/study_topic.dart';
import 'package:studyflow_ai/features/topics/domain/entities/topic_dependency.dart';
import 'package:studyflow_ai/features/topics/domain/repositories/topic_repository.dart';

/// Thrown when a prerequisite relationship violates graph invariants.
class TopicGraphValidationException implements Exception {
  /// Creates a validation exception with a user-facing [message].
  const TopicGraphValidationException(this.message);

  /// Explanation of the invalid relationship.
  final String message;

  @override
  String toString() => message;
}

/// Supplies the topic graph persistence implementation.
final topicRepositoryProvider = Provider<TopicRepository>(
  (ref) => HiveTopicRepository(
    Hive.box<dynamic>(HiveBoxes.topics),
    Hive.box<dynamic>(HiveBoxes.topicDependencies),
  ),
);

/// Exposes persisted topic graph state.
final topicGraphControllerProvider =
    AsyncNotifierProvider<TopicGraphController, TopicGraphState>(
      TopicGraphController.new,
    );

/// Coordinates topic persistence and graph validation.
class TopicGraphController extends AsyncNotifier<TopicGraphState> {
  TopicRepository get _repository => ref.read(topicRepositoryProvider);

  @override
  Future<TopicGraphState> build() => _load();

  /// Creates a topic for [subjectId].
  Future<void> createTopic(String subjectId, TopicDraft draft) async {
    final now = DateTime.now();
    final topic = StudyTopic(
      id: 'topic-${now.microsecondsSinceEpoch}',
      subjectId: subjectId,
      title: draft.title.trim(),
      description: draft.description.trim(),
      difficulty: draft.difficulty,
      confidence: draft.confidence,
      estimatedMinutes: draft.estimatedMinutes,
      completionPercentage: 0,
      createdAt: now,
      updatedAt: now,
    );
    await _mutate(() => _repository.saveTopic(topic));
  }

  /// Adds a prerequisite edge after duplicate and cycle validation.
  Future<void> addDependency({
    required String subjectId,
    required String prerequisiteTopicId,
    required String dependentTopicId,
  }) async {
    if (prerequisiteTopicId == dependentTopicId) {
      throw const TopicGraphValidationException(
        'A topic cannot be its own prerequisite.',
      );
    }
    final current = state.requireValue;
    final graph = _buildGraph(subjectId, current);
    if (graph.hasEdge(prerequisiteTopicId, dependentTopicId)) {
      throw const TopicGraphValidationException(
        'That prerequisite already exists.',
      );
    }
    graph.addEdge(prerequisiteTopicId, dependentTopicId);
    if (graph.hasCycle()) {
      throw const TopicGraphValidationException(
        'This connection creates a cycle. Prerequisites must move forward.',
      );
    }
    final dependency = TopicDependency(
      id: '$subjectId::$prerequisiteTopicId::$dependentTopicId',
      subjectId: subjectId,
      prerequisiteTopicId: prerequisiteTopicId,
      dependentTopicId: dependentTopicId,
    );
    await _mutate(() => _repository.saveDependency(dependency));
  }

  /// Removes one prerequisite relationship.
  Future<void> removeDependency(TopicDependency dependency) async {
    await _mutate(() => _repository.deleteDependency(dependency.id));
  }

  /// Returns a topological learning path for one subject.
  List<StudyTopic> learningPath(String subjectId) {
    final current = state.requireValue;
    final graph = _buildGraph(subjectId, current);
    final ids = graph.topologicalOrder();
    return _topicsForIds(ids, current.topics);
  }

  /// Returns a BFS traversal beginning at [startTopicId].
  List<StudyTopic> breadthFirst(String subjectId, String startTopicId) {
    final current = state.requireValue;
    final ids = _buildGraph(subjectId, current).breadthFirst(startTopicId);
    return _topicsForIds(ids, current.topics);
  }

  /// Returns a DFS traversal beginning at [startTopicId].
  List<StudyTopic> depthFirst(String subjectId, String startTopicId) {
    final current = state.requireValue;
    final ids = _buildGraph(subjectId, current).depthFirst(startTopicId);
    return _topicsForIds(ids, current.topics);
  }

  Future<TopicGraphState> _load() async {
    return TopicGraphState(
      topics: await _repository.getAllTopics(),
      dependencies: await _repository.getAllDependencies(),
    );
  }

  DirectedGraph _buildGraph(String subjectId, TopicGraphState current) {
    final graph = DirectedGraph();
    for (final topic in current.topics) {
      if (topic.subjectId == subjectId) graph.addVertex(topic.id);
    }
    for (final dependency in current.dependencies) {
      if (dependency.subjectId == subjectId) {
        graph.addEdge(
          dependency.prerequisiteTopicId,
          dependency.dependentTopicId,
        );
      }
    }
    return graph;
  }

  List<StudyTopic> _topicsForIds(List<String> ids, List<StudyTopic> topics) {
    final result = <StudyTopic>[];
    for (final id in ids) {
      for (final topic in topics) {
        if (topic.id == id) {
          result.add(topic);
          break;
        }
      }
    }
    return result;
  }

  Future<void> _mutate(Future<void> Function() operation) async {
    final previous = state;
    state = const AsyncLoading();
    try {
      await operation();
      state = AsyncData(await _load());
    } catch (error, stackTrace) {
      state = previous;
      Error.throwWithStackTrace(error, stackTrace);
    }
  }
}

/// Immutable persisted topic graph snapshot.
class TopicGraphState {
  /// Creates a topic graph snapshot.
  const TopicGraphState({required this.topics, required this.dependencies});

  /// All persisted topics.
  final List<StudyTopic> topics;

  /// All persisted prerequisite edges.
  final List<TopicDependency> dependencies;
}

/// Validated input for a new topic.
class TopicDraft {
  /// Creates a topic draft.
  const TopicDraft({
    required this.title,
    required this.description,
    required this.difficulty,
    required this.confidence,
    required this.estimatedMinutes,
  });

  /// Topic title.
  final String title;

  /// Optional notes.
  final String description;

  /// Difficulty from one to five.
  final int difficulty;

  /// Confidence from zero to one hundred.
  final int confidence;

  /// Estimated study duration.
  final int estimatedMinutes;
}
