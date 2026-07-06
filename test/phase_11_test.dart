import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:studyflow_ai/core/database/hive_boxes.dart';
import 'package:studyflow_ai/core/services/completion_alert.dart';
import 'package:studyflow_ai/features/calendar/domain/calendar_event.dart';
import 'package:studyflow_ai/features/focus/application/focus_timer_controller.dart';
import 'package:studyflow_ai/features/settings/application/settings_controller.dart';
import 'package:studyflow_ai/features/subjects/domain/entities/study_subject.dart';
import 'package:studyflow_ai/features/tasks/domain/entities/study_task.dart';

class _RecordingCompletionAlert implements CompletionAlert {
  var armCount = 0;
  var prepareCount = 0;
  var playCount = 0;

  @override
  Future<void> arm() async => armCount++;

  @override
  Future<void> prepare() async => prepareCount++;

  @override
  Future<void> play() async => playCount++;

  @override
  Future<void> dispose() async {}
}

void main() {
  late Directory hiveDirectory;

  setUpAll(() async {
    hiveDirectory = await Directory.systemTemp.createTemp('phase-11-test-');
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

  test('calendar agenda merges and chronologically sorts tasks and exams', () {
    final now = DateTime(2026, 6, 1);
    final subject = StudySubject(
      id: 'subject-1',
      name: 'Algorithms',
      description: '',
      colorValue: 0xFF6366F1,
      importance: 5,
      examDate: DateTime(2026, 6, 20),
      createdAt: now,
      updatedAt: now,
      isArchived: false,
    );
    final task = StudyTask(
      id: 'task-1',
      subjectId: subject.id,
      topicId: null,
      title: 'Review graph traversal',
      description: '',
      deadline: DateTime(2026, 6, 12, 17),
      estimatedMinutes: 45,
      difficulty: 4,
      confidence: 50,
      examWeight: 5,
      status: StudyTaskStatus.pending,
      priorityScore: 10,
      createdAt: now,
      updatedAt: now,
      completedAt: null,
    );

    final events = CalendarAgenda.build(subjects: [subject], tasks: [task]);

    expect(events, hasLength(2));
    expect(events.first.id, task.id);
    expect(events.first.date, DateTime(2026, 6, 12));
    expect(events.last.type, CalendarEventType.exam);
  });

  test('settings clamp durations and persist them', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final controller = container.read(settingsControllerProvider.notifier);

    controller.setFocusMinutes(200);
    controller.setBreakMinutes(0);
    controller.setAutoStartBreak(true);

    final settings = container.read(settingsControllerProvider);
    expect(settings.focusMinutes, 90);
    expect(settings.breakMinutes, 1);
    expect(settings.autoStartBreak, isTrue);
    expect(Hive.box<dynamic>(HiveBoxes.settings).get('focusMinutes'), 90);
  });

  test('focus timer completes a configured break deterministically', () {
    final alert = _RecordingCompletionAlert();
    final container = ProviderContainer(
      overrides: [completionAlertProvider.overrideWithValue(alert)],
    );
    addTearDown(container.dispose);
    container.read(settingsControllerProvider.notifier).setBreakMinutes(1);
    final controller = container.read(focusTimerControllerProvider.notifier);
    controller.selectMode(FocusTimerMode.shortBreak);
    controller.start();

    for (var second = 0; second < 60; second++) {
      controller.tick();
    }

    final timer = container.read(focusTimerControllerProvider);
    expect(timer.remainingSeconds, 0);
    expect(timer.status, FocusTimerStatus.completed);
    expect(timer.completedToday, 0);
    expect(alert.prepareCount, 1);
    expect(alert.armCount, 1);
    expect(alert.playCount, 1);
  });

  test('focus timer respects the disabled completion-sound setting', () {
    final alert = _RecordingCompletionAlert();
    final container = ProviderContainer(
      overrides: [completionAlertProvider.overrideWithValue(alert)],
    );
    addTearDown(container.dispose);
    final settings = container.read(settingsControllerProvider.notifier);
    settings.setBreakMinutes(1);
    settings.setSoundEnabled(false);
    final controller = container.read(focusTimerControllerProvider.notifier);
    controller.selectMode(FocusTimerMode.shortBreak);
    controller.start();

    for (var second = 0; second < 60; second++) {
      controller.tick();
    }

    expect(
      container.read(focusTimerControllerProvider).status,
      FocusTimerStatus.completed,
    );
    expect(alert.prepareCount, 0);
    expect(alert.armCount, 0);
    expect(alert.playCount, 0);
  });
}
