import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/duration_formatter.dart';
import '../../stats/domain/best_times_repository.dart';
import '../domain/board.dart';
import 'play_screen.dart';

/// Landing screen designed in the Terminal Wayfinding signage grammar:
/// high-contrast black header band, yellow work field, square pictogram tiles,
/// and instant board-size selection with personal best visibility.
class HomeScreen extends StatefulWidget {
  final BestTimesRepository bestTimesRepository;

  const HomeScreen({super.key, required this.bestTimesRepository});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedSide = Board.defaultSide;
  Map<int, Duration?> _bestTimes = const {};
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_loadAllBestTimes());
  }

  Future<void> _loadAllBestTimes() async {
    final generation = ++_loadGeneration;
    final entries = await Future.wait(
      Board.standardSides.map((side) async {
        final best = await widget.bestTimesRepository.getBestTime(side);
        return MapEntry<int, Duration?>(side, best);
      }),
    );
    if (!mounted || generation != _loadGeneration) return;
    setState(() {
      _bestTimes = Map<int, Duration?>.fromEntries(entries);
    });
  }

  Future<void> _startGame() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlayScreen(
          boardSide: _selectedSide,
          bestTimesRepository: widget.bestTimesRepository,
        ),
      ),
    );
    if (!mounted) return;
    await _loadAllBestTimes();
  }

  void _selectSide(int side) {
    if (side == _selectedSide) return;
    setState(() {
      _selectedSide = side;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FocusGridPalette.of(context);
    final screenHeight = MediaQuery.sizeOf(context).height;
    final headerTopPad = (screenHeight * 0.045).clamp(24.0, 42.0);
    final headerBottomPad = (screenHeight * 0.036).clamp(24.0, 34.0);
    final bestTime = _bestTimes[_selectedSide];

    final isLight = Theme.of(context).brightness == Brightness.light;
    final headerDecoration = isLight
        ? BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(palette.headerBg, palette.ground, 0.16)!,
                palette.headerBg,
              ],
              stops: const [0.0, 0.45],
            ),
          )
        : BoxDecoration(color: palette.headerBg);

    return Scaffold(
      backgroundColor: palette.ground,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Full-bleed sign hero header band extending under the status bar
          // with a subtle warm yellow top glow in light mode.
          DecoratedBox(
            decoration: headerDecoration,
            child: SafeArea(
              bottom: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      headerTopPad,
                      20,
                      headerBottomPad,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const _WayfindingGridPictogram(),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'FocusGrid',
                                style: theme.textTheme.headlineLarge?.copyWith(
                                  fontSize: 34,
                                  height: 1.08,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                  color: palette.headerInk,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                'TABLICA SCHULTEGO · TRENING WZROKU',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  letterSpacing: 1.15,
                                  fontWeight: FontWeight.w700,
                                  color: palette.headerMuted,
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
          // Main yellow wayfinding work field.
          Expanded(
            child: SafeArea(
              top: false,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 480),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.start,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            'Znajdź liczby 1\u2060–\u2060${_selectedSide * _selectedSide}',
                                            style: theme
                                                .textTheme
                                                .headlineMedium
                                                ?.copyWith(
                                                  fontSize:
                                                      (constraints.maxWidth *
                                                              0.065)
                                                          .clamp(21.0, 26.0),
                                                  height: 1.18,
                                                  fontWeight: FontWeight.w800,
                                                  letterSpacing: -0.4,
                                                  color: palette.ink,
                                                ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            'W kolejności, jak najszybciej. Skup wzrok na środku planszy.',
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                                  color: palette.inkMuted,
                                                  fontWeight: FontWeight.w500,
                                                  height: 1.38,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    _BoardMiniPreview(
                                      side: _selectedSide,
                                      dimension: (constraints.maxWidth * 0.26)
                                          .clamp(88.0, 112.0),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 22),
                                Container(height: 2, color: palette.border),
                                const SizedBox(height: 14),
                                Text(
                                  'WYBIERZ PLANSZĘ',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    letterSpacing: 1.4,
                                    fontWeight: FontWeight.w800,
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
                                          onTap: () => _selectSide(
                                            Board.standardSides[i],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 14),
                                _BestTimeStrip(
                                  boardSide: _selectedSide,
                                  bestTime: bestTime,
                                ),
                                const SizedBox(height: 20),
                                _WayfindingStartButton(onPressed: _startGame),
                              ],
                            ),
                          ),
                        ),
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

/// Compact square preview of the selected grid size shown beside the hero copy.
///
/// Mirrors the actual gameplay board: even boards show the opaque black
/// fixation dot at the 4-cell intersection; odd boards highlight the center
/// tile subtly without a dot obstructing the center cell.
class _BoardMiniPreview extends StatelessWidget {
  final int side;
  final double dimension;

  const _BoardMiniPreview({required this.side, required this.dimension});

  @override
  Widget build(BuildContext context) {
    final palette = FocusGridPalette.of(context);
    final gap = switch (side) {
      <= 3 => 4.5,
      4 => 3.5,
      5 => 2.5,
      _ => 2.0,
    };
    final radius = switch (side) {
      <= 3 => 4.5,
      4 => 3.5,
      5 => 2.5,
      _ => 2.0,
    };
    final borderWidth = side >= 5 ? 1.5 : 2.0;
    final totalCells = side * side;
    final centerIndex = side.isOdd ? totalCells ~/ 2 : -1;

    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: dimension,
        child: Stack(
          fit: StackFit.expand,
          children: [
            GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              itemCount: totalCells,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: side,
                crossAxisSpacing: gap,
                mainAxisSpacing: gap,
              ),
              itemBuilder: (context, index) {
                final isCenterOddTile = index == centerIndex;
                return DecoratedBox(
                  decoration: BoxDecoration(
                    color: palette.card,
                    borderRadius: BorderRadius.circular(radius),
                    border: Border.all(
                      color: palette.border,
                      width: isCenterOddTile ? borderWidth + 0.8 : borderWidth,
                    ),
                  ),
                );
              },
            ),
            if (side.isEven)
              Center(
                child: Container(
                  width: 4.5,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: palette.ink,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Square inset pictogram matching airport wayfinding signage rules.
class _WayfindingGridPictogram extends StatelessWidget {
  const _WayfindingGridPictogram();

  @override
  Widget build(BuildContext context) {
    final palette = FocusGridPalette.of(context);

    return ExcludeSemantics(
      child: Container(
        width: 58,
        height: 58,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: palette.headerAccent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: GridView.count(
          crossAxisCount: 3,
          mainAxisSpacing: 3.5,
          crossAxisSpacing: 3.5,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (var i = 0; i < 9; i++)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: i == 4
                      ? palette.headerInk
                      : palette.headerBg.withAlpha(220),
                  borderRadius: BorderRadius.circular(1.5),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SizeCard extends StatelessWidget {
  final int side;
  final bool selected;
  final VoidCallback onTap;

  const _SizeCard({
    required this.side,
    required this.selected,
    required this.onTap,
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
      label: 'Plansza $side na $side',
      child: AnimatedContainer(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: selected ? palette.badgeBg : palette.card,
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
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$side×$side',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    height: 1.1,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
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

class _BestTimeStrip extends StatelessWidget {
  final int boardSide;
  final Duration? bestTime;

  const _BestTimeStrip({required this.boardSide, required this.bestTime});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FocusGridPalette.of(context);
    final hasRecord = bestTime != null;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.border, width: 2),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: palette.badgeBg,
              borderRadius: BorderRadius.circular(4),
            ),
            alignment: Alignment.center,
            child: Icon(
              hasRecord
                  ? Icons.emoji_events_rounded
                  : Icons.emoji_events_outlined,
              size: 18,
              color: palette.badgeInk,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              hasRecord
                  ? 'Najlepszy czas $boardSide×$boardSide: ${formatElapsed(bestTime!)}'
                  : 'Brak rekordu dla $boardSide×$boardSide',
              style: theme.textTheme.labelLarge?.copyWith(
                height: 1.2,
                color: palette.ink,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Full-width primary action styled with the signature edge-locked arrow tile.
class _WayfindingStartButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _WayfindingStartButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FocusGridPalette.of(context);
    final borderRadius = BorderRadius.circular(8);

    return Semantics(
      button: true,
      label: 'Zagraj',
      child: Material(
        color: palette.accent,
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          borderRadius: borderRadius,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: palette.ground,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    size: 20,
                    color: palette.ink,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    'Zagraj',
                    style: theme.textTheme.titleMedium?.copyWith(
                      height: 1.1,
                      color: palette.onAccent,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
