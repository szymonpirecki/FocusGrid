import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'core/feedback/feedback_settings_repository.dart';
import 'core/feedback/game_feedback_controller.dart';
import 'core/feedback/sound_player_factory.dart';
import 'core/theme/app_theme.dart';
import 'features/game/presentation/home_screen.dart';
import 'features/stats/data/shared_prefs_best_times_repository.dart';
import 'features/stats/domain/best_times_repository.dart';

void main() {
  runApp(FocusGridApp(bestTimesRepository: SharedPrefsBestTimesRepository()));
}

class FocusGridApp extends StatefulWidget {
  final BestTimesRepository? bestTimesRepository;
  final GameFeedbackController? feedbackController;

  const FocusGridApp({
    super.key,
    this.bestTimesRepository,
    this.feedbackController,
  });

  @override
  State<FocusGridApp> createState() => _FocusGridAppState();
}

class _FocusGridAppState extends State<FocusGridApp> {
  BestTimesRepository? _ownedBestTimesRepository;
  GameFeedbackController? _ownedFeedbackController;

  BestTimesRepository get _bestTimesRepository =>
      widget.bestTimesRepository ??
      (_ownedBestTimesRepository ??= SharedPrefsBestTimesRepository());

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
        feedbackController: _feedbackController,
      ),
    );
  }
}
