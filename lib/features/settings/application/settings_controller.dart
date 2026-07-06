import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:studyflow_ai/core/database/hive_boxes.dart';

/// Exposes durable study preferences.
final settingsControllerProvider =
    NotifierProvider<SettingsController, StudySettings>(SettingsController.new);

/// Immutable user-configurable study preferences.
class StudySettings {
  /// Creates study settings.
  const StudySettings({
    required this.focusMinutes,
    required this.breakMinutes,
    required this.autoStartBreak,
    required this.soundEnabled,
  });

  /// Default focus-session duration.
  final int focusMinutes;

  /// Default short-break duration.
  final int breakMinutes;

  /// Whether a break should begin when focus finishes.
  final bool autoStartBreak;

  /// Whether session-completion feedback is enabled.
  final bool soundEnabled;

  /// Creates a modified copy.
  StudySettings copyWith({
    int? focusMinutes,
    int? breakMinutes,
    bool? autoStartBreak,
    bool? soundEnabled,
  }) {
    return StudySettings(
      focusMinutes: focusMinutes ?? this.focusMinutes,
      breakMinutes: breakMinutes ?? this.breakMinutes,
      autoStartBreak: autoStartBreak ?? this.autoStartBreak,
      soundEnabled: soundEnabled ?? this.soundEnabled,
    );
  }
}

/// Reads and writes settings through the local Hive settings box.
class SettingsController extends Notifier<StudySettings> {
  Box<dynamic> get _box => Hive.box<dynamic>(HiveBoxes.settings);

  @override
  StudySettings build() {
    return StudySettings(
      focusMinutes: _readInt('focusMinutes', 25),
      breakMinutes: _readInt('breakMinutes', 5),
      autoStartBreak: _box.get('autoStartBreak', defaultValue: false) as bool,
      soundEnabled: _box.get('soundEnabled', defaultValue: true) as bool,
    );
  }

  /// Updates the default focus duration.
  void setFocusMinutes(int value) {
    final safeValue = value.clamp(5, 90);
    state = state.copyWith(focusMinutes: safeValue);
    _box.put('focusMinutes', safeValue);
  }

  /// Updates the default break duration.
  void setBreakMinutes(int value) {
    final safeValue = value.clamp(1, 30);
    state = state.copyWith(breakMinutes: safeValue);
    _box.put('breakMinutes', safeValue);
  }

  /// Updates automatic break behavior.
  void setAutoStartBreak(bool value) {
    state = state.copyWith(autoStartBreak: value);
    _box.put('autoStartBreak', value);
  }

  /// Updates completion-sound behavior.
  void setSoundEnabled(bool value) {
    state = state.copyWith(soundEnabled: value);
    _box.put('soundEnabled', value);
  }

  int _readInt(String key, int fallback) {
    final value = _box.get(key, defaultValue: fallback);
    return value is int ? value : fallback;
  }
}
