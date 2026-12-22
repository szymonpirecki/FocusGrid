import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:focus_grid/core/feedback/feedback_settings.dart';
import 'package:focus_grid/core/feedback/feedback_settings_repository.dart';
import 'package:focus_grid/core/feedback/game_feedback_controller.dart';
import 'package:focus_grid/core/feedback/sound_effect.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class _RecordingSoundPlayer implements SoundPlayer {
  final List<String> events = [];
  int unlockCalls = 0;
  bool disposed = false;

  @override
  void unlock() {
    unlockCalls++;
  }

  @override
  Future<void> playTap(SoundPack pack) async {
    events.add('${pack.id}:tap');
  }

  @override
  Future<void> playNewBest(SoundPack pack) async {
    events.add('${pack.id}:newBest');
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}

final class _RecordingHapticPerformer implements HapticPerformer {
  final List<HapticCue> performed = [];
  final List<Duration> sustainedStarted = [];
  int sustainedStopped = 0;

  @override
  Future<void> perform(HapticCue cue) async {
    performed.add(cue);
  }

  @override
  void startSustainedVibration(Duration duration) {
    sustainedStarted.add(duration);
  }

  @override
  void stopSustainedVibration() {
    sustainedStopped++;
  }
}

final class _ThrowingSoundPlayer implements SoundPlayer {
  @override
  void unlock() => throw StateError('unlock error');

  @override
  Future<void> playTap(SoundPack pack) =>
      Future.error(StateError('audio tap error'));

  @override
  Future<void> playNewBest(SoundPack pack) =>
      Future.error(StateError('audio newBest error'));

  @override
  Future<void> dispose() => Future.error(StateError('dispose error'));
}

final class _ThrowingHapticPerformer implements HapticPerformer {
  @override
  Future<void> perform(HapticCue cue) =>
      Future.error(StateError('haptic error'));

  @override
  void startSustainedVibration(Duration duration) =>
      throw StateError('vibrate start error');

  @override
  void stopSustainedVibration() => throw StateError('vibrate stop error');
}

final class _ThrowingFeedbackRepository implements FeedbackSettingsRepository {
  @override
  Future<FeedbackSettings> load() => Future.error(StateError('load failed'));

  @override
  Future<void> save(FeedbackSettings settings) =>
      Future.error(StateError('save failed'));
}

final class _DelayedFeedbackRepository implements FeedbackSettingsRepository {
  final Completer<FeedbackSettings> loadCompleter = Completer();
  FeedbackSettings? lastSaved;

  @override
  Future<FeedbackSettings> load() => loadCompleter.future;

  @override
  Future<void> save(FeedbackSettings settings) async {
    lastSaved = settings;
  }
}

void main() {
  group('SharedPrefsFeedbackSettingsRepository', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test(
      'returns Whisper Linear sound and haptics enabled by default',
      () async {
        final repo = SharedPrefsFeedbackSettingsRepository();
        expect(
          await repo.load(),
          const FeedbackSettings(
            soundEnabled: true,
            hapticsEnabled: true,
            soundPack: SoundPack.whisperLinear,
          ),
        );
      },
    );

    test('persists updated sound, pack, and haptics preferences', () async {
      final repo = SharedPrefsFeedbackSettingsRepository();
      const updated = FeedbackSettings(
        soundEnabled: false,
        hapticsEnabled: true,
        soundPack: SoundPack.hollowBamboo,
      );

      await repo.save(updated);
      expect(await repo.load(), updated);
    });

    test(
      'falls back safely to Whisper Linear on unknown stored pack id',
      () async {
        SharedPreferences.setMockInitialValues({
          'focus_grid_sound_pack': 'unknown_legacy_pack',
        });
        final repo = SharedPrefsFeedbackSettingsRepository();
        final loaded = await repo.load();
        expect(loaded.soundPack, SoundPack.whisperLinear);
      },
    );
  });

  group('GameFeedbackController', () {
    test('plays Whisper Linear cues and haptics for gameplay events', () {
      final sound = _RecordingSoundPlayer();
      final haptics = _RecordingHapticPerformer();
      final controller = GameFeedbackController(
        soundPlayer: sound,
        hapticPerformer: haptics,
      );
      addTearDown(controller.dispose);

      controller.onSizeSelected();
      controller.onPlayTapped();
      controller.onRoundStart();
      controller.onHit();
      controller.onMiss();
      controller.onLockoutVibrationStart(const Duration(seconds: 1));
      controller.onLockoutPulse();
      controller.onLockoutVibrationStop();
      controller.onFinalTileTap();
      controller.onNewBest();

      expect(sound.unlockCalls, 3);
      expect(sound.events, [
        'whisper_linear:tap',
        'whisper_linear:tap',
        'whisper_linear:newBest',
      ]);
      expect(haptics.performed, [
        HapticCue.selection,
        HapticCue.light,
        HapticCue.selection,
        HapticCue.light,
        HapticCue.heavy,
        HapticCue.heavy,
        HapticCue.medium,
      ]);
      expect(haptics.sustainedStarted, [const Duration(seconds: 1)]);
      expect(haptics.sustainedStopped, 1);
    });

    test(
      'suppresses muted channels independently and previews on enable',
      () async {
        final sound = _RecordingSoundPlayer();
        final haptics = _RecordingHapticPerformer();
        final controller = GameFeedbackController(
          soundPlayer: sound,
          hapticPerformer: haptics,
        );
        addTearDown(controller.dispose);

        await controller.setSoundEnabled(false);
        controller.onHit();
        expect(sound.events, isEmpty);
        expect(haptics.performed, [HapticCue.light]);

        // Re-enabling sound plays a preview tap immediately.
        await controller.setSoundEnabled(true);
        await controller.setHapticsEnabled(false);
        controller.onMiss();
        expect(sound.events, ['whisper_linear:tap']);
        expect(haptics.performed, [HapticCue.light]);

        // Re-enabling haptics triggers a confirmation selection pulse.
        await controller.setHapticsEnabled(true);
        expect(haptics.performed, [HapticCue.light, HapticCue.selection]);
      },
    );

    test(
      'loads persisted non-default settings and notifies listeners',
      () async {
        SharedPreferences.setMockInitialValues({
          'feedback_sound_enabled': false,
          'feedback_haptics_enabled': false,
        });
        final controller = GameFeedbackController(
          repository: SharedPrefsFeedbackSettingsRepository(),
          soundPlayer: _RecordingSoundPlayer(),
          hapticPerformer: _RecordingHapticPerformer(),
        );
        addTearDown(controller.dispose);

        var notifications = 0;
        controller.addListener(() => notifications++);

        await controller.load();

        expect(controller.soundEnabled, isFalse);
        expect(controller.hapticsEnabled, isFalse);
        expect(controller.soundPack, SoundPack.whisperLinear);
        expect(notifications, 1);
      },
    );

    test('does not let a slow load() overwrite a newer user toggle', () async {
      final repo = _DelayedFeedbackRepository();
      final controller = GameFeedbackController(
        repository: repo,
        soundPlayer: _RecordingSoundPlayer(),
        hapticPerformer: _RecordingHapticPerformer(),
      );
      addTearDown(controller.dispose);

      final loadFuture = controller.load();

      await controller.toggleSound();
      expect(controller.soundEnabled, isFalse);

      repo.loadCompleter.complete(
        const FeedbackSettings(soundEnabled: true, hapticsEnabled: true),
      );
      await loadFuture;

      expect(controller.soundEnabled, isFalse);
      expect(
        repo.lastSaved,
        const FeedbackSettings(soundEnabled: false, hapticsEnabled: true),
      );
    });

    test(
      'degrades gracefully when repository, audio, or haptics throw',
      () async {
        final controller = GameFeedbackController(
          repository: _ThrowingFeedbackRepository(),
          soundPlayer: _ThrowingSoundPlayer(),
          hapticPerformer: _ThrowingHapticPerformer(),
        );
        addTearDown(controller.dispose);

        await controller.load();
        expect(controller.soundEnabled, isTrue);
        expect(controller.hapticsEnabled, isTrue);

        controller.onPlayTapped();
        controller.onHit();
        controller.onMiss();
        controller.onNewBest();
        await controller.toggleSound();
        expect(controller.soundEnabled, isFalse);
      },
    );

    test('ignores mutations and cues cleanly after dispose()', () async {
      final sound = _RecordingSoundPlayer();
      final haptics = _RecordingHapticPerformer();
      final controller = GameFeedbackController(
        soundPlayer: sound,
        hapticPerformer: haptics,
      );

      controller.dispose();
      expect(sound.disposed, isTrue);

      await controller.setSoundEnabled(false);
      await controller.setHapticsEnabled(false);
      controller.onHit();

      expect(sound.events, isEmpty);
      expect(haptics.performed, isEmpty);
    });

    test(
      'setSoundPack previews only when sound is enabled and persists choice',
      () async {
        SharedPreferences.setMockInitialValues({});
        final sound = _RecordingSoundPlayer();
        final repo = SharedPrefsFeedbackSettingsRepository();
        final controller = GameFeedbackController(
          repository: repo,
          soundPlayer: sound,
          hapticPerformer: _RecordingHapticPerformer(),
        );
        addTearDown(controller.dispose);

        await controller.setSoundPack(SoundPack.liquidPlop);
        expect(controller.soundPack, SoundPack.liquidPlop);
        expect(sound.events, ['liquid_plop:tap']);
        expect((await repo.load()).soundPack, SoundPack.liquidPlop);

        await controller.setSoundEnabled(false);
        sound.events.clear();

        await controller.setSoundPack(SoundPack.zenStone);
        expect(controller.soundPack, SoundPack.zenStone);
        expect(sound.events, isEmpty);
        expect((await repo.load()).soundPack, SoundPack.zenStone);
      },
    );
  });
}
