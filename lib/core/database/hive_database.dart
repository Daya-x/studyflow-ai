import 'package:hive_flutter/hive_flutter.dart';
import 'package:studyflow_ai/core/database/hive_boxes.dart';

/// Initializes and owns local Hive storage used by feature repositories.
abstract final class HiveDatabase {
  /// Opens all boxes required by the currently implemented features.
  static Future<void> initialize() async {
    await Hive.initFlutter();
    await Hive.openBox<dynamic>(HiveBoxes.subjects);
    await Hive.openBox<dynamic>(HiveBoxes.topics);
    await Hive.openBox<dynamic>(HiveBoxes.topicDependencies);
    await Hive.openBox<dynamic>(HiveBoxes.tasks);
    await Hive.openBox<dynamic>(HiveBoxes.settings);
    await Hive.openBox<dynamic>(HiveBoxes.users);
  }
}
