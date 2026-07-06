import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:studyflow_ai/core/database/hive_boxes.dart';
import 'package:studyflow_ai/features/recommendations/application/recommendation_provider.dart';
import 'package:studyflow_ai/features/subjects/application/subjects_controller.dart';
import 'package:studyflow_ai/features/subjects/domain/entities/study_subject.dart';
import 'package:studyflow_ai/features/tasks/application/task_manager_controller.dart';
import 'package:studyflow_ai/features/tasks/domain/entities/study_task.dart';
import 'package:studyflow_ai/features/topics/application/topic_graph_controller.dart';
import 'package:studyflow_ai/features/topics/domain/entities/study_topic.dart';
import 'package:studyflow_ai/features/topics/domain/entities/topic_dependency.dart';

/// Coordinates safe sample-data installation for final demos.
final demoDataControllerProvider =
    AsyncNotifierProvider<DemoDataController, DemoDataState>(
      DemoDataController.new,
    );

/// Current demo-data installation status.
class DemoDataState {
  /// Creates demo-data status.
  const DemoDataState({required this.seededAt});

  /// Most recent sample-data install timestamp, if any.
  final DateTime? seededAt;

  /// Whether sample data has been installed at least once.
  bool get isInstalled => seededAt != null;
}

/// Installs a small, connected academic sample set for demonstration.
class DemoDataController extends AsyncNotifier<DemoDataState> {
  static const _seededAtKey = 'demoDataSeededAt';

  @override
  Future<DemoDataState> build() async {
    return DemoDataState(seededAt: _readSeededAt());
  }

  /// Creates or refreshes deterministic sample subjects, topics, edges, tasks.
  Future<void> installSampleData() async {
    state = const AsyncLoading();
    try {
      final now = DateTime.now();
      await _saveSubjects(now);
      await _saveTopics(now);
      await _saveDependencies();
      await _saveTasks(now);
      final box = Hive.box<dynamic>(HiveBoxes.settings);
      await box.put(_seededAtKey, now.toIso8601String());
      _refreshLiveProviders();
      state = AsyncData(DemoDataState(seededAt: now));
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }

  Future<void> _saveSubjects(DateTime now) async {
    final repository = ref.read(subjectRepositoryProvider);
    final subjects = [
      StudySubject(
        id: 'demo-subject-dsa',
        name: 'Data Structures',
        description: 'Arrays, heaps, graphs, and algorithmic thinking.',
        colorValue: 0xFF8B5CF6,
        importance: 5,
        examDate: _dateOnly(now.add(const Duration(days: 21))),
        createdAt: now,
        updatedAt: now,
        isArchived: false,
      ),
      StudySubject(
        id: 'demo-subject-db',
        name: 'Database Systems',
        description: 'Modelling, normalization, SQL, and transactions.',
        colorValue: 0xFF14B8A6,
        importance: 4,
        examDate: _dateOnly(now.add(const Duration(days: 34))),
        createdAt: now,
        updatedAt: now,
        isArchived: false,
      ),
    ];
    for (final subject in subjects) {
      await repository.save(subject);
    }
  }

  Future<void> _saveTopics(DateTime now) async {
    final repository = ref.read(topicRepositoryProvider);
    final topics = [
      StudyTopic(
        id: 'demo-topic-arrays',
        subjectId: 'demo-subject-dsa',
        title: 'Array operations',
        description: 'Insertion, deletion, traversal, and complexity.',
        difficulty: 2,
        confidence: 82,
        estimatedMinutes: 30,
        completionPercentage: 100,
        createdAt: now,
        updatedAt: now,
      ),
      StudyTopic(
        id: 'demo-topic-binary-search',
        subjectId: 'demo-subject-dsa',
        title: 'Binary search and sorted data',
        description: 'Divide-and-conquer search on ordered collections.',
        difficulty: 4,
        confidence: 45,
        estimatedMinutes: 45,
        completionPercentage: 25,
        createdAt: now,
        updatedAt: now,
      ),
      StudyTopic(
        id: 'demo-topic-erd',
        subjectId: 'demo-subject-db',
        title: 'Entity relationship modelling',
        description: 'Entities, relationships, cardinality, and constraints.',
        difficulty: 3,
        confidence: 70,
        estimatedMinutes: 35,
        completionPercentage: 80,
        createdAt: now,
        updatedAt: now,
      ),
      StudyTopic(
        id: 'demo-topic-normalization',
        subjectId: 'demo-subject-db',
        title: 'Normalization to 3NF',
        description: 'Functional dependencies and normal forms.',
        difficulty: 5,
        confidence: 35,
        estimatedMinutes: 50,
        completionPercentage: 10,
        createdAt: now,
        updatedAt: now,
      ),
    ];
    for (final topic in topics) {
      await repository.saveTopic(topic);
    }
  }

  Future<void> _saveDependencies() async {
    final repository = ref.read(topicRepositoryProvider);
    final dependencies = [
      const TopicDependency(
        id: 'demo-edge-arrays-binary-search',
        subjectId: 'demo-subject-dsa',
        prerequisiteTopicId: 'demo-topic-arrays',
        dependentTopicId: 'demo-topic-binary-search',
      ),
      const TopicDependency(
        id: 'demo-edge-erd-normalization',
        subjectId: 'demo-subject-db',
        prerequisiteTopicId: 'demo-topic-erd',
        dependentTopicId: 'demo-topic-normalization',
      ),
    ];
    for (final dependency in dependencies) {
      await repository.saveDependency(dependency);
    }
  }

  Future<void> _saveTasks(DateTime now) async {
    final repository = ref.read(taskRepositoryProvider);
    final today = _dateOnly(now);
    final tasks = [
      StudyTask(
        id: 'demo-task-arrays-review',
        subjectId: 'demo-subject-dsa',
        topicId: 'demo-topic-arrays',
        title: 'Complete array operations recap',
        description: 'Summarise insert/delete/traverse complexity.',
        deadline: today,
        estimatedMinutes: 25,
        difficulty: 2,
        confidence: 82,
        examWeight: 3,
        status: StudyTaskStatus.completed,
        priorityScore: 42,
        createdAt: now.subtract(const Duration(days: 2)),
        updatedAt: now,
        completedAt: now.subtract(const Duration(hours: 2)),
      ),
      StudyTask(
        id: 'demo-task-binary-search',
        subjectId: 'demo-subject-dsa',
        topicId: 'demo-topic-binary-search',
        title: 'Practice binary search edge cases',
        description: 'Trace first/last occurrence and empty array cases.',
        deadline: today,
        estimatedMinutes: 45,
        difficulty: 4,
        confidence: 45,
        examWeight: 5,
        status: StudyTaskStatus.pending,
        priorityScore: 8,
        createdAt: now,
        updatedAt: now,
        completedAt: null,
      ),
      StudyTask(
        id: 'demo-task-normalization',
        subjectId: 'demo-subject-db',
        topicId: 'demo-topic-normalization',
        title: 'Normalize order-management tables',
        description: 'Move a sample schema from 1NF to 3NF.',
        deadline: today.add(const Duration(days: 1)),
        estimatedMinutes: 50,
        difficulty: 5,
        confidence: 35,
        examWeight: 5,
        status: StudyTaskStatus.pending,
        priorityScore: 16,
        createdAt: now,
        updatedAt: now,
        completedAt: null,
      ),
      StudyTask(
        id: 'demo-task-sql-quiz',
        subjectId: 'demo-subject-db',
        topicId: null,
        title: 'Prepare SQL joins quiz',
        description: 'Review inner, outer, and self joins.',
        deadline: today.add(const Duration(days: 4)),
        estimatedMinutes: 35,
        difficulty: 3,
        confidence: 58,
        examWeight: 4,
        status: StudyTaskStatus.pending,
        priorityScore: 28,
        createdAt: now,
        updatedAt: now,
        completedAt: null,
      ),
    ];
    for (final task in tasks) {
      await repository.save(task);
    }
  }

  void _refreshLiveProviders() {
    ref.invalidate(subjectsControllerProvider);
    ref.invalidate(topicGraphControllerProvider);
    ref.invalidate(taskManagerControllerProvider);
    ref.invalidate(studyRecommendationProvider);
  }

  DateTime? _readSeededAt() {
    final value = Hive.box<dynamic>(HiveBoxes.settings).get(_seededAtKey);
    if (value is! String) return null;
    return DateTime.tryParse(value);
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);
}
