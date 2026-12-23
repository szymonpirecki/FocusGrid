import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'core/feedback/feedback_settings_repository.dart';
import 'core/feedback/game_feedback_controller.dart';
import 'core/feedback/sound_player_factory.dart';
import 'core/theme/app_theme.dart';
import 'features/game/data/shared_prefs_game_mode_repository.dart';
import 'features/game/domain/game_mode_repository.dart';
import 'features/game/presentation/home_screen.dart';
import 'features/stats/data/shared_prefs_best_times_repository.dart';
import 'features/stats/data/shared_prefs_echo_stats_repository.dart';
import 'features/stats/domain/best_times_repository.dart';
import 'features/stats/domain/echo_stats_repository.dart';

void main() {
  runApp(FocusGridApp(bestTimesRepository: SharedPrefsBestTimesRepository()));
}

class FocusGridApp extends StatefulWidget {
  final BestTimesRepository? bestTimesRepository;
  final EchoStatsRepository? echoStatsRepository;
  final GameModeRepository? gameModeRepository;
  final GameFeedbackController? feedbackController;
  final Random? modeSlotRandom;

  const FocusGridApp({
    super.key,
    this.bestTimesRepository,
    this.echoStatsRepository,
    this.gameModeRepository,
    this.feedbackController,
    this.modeSlotRandom,
  });

  @override
  State<FocusGridApp> createState() => _FocusGridAppState();
}

class _FocusGridAppState extends State<FocusGridApp> {
  BestTimesRepository? _ownedBestTimesRepository;
  EchoStatsRepository? _ownedEchoStatsRepository;
  GameModeRepository? _ownedGameModeRepository;
  GameFeedbackController? _ownedFeedbackController;

  BestTimesRepository get _bestTimesRepository =>
      widget.bestTimesRepository ??
      (_ownedBestTimesRepository ??= SharedPrefsBestTimesRepository());

  EchoStatsRepository get _echoStatsRepository =>
      widget.echoStatsRepository ??
      (_ownedEchoStatsRepository ??= SharedPrefsEchoStatsRepository());

  GameModeRepository get _gameModeRepository =>
      widget.gameModeRepository ??
      (_ownedGameModeRepository ??= SharedPrefsGameModeRepository());

  GameFeedbackController get _feedbackController =>
      widget.feedbackController ?? _ownedFeedbackController!;

  @override
  void initState() {
    super.initState();
    if (widget.feedbackController == null) {
      _createOwnedFeedbackController();
    }
  }

  @override
  void didUpdateWidget(covariant FocusGridApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.feedbackController == null &&
        widget.feedbackController != null) {
      _ownedFeedbackController?.dispose();
      _ownedFeedbackController = null;
    } else if (oldWidget.feedbackController != null &&
        widget.feedbackController == null) {
      _createOwnedFeedbackController();
    }
  }

  void _createOwnedFeedbackController() {
    final controller = GameFeedbackController(
      repository: SharedPrefsFeedbackSettingsRepository(),
      soundPlayer: createPlatformSoundPlayer(),
    );
    _ownedFeedbackController = controller;
    unawaited(controller.load());
  }

  @override
  void dispose() {
    _ownedFeedbackController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FocusGrid',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.dark,
      home: HomeScreen(
        bestTimesRepository: _bestTimesRepository,
        echoStatsRepository: _echoStatsRepository,
        gameModeRepository: _gameModeRepository,
        feedbackController: _feedbackController,
        modeSlotRandom: widget.modeSlotRandom,
      ),
    );
  }
}
