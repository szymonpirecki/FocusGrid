import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/duration_formatter.dart';
import '../../stats/domain/best_times_repository.dart';
import '../domain/board.dart';
import 'play_screen.dart';

/// Landing screen allowing the player to pick a board size and start playing.
class HomeScreen extends StatefulWidget {
  final BestTimesRepository bestTimesRepository;

  const HomeScreen({super.key, required this.bestTimesRepository});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedSide = Board.defaultSide;
  Duration? _selectedBestTime;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_loadBestTime(_selectedSide));
  }

  Future<void> _loadBestTime(int side) async {
    final generation = ++_loadGeneration;
    final best = await widget.bestTimesRepository.getBestTime(side);
    if (!mounted || generation != _loadGeneration) return;
    setState(() {
      _selectedBestTime = best;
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
    await _loadBestTime(_selectedSide);
  }

  void _selectSide(int side) {
    if (side == _selectedSide) return;
    setState(() {
      _selectedSide = side;
      _selectedBestTime = null;
    });
    unawaited(_loadBestTime(side));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bestTime = _selectedBestTime;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 32,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Center(child: _FocusGridMark()),
                          const SizedBox(height: 20),
                          Text(
                            'FocusGrid',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                              color: PaperZenColors.ink,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Znajdź liczby od 1 do ${_selectedSide * _selectedSide} w kolejności.\n'
                            'Skup wzrok na środku planszy.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              height: 1.45,
                              color: PaperZenColors.inkMuted,
                            ),
                          ),
                          const SizedBox(height: 36),
                          Text(
                            'ROZMIAR PLANSZY',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelSmall?.copyWith(
                              letterSpacing: 1.4,
                              fontWeight: FontWeight.w700,
                              color: PaperZenColors.inkMuted,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              for (
                                var i = 0;
                                i < Board.standardSides.length;
                                i++
                              ) ...[
                                if (i > 0) const SizedBox(width: 10),
                                Expanded(
                                  child: _SizeCard(
                                    side: Board.standardSides[i],
                                    selected:
                                        Board.standardSides[i] == _selectedSide,
                                    onTap: () =>
                                        _selectSide(Board.standardSides[i]),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 16),
                          _BestTimeBadge(
                            boardSide: _selectedSide,
                            bestTime: bestTime,
                          ),
                          const SizedBox(height: 28),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x221F5E4B),
                                  blurRadius: 14,
                                  offset: Offset(0, 6),
                                ),
                              ],
                            ),
                            child: FilledButton.icon(
                              onPressed: _startGame,
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 17,
                                ),
                                textStyle: theme.textTheme.titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.2,
                                    ),
                              ),
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: const Text('Zagraj'),
                            ),
                          ),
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
    );
  }
}

/// Minimalist 3x3 paper-tile emblem representing FocusGrid.
class _FocusGridMark extends StatelessWidget {
  const _FocusGridMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 68,
      height: 68,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: PaperZenColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: PaperZenColors.border),
        boxShadow: const [
          BoxShadow(
            color: PaperZenColors.shadow,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: GridView.count(
        crossAxisCount: 3,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (var i = 0; i < 9; i++)
            DecoratedBox(
              decoration: BoxDecoration(
                color: i == 4
                    ? PaperZenColors.accent
                    : PaperZenColors.cardFound,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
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

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected ? PaperZenColors.accentSoft : PaperZenColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? PaperZenColors.accent : PaperZenColors.border,
            width: selected ? 1.8 : 1,
          ),
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x161F5E4B),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ]
              : const [
                  BoxShadow(
                    color: PaperZenColors.shadow,
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
        ),
        child: Text(
          '$side×$side',
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? PaperZenColors.accent : PaperZenColors.ink,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

class _BestTimeBadge extends StatelessWidget {
  final int boardSide;
  final Duration? bestTime;

  const _BestTimeBadge({required this.boardSide, required this.bestTime});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasRecord = bestTime != null;

    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: hasRecord ? PaperZenColors.goldSoft : PaperZenColors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: hasRecord
                ? const Color(0xFFEBD3A7)
                : PaperZenColors.borderSubtle,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              hasRecord
                  ? Icons.emoji_events_rounded
                  : Icons.emoji_events_outlined,
              size: 16,
              color: hasRecord ? PaperZenColors.gold : PaperZenColors.inkMuted,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                hasRecord
                    ? 'Najlepszy czas $boardSide×$boardSide: ${formatElapsed(bestTime!)}'
                    : 'Brak rekordu dla $boardSide×$boardSide',
                textAlign: TextAlign.center,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: hasRecord
                      ? PaperZenColors.ink
                      : PaperZenColors.inkMuted,
                  fontWeight: hasRecord ? FontWeight.w600 : FontWeight.w500,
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
