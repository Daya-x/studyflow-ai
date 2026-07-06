import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provides the audible alert used when a focus or break timer reaches zero.
final completionAlertProvider = Provider<CompletionAlert>((ref) {
  final alert = AudioCompletionAlert();
  ref.onDispose(() {
    alert.dispose();
  });
  return alert;
});

/// Playback contract kept injectable for deterministic timer tests.
abstract interface class CompletionAlert {
  /// Preloads the alert after the user starts the timer.
  Future<void> prepare();

  /// Unlocks browser audio while handling the user's Start-button gesture.
  Future<void> arm();

  /// Plays the alert from the beginning.
  Future<void> play();

  /// Releases the platform audio player.
  Future<void> dispose();
}

/// Cross-platform alert backed by the bundled StudyFlow audio asset.
class AudioCompletionAlert implements CompletionAlert {
  static const _assetPath = 'audio/timer_complete.wav';
  static final _source = AssetSource(_assetPath, mimeType: 'audio/wav');

  final AudioPlayer _player = AudioPlayer();
  bool _prepared = false;
  Future<void>? _preparing;

  @override
  Future<void> prepare() {
    if (_prepared) return Future<void>.value();
    return _preparing ??= _preparePlayer();
  }

  Future<void> _preparePlayer() async {
    try {
      await _player.setReleaseMode(ReleaseMode.stop);
      await _player.setSource(_source);
      _prepared = true;
    } catch (error) {
      _preparing = null;
      _reportFailure('prepare', error);
    }
  }

  @override
  Future<void> arm() async {
    try {
      await prepare();
      if (!_prepared) return;
      // Browsers require audio playback to be unlocked by a user gesture.
      // A silent play/pause when Start is tapped permits the audible replay
      // when the countdown finishes later.
      await _player.setVolume(0);
      await _player.resume();
      await _player.pause();
      await _player.seek(Duration.zero);
      await _player.setVolume(1);
    } catch (error) {
      _reportFailure('arm', error);
    }
  }

  @override
  Future<void> play() async {
    try {
      await _player.stop();
      await _player.play(_source, volume: 1);
      _prepared = true;
    } catch (error) {
      _prepared = false;
      _preparing = null;
      _reportFailure('play', error);
    }
  }

  @override
  Future<void> dispose() => _player.dispose();

  void _reportFailure(String operation, Object error) {
    if (kDebugMode) {
      debugPrint('Completion alert $operation failed: $error');
    }
  }
}
