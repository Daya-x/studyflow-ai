import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:studyflow_ai/core/database/hive_boxes.dart';
import 'package:studyflow_ai/core/services/completion_alert.dart';
import 'package:studyflow_ai/features/settings/application/settings_controller.dart';

/// Exposes the active focus timer.
final focusTimerControllerProvider =
    NotifierProvider<FocusTimerController, FocusTimerState>(
      FocusTimerController.new,
    );

/// Timer modes supported by a study cycle.
enum FocusTimerMode {
  /// Productive study time.
  focus,

  /// Recovery time between focus blocks.
  shortBreak,
}

/// Lifecycle of the current timer.
enum FocusTimerStatus {
  /// Ready but not started.
  idle,

  /// Actively counting down.
  running,

  /// Temporarily stopped.
  paused,

  /// Reached zero.
  completed,
}

/// Immutable, testable focus-timer state.
class FocusTimerState {
  /// Creates timer state.
  const FocusTimerState({
    required this.mode,
    required this.status,
    required this.totalSeconds,
    required this.remainingSeconds,
    required this.completedToday,
  });

  /// Current focus or break mode.
  final FocusTimerMode mode;

  /// Current lifecycle.
  final FocusTimerStatus status;

  /// Duration selected for this timer.
  final int totalSeconds;

  /// Seconds remaining.
  final int remainingSeconds;

  /// Focus sessions completed on the current local day.
  final int completedToday;

  /// Normalized completion progress.
  double get progress =>
      totalSeconds == 0 ? 0 : 1 - (remainingSeconds / totalSeconds);

  /// Creates a modified copy.
  FocusTimerState copyWith({
    FocusTimerMode? mode,
    FocusTimerStatus? status,
    int? totalSeconds,
    int? remainingSeconds,
    int? completedToday,
  }) {
    return FocusTimerState(
      mode: mode ?? this.mode,
      status: status ?? this.status,
      totalSeconds: totalSeconds ?? this.totalSeconds,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      completedToday: completedToday ?? this.completedToday,
    );
  }
}

/// Owns countdown transitions and persists daily completion totals.
class FocusTimerController extends Notifier<FocusTimerState> {
  Timer? _ticker;

  @override
  FocusTimerState build() {
    ref.onDispose(() => _ticker?.cancel());
    final settings = ref.read(settingsControllerProvider);
    if (settings.soundEnabled) {
      unawaited(ref.read(completionAlertProvider).prepare());
    }
    return FocusTimerState(
      mode: FocusTimerMode.focus,
      status: FocusTimerStatus.idle,
      totalSeconds: settings.focusMinutes * 60,
      remainingSeconds: settings.focusMinutes * 60,
      completedToday: _readCompletedToday(),
    );
  }

  /// Starts or resumes the countdown.
  void start() => _start(armSound: true);

  void _start({required bool armSound}) {
    if (state.status == FocusTimerStatus.running) return;
    if (state.remainingSeconds == 0) reset();
    if (armSound && ref.read(settingsControllerProvider).soundEnabled) {
      unawaited(ref.read(completionAlertProvider).arm());
    }
    state = state.copyWith(status: FocusTimerStatus.running);
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  /// Advances the countdown by one second.
  ///
  /// Public for deterministic unit tests; production calls come from [_ticker].
  void tick() {
    if (state.status != FocusTimerStatus.running) return;
    if (state.remainingSeconds > 1) {
      state = state.copyWith(remainingSeconds: state.remainingSeconds - 1);
      return;
    }
    _ticker?.cancel();
    final completedFocus = state.mode == FocusTimerMode.focus;
    final settings = ref.read(settingsControllerProvider);
    if (completedFocus) {
      final completed = state.completedToday + 1;
      _writeCompletedToday(completed);
      state = state.copyWith(
        status: FocusTimerStatus.completed,
        remainingSeconds: 0,
        completedToday: completed,
      );
    } else {
      state = state.copyWith(
        status: FocusTimerStatus.completed,
        remainingSeconds: 0,
      );
    }
    if (settings.soundEnabled) {
      unawaited(ref.read(completionAlertProvider).play());
    }
    if (completedFocus && settings.autoStartBreak) {
      selectMode(FocusTimerMode.shortBreak);
      _start(armSound: false);
    }
  }

  /// Pauses an active countdown.
  void pause() {
    if (state.status != FocusTimerStatus.running) return;
    _ticker?.cancel();
    state = state.copyWith(status: FocusTimerStatus.paused);
  }

  /// Restores the selected mode to its configured duration.
  void reset() {
    _ticker?.cancel();
    final duration = _durationFor(state.mode);
    state = state.copyWith(
      status: FocusTimerStatus.idle,
      totalSeconds: duration,
      remainingSeconds: duration,
    );
  }

  /// Changes between focus and break modes and resets the countdown.
  void selectMode(FocusTimerMode mode) {
    _ticker?.cancel();
    final duration = _durationFor(mode);
    state = state.copyWith(
      mode: mode,
      status: FocusTimerStatus.idle,
      totalSeconds: duration,
      remainingSeconds: duration,
    );
  }

  int _durationFor(FocusTimerMode mode) {
    final settings = ref.read(settingsControllerProvider);
    return switch (mode) {
      FocusTimerMode.focus => settings.focusMinutes * 60,
      FocusTimerMode.shortBreak => settings.breakMinutes * 60,
    };
  }

  int _readCompletedToday() {
    final box = Hive.box<dynamic>(HiveBoxes.settings);
    final today = _dateKey(DateTime.now());
    if (box.get('focusCompletedDate') != today) return 0;
    final count = box.get('focusCompletedCount', defaultValue: 0);
    return count is int ? count : 0;
  }

  void _writeCompletedToday(int count) {
    final box = Hive.box<dynamic>(HiveBoxes.settings);
    box.put('focusCompletedDate', _dateKey(DateTime.now()));
    box.put('focusCompletedCount', count);
  }

  String _dateKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
