import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/feedback/game_feedback_controller.dart';
import '../../../core/feedback/sound_effect.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/duration_formatter.dart';
import '../../../core/utils/web_modal_backdrop.dart';
import '../../stats/domain/best_times_repository.dart';
import '../domain/board.dart';
import 'play_screen.dart';
import 'widgets/wayfinding_grid_pictogram.dart';

/// Landing screen designed in the Terminal Wayfinding signage grammar:
/// high-contrast black header band, yellow work field, square pictogram tiles,
/// and instant board-size selection with personal best visibility.
class HomeScreen extends StatefulWidget {
  final BestTimesRepository bestTimesRepository;
  final GameFeedbackController? feedbackController;

  const HomeScreen({
    super.key,
    required this.bestTimesRepository,
    this.feedbackController,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedSide = Board.defaultSide;
  Map<int, Duration?> _bestTimes = const {};
  int _loadGeneration = 0;
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadAllBestTimes());
  }

  Future<void> _loadAllBestTimes() async {
    final generation = ++_loadGeneration;
    final entries = await Future.wait(
      Board.standardSides.map((side) async {
        try {
          final best = await widget.bestTimesRepository.getBestTime(side);
          return MapEntry<int, Duration?>(side, best);
        } on Object {
          return MapEntry<int, Duration?>(side, null);
        }
      }),
    );
    if (!mounted || generation != _loadGeneration) return;
    setState(() {
      _bestTimes = Map<int, Duration?>.fromEntries(entries);
    });
  }

  Future<void> _startGame() async {
    if (_isNavigating) return;
    _isNavigating = true;
    widget.feedbackController?.onPlayTapped();
    try {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PlayScreen(
            boardSide: _selectedSide,
            bestTimesRepository: widget.bestTimesRepository,
            feedbackController: widget.feedbackController,
          ),
        ),
      );
    } finally {
      _isNavigating = false;
    }
    if (!mounted) return;
    await _loadAllBestTimes();
  }

  void _selectSide(int side) {
    if (side == _selectedSide) return;
    widget.feedbackController?.onSizeSelected();
    setState(() {
      _selectedSide = side;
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
    final screenHeight = MediaQuery.sizeOf(context).height;
    final headerVertPad = (screenHeight * 0.032).clamp(20.0, 30.0);
    final bestTime = _bestTimes[_selectedSide];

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
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: palette.headerBg,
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
                          const WayfindingGridPictogram(),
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
                                  'Schulte Table · Visual Training',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    letterSpacing: 0.4,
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
          ),
          // Main dark wayfinding work field.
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
                                  24,
                                  20,
                                  12,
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
                                              Text(
                                                'Find numbers 1\u2060–\u2060${_selectedSide * _selectedSide}',
                                                style: theme
                                                    .textTheme
                                                    .headlineMedium
                                                    ?.copyWith(
                                                      fontSize:
                                                          (constraints.maxWidth *
                                                                  0.052)
                                                              .clamp(
                                                                19.0,
                                                                21.5,
                                                              ),
                                                      height: 1.18,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      letterSpacing: -0.4,
                                                      color: palette.ink,
                                                    ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                'Keep your eyes on the center and tap in order.',
                                                style: theme
                                                    .textTheme
                                                    .bodyMedium
                                                    ?.copyWith(
                                                      fontSize: 13.0,
                                                      color: palette.inkMuted,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      height: 1.35,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        _BoardMiniPreview(
                                          side: _selectedSide,
                                          dimension:
                                              (constraints.maxWidth * 0.26)
                                                  .clamp(88.0, 112.0),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 22),
                                    Container(height: 2, color: palette.border),
                                    const SizedBox(height: 14),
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
                                              onTap: () => _selectSide(
                                                Board.standardSides[i],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 14),
                                    _BestTimeStrip(bestTime: bestTime),
                                    const SizedBox(height: 20),
                                    _WayfindingStartButton(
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
      excludeSemantics: true,
      label: 'Board $side by $side',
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

class _BestTimeStrip extends StatelessWidget {
  final Duration? bestTime;

  const _BestTimeStrip({required this.bestTime});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FocusGridPalette.of(context);
    final hasRecord = bestTime != null;
    final label = hasRecord
        ? 'Best time: ${formatElapsed(bestTime!)}'
        : 'Best time: No record yet';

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
                label,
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
      excludeSemantics: true,
      label: 'Play',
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
                    'Play',
                    style: theme.textTheme.titleMedium?.copyWith(
                      height: 1.1,
                      color: palette.onAccent,
                      fontWeight: FontWeight.w700,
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
                  ),
                  const SizedBox(height: 8),
                  _SoundPackDropdownRow(
                    selectedPack: controller.soundPack,
                    enabled: controller.soundEnabled,
                    onChanged: (pack) =>
                        unawaited(controller.setSoundPack(pack)),
                  ),
                  const SizedBox(height: 8),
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

  const _SettingsToggleRow({
    required this.switchKey,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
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
      child: Row(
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
    );
  }
}

class _SoundPackDropdownRow extends StatelessWidget {
  final SoundPack selectedPack;
  final bool enabled;
  final ValueChanged<SoundPack> onChanged;

  const _SoundPackDropdownRow({
    required this.selectedPack,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FocusGridPalette.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return AnimatedOpacity(
      opacity: enabled ? 1.0 : 0.5,
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 140),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        decoration: BoxDecoration(
          color: palette.ground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: palette.border, width: 1.2),
        ),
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
