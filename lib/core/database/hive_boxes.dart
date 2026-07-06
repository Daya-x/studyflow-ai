/// Central registry of Hive box names.
abstract final class HiveBoxes {
  /// Stores serialized subject records keyed by subject identifier.
  static const subjects = 'subjects';

  /// Stores serialized topic records keyed by topic identifier.
  static const topics = 'topics';

  /// Stores prerequisite edges keyed by dependency identifier.
  static const topicDependencies = 'topic_dependencies';

  /// Stores serialized study-task records keyed by task identifier.
  static const tasks = 'tasks';

  /// Stores durable user preferences.
  static const settings = 'settings';

  /// Stores local migration metadata and the offline synchronization identity.
  static const users = 'users';
}
