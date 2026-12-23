import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../core/feedback/game_feedback_controller.dart';
import '../../../core/feedback/sound_effect.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/duration_formatter.dart';
import '../../../core/utils/web_modal_backdrop.dart';
import '../../stats/domain/best_times_repository.dart';
import '../../stats/domain/echo_stats_repository.dart';
import '../domain/board.dart';
import '../domain/echo_config.dart';
import '../domain/game_mode.dart';
import '../domain/game_mode_repository.dart';
import 'echo_play_screen.dart';
import 'game_mode_presentation.dart';
import 'play_screen.dart';
import 'widgets/wayfinding_grid_pictogram.dart';

/// Landing screen designed in the Terminal Wayfinding signage grammar:
/// high-contrast black header band, yellow work field, square pictogram tiles,
/// and instant mode & board-size selection with personal best visibility.
class HomeScreen extends StatefulWidget {
  final BestTimesRepository bestTimesRepository;
  final EchoStatsRepository? echoStatsRepository;
  final GameModeRepository? gameModeRepository;
  final GameFeedbackController? feedbackController;
  final Random? modeSlotRandom;

  const HomeScreen({
    super.key,
    required this.bestTimesRepository,
    this.echoStatsRepository,
    this.gameModeRepository,
    this.feedbackController,
    this.modeSlotRandom,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  GameMode _selectedMode = GameMode.schulte;
  int _selectedSide = Board.defaultSide;
  int _selectedEchoLevel = EchoConfig.defaultLevel;
  int _selectedEchoRounds = EchoConfig.defaultRounds;
  late Map<GameMode, int> _modeSlots;
  Map<(GameMode, int), Duration?> _bestTimes = const {};
  Map<(int, int), int?> _echoBestAccuracies = const {};
  int _loadGeneration = 0;
  int _echoLoadGeneration = 0;
  bool _isNavigating = false;
  bool _userChangedMode = false;

  @override
  void initState() {
    super.initState();
    _modeSlots = GameMode.assignRandomSlots(
      boardSide: _selectedSide,
      random: widget.modeSlotRandom,
    );
    unawaited(_loadSelectedMode());
    unawaited(_loadAllBestTimes());
    unawaited(_loadAllEchoBestAccuracies());
  }

  Future<void> _loadSelectedMode() async {
    final repository = widget.gameModeRepository;
    if (repository == null) return;
    try {
      final mode = await repository.loadSelectedMode();
      if (!mounted || _userChangedMode) return;
      if (mode != _selectedMode) {
        setState(() {
          _selectedMode = mode;
        });
      }
    } on Object {
      // Fall back safely to GameMode.schulte when storage is unavailable.
    }
  }

  Future<void> _loadAllBestTimes() async {
    final generation = ++_loadGeneration;
    final pairs = [
      for (final mode in GameMode.values)
        if (mode.isTimedRace)
          for (final side in Board.standardSides) (mode, side),
    ];
    final entries = await Future.wait(
      pairs.map((pair) async {
        final (mode, side) = pair;
        try {
          final best = await widget.bestTimesRepository.getBestTime(
            side,
            mode: mode,
          );
          return MapEntry<(GameMode, int), Duration?>(pair, best);
        } on Object {
          return MapEntry<(GameMode, int), Duration?>(pair, null);
        }
      }),
    );
    if (!mounted || generation != _loadGeneration) return;
    setState(() {
      _bestTimes = Map<(GameMode, int), Duration?>.fromEntries(entries);
    });
  }

  Future<void> _loadAllEchoBestAccuracies() async {
    final repository = widget.echoStatsRepository;
    if (repository == null) return;
    final generation = ++_echoLoadGeneration;
    final pairs = [
      for (final level in EchoConfig.supportedLevels)
        for (final rounds in EchoConfig.supportedRounds) (level, rounds),
    ];
    final entries = await Future.wait(
      pairs.map((pair) async {
        final (level, rounds) = pair;
        try {
          final best = await repository.getBestAccuracy(
            nLevel: level,
            rounds: rounds,
          );
          return MapEntry<(int, int), int?>(pair, best);
        } on Object {
          return MapEntry<(int, int), int?>(pair, null);
        }
      }),
    );
    if (!mounted || generation != _echoLoadGeneration) return;
    setState(() {
      _echoBestAccuracies = Map<(int, int), int?>.fromEntries(entries);
    });
  }

  Future<void> _startGame() async {
    if (_isNavigating) return;
    _isNavigating = true;
    widget.feedbackController?.onPlayTapped();
    final isEcho = _selectedMode == GameMode.echo;
    try {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => isEcho
              ? EchoPlayScreen(
                  nLevel: _selectedEchoLevel,
                  rounds: _selectedEchoRounds,
                  echoStatsRepository: widget.echoStatsRepository,
                  feedbackController: widget.feedbackController,
                )
              : PlayScreen(
                  boardSide: _selectedSide,
                  mode: _selectedMode,
                  bestTimesRepository: widget.bestTimesRepository,
                  feedbackController: widget.feedbackController,
                ),
        ),
      );
    } finally {
      _isNavigating = false;
    }
    if (!mounted) return;
    if (isEcho) {
      await _loadAllEchoBestAccuracies();
    } else {
      await _loadAllBestTimes();
    }
  }

  void _selectMode(GameMode mode) {
    if (mode == _selectedMode) return;
    _userChangedMode = true;
    widget.feedbackController?.onSizeSelected();
    setState(() {
      _selectedMode = mode;
    });
    final repository = widget.gameModeRepository;
    if (repository != null) {
      unawaited(repository.saveSelectedMode(mode).catchError((Object _) {}));
    }
  }

  void _selectSide(int side) {
    if (side == _selectedSide) return;
    widget.feedbackController?.onSizeSelected();
    setState(() {
      _selectedSide = side;
      _modeSlots = GameMode.assignRandomSlots(
        boardSide: side,
        random: widget.modeSlotRandom,
      );
    });
  }

  void _selectEchoLevel(int level) {
    if (level == _selectedEchoLevel) return;
    widget.feedbackController?.onSizeSelected();
    setState(() {
      _selectedEchoLevel = level;
    });
  }

  void _selectEchoRounds(int rounds) {
    if (rounds == _selectedEchoRounds) return;
    widget.feedbackController?.onSizeSelected();
    setState(() {
      _selectedEchoRounds = rounds;
    });
  }

  @override
  void dispose() {
    setWebModalOpen(false);
    super.dispose();
  }

  Future<void> _openSettings() async {
    final controller = widget.feedbackController;
    if (controller == null) return;

    setWebModalOpen(true);
    try {
      await showDialog<void>(
        context: context,
        builder: (_) => _FeedbackSettingsDialog(controller: controller),
      );
    } finally {
      setWebModalOpen(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FocusGridPalette.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final accentAnimDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 200);
    final screenHeight = MediaQuery.sizeOf(context).height;
    final headerVertPad = (screenHeight * 0.032).clamp(20.0, 30.0);
    final bestTime = _bestTimes[(_selectedMode, _selectedSide)];
    final echoBestAccuracy =
        _echoBestAccuracies[(_selectedEchoLevel, _selectedEchoRounds)];
    final isEchoMode = _selectedMode == GameMode.echo;
    final modeParam = isEchoMode ? _selectedEchoLevel : _selectedSide;
    final modeConfig = GameModePresentation.forMode(_selectedMode);
    final accentColor = modeConfig.accentColor;

    return Scaffold(
      backgroundColor: palette.ground,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Wayfinding sign header card framed cleanly on the dark ground
          // below the iOS status bar.
          SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: AnimatedContainer(
                    key: const Key('home_header_banner'),
                    duration: accentAnimDuration,
                    curve: Curves.easeOut,
                    decoration: BoxDecoration(
                      color: accentColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: headerVertPad,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          WayfindingGridPictogram(accentColor: accentColor),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'FocusGrid',
                                  style: theme.textTheme.headlineLarge
                                      ?.copyWith(
                                        fontSize: 34,
                                        height: 1.08,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.4,
                                        color: palette.headerInk,
                                      ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  modeConfig.subtitle,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    letterSpacing: 0.4,
                                    fontWeight: FontWeight.w700,
                                    color: modeConfig.headerMutedColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Main dark wayfinding work field.
          Expanded(
            child: SafeArea(
              top: false,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final titleFontSize = (constraints.maxWidth * 0.052).clamp(
                    19.0,
                    21.5,
                  );
                  const titleLineHeight = 1.18;
                  final titleStyle = theme.textTheme.headlineMedium?.copyWith(
                    fontSize: titleFontSize,
                    height: titleLineHeight,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: palette.ink,
                  );
                  final titleBoxHeight =
                      (MediaQuery.textScalerOf(context).scale(titleFontSize) *
                              titleLineHeight)
                          .ceilToDouble();
                  const descriptionFontSize = 13.0;
                  const descriptionLineHeight = 1.3;
                  final minDescriptionHeight =
                      (MediaQuery.textScalerOf(context)
                                  .scale(descriptionFontSize) *
                              descriptionLineHeight *
                              2)
                          .ceilToDouble();
                  final gridDimension = (constraints.maxWidth * 0.32).clamp(
                    116.0,
                    128.0,
                  );
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Align(
                            alignment: Alignment.topCenter,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 480),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  18,
                                  20,
                                  8,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              SizedBox(
                                                height: titleBoxHeight,
                                                child: FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  alignment: Alignment.topLeft,
                                                  child: Text.rich(
                                                    modeConfig.titleSpan(
                                                      modeParam,
                                                    ),
                                                    key: const Key(
                                                      'home_mode_title',
                                                    ),
                                                    maxLines: 1,
                                                    style: titleStyle,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              ConstrainedBox(
                                                constraints: BoxConstraints(
                                                  minHeight:
                                                      minDescriptionHeight,
                                                ),
                                                child: Align(
                                                  alignment: Alignment.topLeft,
                                                  child: Text(
                                                    modeConfig.descriptionFor(
                                                      modeParam,
                                                    ),
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: theme
                                                        .textTheme
                                                        .bodyMedium
                                                        ?.copyWith(
                                                          fontSize:
                                                              descriptionFontSize,
                                                          color:
                                                              palette.inkMuted,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                          height:
                                                              descriptionLineHeight,
                                                        ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            _GameModeGridSelector(
                                              side: _selectedSide,
                                              selectedMode: _selectedMode,
                                              modeSlots: _modeSlots,
                                              dimension: gridDimension,
                                              onSelectMode: _selectMode,
                                            ),
                                            const SizedBox(height: 6),
                                            SizedBox(
                                              width: gridDimension,
                                              child: FittedBox(
                                                fit: BoxFit.scaleDown,
                                                child: Text(
                                                  'TAP COLOR',
                                                  maxLines: 1,
                                                  style: theme
                                                      .textTheme
                                                      .labelSmall
                                                      ?.copyWith(
                                                        fontSize: 10,
                                                        height: 1.1,
                                                        letterSpacing: 1.1,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: palette.inkMuted,
                                                      ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 5),
                                          ],
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 20),
                                    Container(height: 2, color: palette.border),
                                    const SizedBox(height: 14),
                                    if (isEchoMode) ...[
                                      Text(
                                        'STEPS BACK',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              letterSpacing: 1.4,
                                              fontWeight: FontWeight.w700,
                                              color: palette.ink,
                                            ),
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          for (
                                            var i = 0;
                                            i <
                                                EchoConfig
                                                    .supportedLevels
                                                    .length;
                                            i++
                                          ) ...[
                                            if (i > 0) const SizedBox(width: 8),
                                            Expanded(
                                              child: _OptionCard(
                                                key: Key(
                                                  'echo_level_${EchoConfig.supportedLevels[i]}',
                                                ),
                                                label:
                                                    '${EchoConfig.supportedLevels[i]}',
                                                semanticLabel:
                                                    '${EchoConfig.supportedLevels[i]} steps back',
                                                selected:
                                                    EchoConfig
                                                        .supportedLevels[i] ==
                                                    _selectedEchoLevel,
                                                accentColor: accentColor,
                                                verticalPadding: 11,
                                                onTap: () => _selectEchoLevel(
                                                  EchoConfig.supportedLevels[i],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        'ROUNDS',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              letterSpacing: 1.4,
                                              fontWeight: FontWeight.w700,
                                              color: palette.ink,
                                            ),
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          for (
                                            var i = 0;
                                            i <
                                                EchoConfig
                                                    .supportedRounds
                                                    .length;
                                            i++
                                          ) ...[
                                            if (i > 0) const SizedBox(width: 8),
                                            Expanded(
                                              child: _OptionCard(
                                                key: Key(
                                                  'echo_rounds_${EchoConfig.supportedRounds[i]}',
                                                ),
                                                label:
                                                    '${EchoConfig.supportedRounds[i]}',
                                                semanticLabel:
                                                    '${EchoConfig.supportedRounds[i]} rounds',
                                                selected:
                                                    EchoConfig
                                                        .supportedRounds[i] ==
                                                    _selectedEchoRounds,
                                                accentColor: accentColor,
                                                verticalPadding: 9,
                                                onTap: () => _selectEchoRounds(
                                                  EchoConfig.supportedRounds[i],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ] else ...[
                                      Text(
                                        'BOARD SIZE',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              letterSpacing: 1.4,
                                              fontWeight: FontWeight.w700,
                                              color: palette.ink,
                                            ),
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        children: [
                                          for (
                                            var i = 0;
                                            i < Board.standardSides.length;
                                            i++
                                          ) ...[
                                            if (i > 0) const SizedBox(width: 8),
                                            Expanded(
                                              child: _SizeCard(
                                                side: Board.standardSides[i],
                                                selected:
                                                    Board.standardSides[i] ==
                                                    _selectedSide,
                                                accentColor: accentColor,
                                                onTap: () => _selectSide(
                                                  Board.standardSides[i],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                    const SizedBox(height: 14),
                                    _BestRecordStrip(
                                      hasRecord: isEchoMode
                                          ? echoBestAccuracy != null
                                          : bestTime != null,
                                      label: isEchoMode
                                          ? (echoBestAccuracy != null
                                                ? 'Best accuracy: $echoBestAccuracy%'
                                                : 'No record yet')
                                          : (bestTime != null
                                                ? 'Best time: ${formatElapsed(bestTime)}'
                                                : 'No record yet'),
                                      accentColor: accentColor,
                                    ),
                                    const SizedBox(height: 18),
                                    _WayfindingStartButton(
                                      accentColor: accentColor,
                                      onPressed: _startGame,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (widget.feedbackController != null)
                            Align(
                              alignment: Alignment.bottomRight,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  8,
                                  16,
                                  12,
                                ),
                                child: IconButton(
                                  key: const Key('home_settings_button'),
                                  tooltip: 'Settings',
                                  onPressed: _openSettings,
                                  color: palette.ink,
                                  iconSize: 24,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints.tightFor(
                                    width: 48,
                                    height: 48,
                                  ),
                                  icon: const Icon(Icons.settings_rounded),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Interactive N×N mini-game selector grid matching the chosen board size.
///
/// Each available game mode occupies a distinct random cell (re-rolled on launch
/// and when board size changes, never on mode tap). Active mode fills solidly
/// with its accent color; inactive modes show a tinted dark tile with a crisp
/// accent border; remaining cells are non-interactive dark placeholders.
///
/// Tap detection uses a generous 24 dp hit radius (~48×48 dp touch target)
/// resolved to the nearest mode cell so 5×5 and 6×6 grids stay easy to tap.
class _GameModeGridSelector extends StatelessWidget {
  static const double _minHitRadius = 24.0;

  final int side;
  final GameMode selectedMode;
  final Map<GameMode, int> modeSlots;
  final double dimension;
  final ValueChanged<GameMode> onSelectMode;

  const _GameModeGridSelector({
    required this.side,
    required this.selectedMode,
    required this.modeSlots,
    required this.dimension,
    required this.onSelectMode,
  });

  double get _gap => switch (side) {
    <= 3 => 5.0,
    4 => 4.0,
    5 => 3.0,
    _ => 2.5,
  };

  void _handleGridTap(Offset localPosition) {
    final gap = _gap;
    final cellSize = (dimension - gap * (side - 1)) / side;
    final hitRadius = max(_minHitRadius, cellSize / 2);
    final maxDistSquared = hitRadius * hitRadius;

    GameMode? nearestMode;
    var bestDistSquared = double.infinity;

    for (final entry in modeSlots.entries) {
      final slotIndex = entry.value;
      final row = slotIndex ~/ side;
      final col = slotIndex % side;
      final cx = col * (cellSize + gap) + cellSize / 2;
      final cy = row * (cellSize + gap) + cellSize / 2;
      final dx = localPosition.dx - cx;
      final dy = localPosition.dy - cy;
      final distSquared = dx * dx + dy * dy;

      if (distSquared <= maxDistSquared && distSquared < bestDistSquared) {
        bestDistSquared = distSquared;
        nearestMode = entry.key;
      }
    }

    if (nearestMode != null) {
      onSelectMode(nearestMode);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = FocusGridPalette.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final animDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 200);
    final gap = _gap;
    final cornerRadius = switch (side) {
      <= 3 => 5.5,
      4 => 4.5,
      5 => 3.5,
      _ => 3.0,
    };
    final gameBorderWidth = side >= 6 ? 1.5 : 1.8;
    final emptyBorderWidth = side >= 5 ? 1.2 : 1.5;
    final radius = BorderRadius.circular(cornerRadius);
    final totalCells = side * side;
    final slotToMode = {
      for (final entry in modeSlots.entries) entry.value: entry.key,
    };

    return SizedBox.square(
      dimension: dimension,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (details) => _handleGridTap(details.localPosition),
        child: GridView.builder(
          key: const Key('home_mode_grid'),
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: totalCells,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: side,
            crossAxisSpacing: gap,
            mainAxisSpacing: gap,
          ),
          itemBuilder: (context, index) {
            final mode = slotToMode[index];
            if (mode == null) {
              return ExcludeSemantics(
                child: DecoratedBox(
                  key: Key('mode_grid_empty_$index'),
                  decoration: BoxDecoration(
                    color: palette.card,
                    borderRadius: radius,
                    border: Border.all(
                      color: palette.border,
                      width: emptyBorderWidth,
                    ),
                  ),
                ),
              );
            }

            final presentation = GameModePresentation.forMode(mode);
            final isSelected = mode == selectedMode;
            final fillColor = isSelected
                ? presentation.accentColor
                : Color.alphaBlend(
                    presentation.accentColor.withValues(alpha: 0.18),
                    palette.card,
                  );

            return Semantics(
              button: true,
              selected: isSelected,
              excludeSemantics: true,
              label: '${mode.label} mode',
              onTap: () => onSelectMode(mode),
              child: AnimatedContainer(
                key: Key('game_mode_tile_${mode.storageId}'),
                duration: animDuration,
                curve: Curves.easeOut,
                decoration: BoxDecoration(
                  color: fillColor,
                  borderRadius: radius,
                  border: Border.all(
                    color: presentation.accentColor,
                    width: gameBorderWidth,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  final String label;
  final String semanticLabel;
  final bool selected;
  final Color accentColor;
  final double verticalPadding;
  final VoidCallback onTap;

  const _OptionCard({
    super.key,
    required this.label,
    required this.semanticLabel,
    required this.selected,
    required this.accentColor,
    required this.onTap,
    this.verticalPadding = 14,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FocusGridPalette.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final borderRadius = BorderRadius.circular(8);

    return Semantics(
      button: true,
      selected: selected,
      excludeSemantics: true,
      label: semanticLabel,
      child: AnimatedContainer(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: selected ? accentColor : palette.card,
          borderRadius: borderRadius,
          border: Border.all(color: palette.border, width: 2),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: borderRadius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            borderRadius: borderRadius,
            child: Padding(
              padding: EdgeInsets.symmetric(
                vertical: verticalPadding,
                horizontal: 4,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    height: 1.1,
                    fontWeight: FontWeight.w700,
                    color: selected ? palette.badgeInk : palette.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SizeCard extends StatelessWidget {
  final int side;
  final bool selected;
  final Color accentColor;
  final VoidCallback onTap;

  const _SizeCard({
    required this.side,
    required this.selected,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _OptionCard(
      label: '$side×$side',
      semanticLabel: 'Board $side by $side',
      selected: selected,
      accentColor: accentColor,
      onTap: onTap,
    );
  }
}

class _BestRecordStrip extends StatelessWidget {
  final bool hasRecord;
  final String label;
  final Color accentColor;

  const _BestRecordStrip({
    required this.hasRecord,
    required this.label,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FocusGridPalette.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: palette.card,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: palette.border, width: 2),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              key: const Key('best_time_trophy_box'),
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: hasRecord ? accentColor : palette.ground,
                borderRadius: BorderRadius.circular(4),
                border: hasRecord
                    ? null
                    : Border.all(color: palette.border, width: 1.5),
              ),
              alignment: Alignment.center,
              child: Icon(
                hasRecord
                    ? Icons.emoji_events_rounded
                    : Icons.emoji_events_outlined,
                size: 18,
                color: hasRecord ? palette.badgeInk : palette.inkMuted,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  height: 1.2,
                  color: hasRecord ? palette.ink : palette.inkMuted,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Full-width primary Play CTA with a centered play icon and bold label.
class _WayfindingStartButton extends StatelessWidget {
  final Color accentColor;
  final VoidCallback onPressed;

  const _WayfindingStartButton({
    required this.accentColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FocusGridPalette.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final borderRadius = BorderRadius.circular(8);

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: 'Play',
      child: AnimatedContainer(
        key: const Key('home_play_button'),
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: accentColor,
          borderRadius: borderRadius,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: borderRadius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            borderRadius: borderRadius,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.play_arrow_rounded,
                      size: 28,
                      color: palette.onAccent,
                    ),
                    const SizedBox(width: 9),
                    Text(
                      'Play',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontSize: 23,
                        height: 1.05,
                        color: palette.onAccent,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact dark-mode dialog for toggling sound and haptic feedback.
class _FeedbackSettingsDialog extends StatelessWidget {
  final GameFeedbackController controller;

  const _FeedbackSettingsDialog({required this.controller});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FocusGridPalette.of(context);

    return Dialog(
      backgroundColor: palette.card,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: palette.border, width: 2),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Settings',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: palette.ink,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _SettingsToggleRow(
                    switchKey: const Key('settings_sound_switch'),
                    icon: controller.soundEnabled
                        ? Icons.volume_up_rounded
                        : Icons.volume_off_rounded,
                    title: 'Sound',
                    subtitle: 'Tap & new best cues',
                    value: controller.soundEnabled,
                    onChanged: (value) =>
                        unawaited(controller.setSoundEnabled(value)),
                    footer: _SoundPackDropdownSection(
                      selectedPack: controller.soundPack,
                      enabled: controller.soundEnabled,
                      onChanged: (pack) =>
                          unawaited(controller.setSoundPack(pack)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _SettingsToggleRow(
                    switchKey: const Key('settings_haptics_switch'),
                    icon: Icons.vibration_rounded,
                    title: 'Haptics',
                    subtitle: 'Tactile vibration feedback',
                    value: controller.hapticsEnabled,
                    onChanged: (value) =>
                        unawaited(controller.setHapticsEnabled(value)),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text(
                        'Done',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SettingsToggleRow extends StatelessWidget {
  final Key switchKey;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Widget? footer;

  const _SettingsToggleRow({
    required this.switchKey,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FocusGridPalette.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: palette.ground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: palette.border, width: 1.2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: palette.ink),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: palette.ink,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                key: switchKey,
                value: value,
                activeThumbColor: palette.onAccent,
                activeTrackColor: palette.accent,
                onChanged: onChanged,
              ),
            ],
          ),
          if (footer != null) ...[const SizedBox(height: 14), footer!],
        ],
      ),
    );
  }
}

class _SoundPackDropdownSection extends StatelessWidget {
  final SoundPack selectedPack;
  final bool enabled;
  final ValueChanged<SoundPack> onChanged;

  const _SoundPackDropdownSection({
    required this.selectedPack,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FocusGridPalette.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return IgnorePointer(
      ignoring: !enabled,
      child: AnimatedOpacity(
        opacity: enabled ? 1.0 : 0.45,
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 140),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'SOUND PACK',
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
                color: palette.inkMuted,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: palette.surfaceElevated,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: palette.border, width: 1),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<SoundPack>(
                  key: const Key('settings_sound_pack_dropdown'),
                  value: selectedPack,
                  isExpanded: true,
                  dropdownColor: palette.surfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                  iconEnabledColor: palette.accent,
                  iconDisabledColor: palette.inkMuted,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: palette.ink,
                  ),
                  items: [
                    for (final pack in SoundPack.values)
                      DropdownMenuItem<SoundPack>(
                        value: pack,
                        child: Text(
                          pack.displayName,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: pack == selectedPack
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: pack == selectedPack
                                ? palette.accent
                                : palette.ink,
                          ),
                        ),
                      ),
                  ],
                  onChanged: enabled
                      ? (pack) {
                          if (pack != null) onChanged(pack);
                        }
                      : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
