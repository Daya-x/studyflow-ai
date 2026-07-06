import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:studyflow_ai/core/database/hive_boxes.dart';

/// Provides the active theme mode to the application.
final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);

/// Controls and persists the user's theme preference.
class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final stored =
        Hive.box<dynamic>(
              HiveBoxes.settings,
            ).get('themeMode', defaultValue: 'dark')
            as String;
    return ThemeMode.values.firstWhere(
      (mode) => mode.name == stored,
      orElse: () => ThemeMode.dark,
    );
  }

  /// Switches between light and dark presentation.
  void toggle() {
    setMode(state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);
  }

  /// Selects and persists a theme mode.
  void setMode(ThemeMode mode) {
    state = mode;
    Hive.box<dynamic>(HiveBoxes.settings).put('themeMode', mode.name);
  }
}
