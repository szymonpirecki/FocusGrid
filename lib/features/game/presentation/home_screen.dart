import 'dart:async';

import 'package:material_ui/material_ui.dart';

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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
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
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Icon(
                            Icons.grid_view_rounded,
                            size: 64,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'FocusGrid',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Znajdź liczby od 1 do ${_selectedSide * _selectedSide} w kolejności.\n'
                            'Skup wzrok na środku planszy.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 36),
                          Text(
                            'Rozmiar planszy',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 12),
                          SegmentedButton<int>(
                            segments: [
                              for (final side in Board.standardSides)
                                ButtonSegment<int>(
                                  value: side,
                                  label: Text('$side×$side'),
                                ),
                            ],
                            selected: {_selectedSide},
                            onSelectionChanged: (selection) {
                              final nextSide = selection.first;
                              setState(() {
                                _selectedSide = nextSide;
                                _selectedBestTime = null;
                              });
                              unawaited(_loadBestTime(nextSide));
                            },
                          ),
                          const SizedBox(height: 16),
                          _BestTimeBadge(
                            boardSide: _selectedSide,
                            bestTime: bestTime,
                          ),
                          const SizedBox(height: 28),
                          FilledButton.icon(
                            onPressed: _startGame,
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              textStyle: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('Zagraj'),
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

class _BestTimeBadge extends StatelessWidget {
  final int boardSide;
  final Duration? bestTime;

  const _BestTimeBadge({required this.boardSide, required this.bestTime});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasRecord = bestTime != null;

    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colorScheme.outlineVariant),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.emoji_events_outlined,
              size: 16,
              color: hasRecord
                  ? colorScheme.primary
                  : colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Text(
              hasRecord
                  ? 'Najlepszy czas $boardSide×$boardSide: ${formatElapsed(bestTime!)}'
                  : 'Brak rekordu dla $boardSide×$boardSide',
              style: theme.textTheme.labelMedium?.copyWith(
                color: hasRecord
                    ? colorScheme.onSurface
                    : colorScheme.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
