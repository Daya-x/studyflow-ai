import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:studyflow_ai/core/database/hive_boxes.dart';
import 'package:studyflow_ai/features/demo/application/demo_data_controller.dart';
import 'package:studyflow_ai/features/subjects/application/subjects_controller.dart';
import 'package:studyflow_ai/features/subjects/domain/entities/study_subject.dart';
import 'package:studyflow_ai/features/subjects/domain/repositories/subject_repository.dart';
import 'package:studyflow_ai/features/tasks/application/task_manager_controller.dart';
import 'package:studyflow_ai/features/tasks/domain/entities/study_task.dart';
import 'package:studyflow_ai/features/tasks/domain/repositories/task_repository.dart';
import 'package:studyflow_ai/features/topics/application/topic_graph_controller.dart';
import 'package:studyflow_ai/features/topics/domain/entities/study_topic.dart';
import 'package:studyflow_ai/features/topics/domain/entities/topic_dependency.dart';
import 'package:studyflow_ai/features/topics/domain/repositories/topic_repository.dart';

void main() {
  late Directory hiveDirectory;

  setUpAll(() async {
    hiveDirectory = await Directory.systemTemp.createTemp('phase-13-test-');
    Hive.init(hiveDirectory.path);
    await Hive.openBox<dynamic>(HiveBoxes.settings);
  });

  tearDownAll(() async {
    await Hive.close();
    await hiveDirectory.delete(recursive: true);
  });

  setUp(() async {
    await Hive.box<dynamic>(HiveBoxes.settings).clear();
  });

  test(
    'demo data installation creates a connected idempotent sample set',
    () async {
      final subjects = _MemorySubjectRepository();
      final topics = _MemoryTopicRepository();
      final tasks = _MemoryTaskRepository();
      final container = ProviderContainer(
        overrides: [
          subjectRepositoryProvider.overrideWithValue(subjects),
          topicRepositoryProvider.overrideWithValue(topics),
          taskRepositoryProvider.overrideWithValue(tasks),
        ],
      );
      addTearDown(container.dispose);

      expect(
        (await container.read(demoDataControllerProvider.future)).isInstalled,
        isFalse,
      );

      final controller = container.read(demoDataControllerProvider.notifier);
      await controller.installSampleData();

      final state = container.read(demoDataControllerProvider).requireValue;
      expect(state.isInstalled, isTrue);
      expect(subjects.subjects, hasLength(2));
      expect(topics.topics, hasLength(4));
      expect(topics.dependencies, hasLength(2));
      expect(tasks.tasks, hasLength(4));
      expect(
        tasks.tasks['demo-task-binary-search']?.status,
        isA<StudyTaskStatus>(),
      );
      expect(
        tasks.tasks['demo-task-binary-search']?.status,
        StudyTaskStatus.pending,
      );
      expect(
        topics.dependencies['demo-edge-arrays-binary-search']?.dependentTopicId,
        'demo-topic-binary-search',
      );

      await controller.installSampleData();

      expect(subjects.subjects, hasLength(2));
      expect(topics.topics, hasLength(4));
      expect(topics.dependencies, hasLength(2));
      expect(tasks.tasks, hasLength(4));
    },
  );
}

class _MemorySubjectRepository implements SubjectRepository {
  final subjects = <String, StudySubject>{};

  @override
  Future<void> delete(String id) async {
    subjects.remove(id);
  }

  @override
  Future<List<StudySubject>> getAll() async => subjects.values.toList();

  @override
  Future<void> save(StudySubject subject) async {
    subjects[subject.id] = subject;
  }
}

class _MemoryTopicRepository implements TopicRepository {
  final topics = <String, StudyTopic>{};
  final dependencies = <String, TopicDependency>{};

  @override
  Future<void> deleteDependency(String id) async {
    dependencies.remove(id);
  }

  @override
  Future<List<TopicDependency>> getAllDependencies() async {
    return dependencies.values.toList();
  }

  @override
  Future<List<StudyTopic>> getAllTopics() async => topics.values.toList();

  @override
  Future<void> saveDependency(TopicDependency dependency) async {
    dependencies[dependency.id] = dependency;
  }

  @override
  Future<void> saveTopic(StudyTopic topic) async {
    topics[topic.id] = topic;
  }
}

class _MemoryTaskRepository implements TaskRepository {
  final tasks = <String, StudyTask>{};

  @override
  Future<void> delete(String id) async {
    tasks.remove(id);
  }

  @override
  Future<List<StudyTask>> getAll() async => tasks.values.toList();

  @override
  Future<void> save(StudyTask task) async {
    tasks[task.id] = task;
  }
}
