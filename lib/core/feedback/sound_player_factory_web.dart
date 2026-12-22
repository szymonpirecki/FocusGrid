import 'dart:js_interop';

import 'game_feedback_controller.dart';
import 'sound_effect.dart';

@JS('focusGridUnlockAudio')
external JSFunction? get _focusGridUnlockAudio;

@JS('focusGridPlaySound')
external JSFunction? get _focusGridPlaySound;

/// Web / iOS Safari [SoundPlayer] backed by synchronous Web Audio API.
///
/// Calls `AudioContext.resume()` and synthesizes the active [SoundPack]
/// synchronously inside the user's tap gesture so iOS Safari never blocks
/// playback or adds HTMLAudio latency.
final class WebSoundPlayer implements SoundPlayer {
  bool _disposed = false;

  @override
  void unlock() {
    if (_disposed) return;
    _focusGridUnlockAudio?.callAsFunction(null);
  }

  @override
  Future<void> playTap(SoundPack pack) async {
    if (_disposed) return;
    _focusGridPlaySound?.callAsFunction(null, pack.id.toJS, 'tap'.toJS);
  }

  @override
  Future<void> playNewBest(SoundPack pack) async {
    if (_disposed) return;
    _focusGridPlaySound?.callAsFunction(null, pack.id.toJS, 'newBest'.toJS);
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
  }
}

SoundPlayer createPlatformSoundPlayer() => WebSoundPlayer();
