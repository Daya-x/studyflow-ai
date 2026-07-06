import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:studyflow_ai/core/database/hive_boxes.dart';
import 'package:studyflow_ai/core/theme/theme_controller.dart';
import 'package:studyflow_ai/features/analytics/application/analytics_provider.dart';
import 'package:studyflow_ai/features/demo/application/demo_data_controller.dart';
import 'package:studyflow_ai/features/settings/application/settings_controller.dart';
import 'package:studyflow_ai/features/subjects/application/subjects_controller.dart';
import 'package:studyflow_ai/features/tasks/application/task_manager_controller.dart';
import 'package:studyflow_ai/features/topics/application/topic_graph_controller.dart';

/// Determines how local study data is handled when synchronization starts.
enum SyncStartMode {
  /// A brand-new account always begins with an empty study plan.
  freshAccount,

  /// An existing session restores the canonical cloud snapshot.
  restore,

  /// A legacy sign-in uploads local data only when cloud data is absent.
  migrateLegacy,
}

/// Synchronization contract used by authentication.
abstract interface class StudyDataSync {
  /// Starts synchronization for the authenticated user.
  Future<void> startForUser(String uid, {required SyncStartMode mode});

  /// Stops synchronization without deleting the offline cache.
  Future<void> stop();
}

/// Keeps the local-first Hive data set synchronized with the signed-in user.
class StudyDataSyncService implements StudyDataSync {
  /// Creates a cloud synchronization service.
  StudyDataSyncService(this._firestore, {required this.onRemoteApplied});

  final FirebaseFirestore _firestore;
  final void Function() onRemoteApplied;

  static const _schemaVersion = 1;
  static const _ownerKey = 'cloudDataOwnerUid';
  static const _deviceKey = 'cloudSyncDeviceId';
  static const _syncBoxNames = <String>[
    HiveBoxes.subjects,
    HiveBoxes.topics,
    HiveBoxes.topicDependencies,
    HiveBoxes.tasks,
    HiveBoxes.settings,
  ];

  final List<StreamSubscription<BoxEvent>> _boxSubscriptions = [];
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
  _remoteSubscription;
  Timer? _uploadDebounce;
  DocumentReference<Map<String, dynamic>>? _snapshotReference;
  bool _applyingRemote = false;
  String? _deviceId;

  /// Starts the requested fresh, restore, or legacy migration flow.
  @override
  Future<void> startForUser(String uid, {required SyncStartMode mode}) async {
    await stop();

    final usersBox = Hive.box<dynamic>(HiveBoxes.users);
    final previousOwner = usersBox.get(_ownerKey) as String?;
    _deviceId = _readOrCreateDeviceId(usersBox);
    _snapshotReference = _firestore
        .collection('users')
        .doc(uid)
        .collection('private')
        .doc('studyData');

    if (mode == SyncStartMode.freshAccount) {
      await _clearLocalStudyData();
      await _uploadSnapshot();
    } else {
      final remoteSnapshot = await _snapshotReference!.get();
      if (remoteSnapshot.exists) {
        await _applyRemoteSnapshot(remoteSnapshot.data());
      } else {
        if (mode == SyncStartMode.restore ||
            (previousOwner != null && previousOwner != uid)) {
          await _clearLocalStudyData();
        }
        await _uploadSnapshot();
      }
    }

    await usersBox.put(_ownerKey, uid);
    _watchLocalChanges();
    _remoteSubscription = _snapshotReference!.snapshots().listen((snapshot) {
      if (!snapshot.exists || snapshot.metadata.hasPendingWrites) return;
      final data = snapshot.data();
      if (data == null || data['deviceId'] == _deviceId) return;
      unawaited(_applyRemoteSnapshot(data));
    });
  }

  /// Stops synchronization without deleting the local offline cache.
  @override
  Future<void> stop() async {
    _uploadDebounce?.cancel();
    _uploadDebounce = null;
    for (final subscription in _boxSubscriptions) {
      await subscription.cancel();
    }
    _boxSubscriptions.clear();
    await _remoteSubscription?.cancel();
    _remoteSubscription = null;
    _snapshotReference = null;
  }

  /// Releases all active synchronization resources.
  void dispose() {
    unawaited(stop());
  }

  String _readOrCreateDeviceId(Box<dynamic> usersBox) {
    final stored = usersBox.get(_deviceKey);
    if (stored is String && stored.isNotEmpty) return stored;
    final random = Random.secure();
    final value =
        '${DateTime.now().microsecondsSinceEpoch}-'
        '${random.nextInt(0x100000000).toRadixString(16)}';
    unawaited(usersBox.put(_deviceKey, value));
    return value;
  }

  void _watchLocalChanges() {
    for (final boxName in _syncBoxNames) {
      _boxSubscriptions.add(
        Hive.box<dynamic>(boxName).watch().listen((_) {
          if (_applyingRemote) return;
          _uploadDebounce?.cancel();
          _uploadDebounce = Timer(const Duration(milliseconds: 500), () {
            unawaited(_uploadSnapshot().catchError((_) {}));
          });
        }),
      );
    }
  }

  Future<void> _uploadSnapshot() async {
    final reference = _snapshotReference;
    if (reference == null) return;

    await reference.set({
      'schemaVersion': _schemaVersion,
      'deviceId': _deviceId,
      'updatedAt': FieldValue.serverTimestamp(),
      'boxes': {
        for (final boxName in _syncBoxNames)
          boxName: _serializeBox(Hive.box<dynamic>(boxName)),
      },
    });
  }

  List<Map<String, dynamic>> _serializeBox(Box<dynamic> box) {
    return [
      for (final key in box.keys)
        {'key': key.toString(), 'value': _normalizeForFirestore(box.get(key))},
    ];
  }

  Object? _normalizeForFirestore(Object? value) {
    if (value == null ||
        value is String ||
        value is num ||
        value is bool ||
        value is Timestamp) {
      return value;
    }
    if (value is DateTime) return value.toUtc().toIso8601String();
    if (value is Iterable) {
      return [for (final item in value) _normalizeForFirestore(item)];
    }
    if (value is Map) {
      return {
        for (final entry in value.entries)
          entry.key.toString(): _normalizeForFirestore(entry.value),
      };
    }
    return value.toString();
  }

  Future<void> _applyRemoteSnapshot(Map<String, dynamic>? snapshot) async {
    final boxes = snapshot?['boxes'];
    if (boxes is! Map) return;

    _applyingRemote = true;
    try {
      for (final boxName in _syncBoxNames) {
        final box = Hive.box<dynamic>(boxName);
        final records = boxes[boxName];
        await box.clear();
        if (records is Iterable) {
          for (final record in records) {
            if (record is! Map || record['key'] is! String) continue;
            await box.put(record['key'] as String, record['value']);
          }
        }
      }
    } finally {
      _applyingRemote = false;
    }
    onRemoteApplied();
  }

  Future<void> _clearLocalStudyData() async {
    _applyingRemote = true;
    try {
      for (final boxName in _syncBoxNames) {
        await Hive.box<dynamic>(boxName).clear();
      }
    } finally {
      _applyingRemote = false;
    }
    onRemoteApplied();
  }
}

/// Forces every feature controller to read the active account's local cache.
void invalidateStudyDataProviders(Ref ref) {
  ref.invalidate(subjectsControllerProvider);
  ref.invalidate(topicGraphControllerProvider);
  ref.invalidate(taskManagerControllerProvider);
  ref.invalidate(analyticsProvider);
  ref.invalidate(settingsControllerProvider);
  ref.invalidate(demoDataControllerProvider);
  ref.invalidate(themeModeProvider);
}

/// User-scoped synchronization shared by authentication and feature screens.
final studyDataSyncProvider = Provider<StudyDataSync>((ref) {
  final service = StudyDataSyncService(
    FirebaseFirestore.instance,
    onRemoteApplied: () => invalidateStudyDataProviders(ref),
  );
  ref.onDispose(service.dispose);
  return service;
});
