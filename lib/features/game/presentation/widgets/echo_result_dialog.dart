import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../stats/domain/echo_record_outcome.dart';
import '../../domain/echo_config.dart';
import '../../domain/echo_result.dart';

/// Result modal displayed after completing an Echo (Spatial N-Back) round.
///
/// Pops with the next `nLevel` to play (preserving `result.rounds`), or `null`
/// when returning to the main menu.
class EchoResultDialog extends StatelessWidget {
  final EchoResult result;
  final EchoRecordOutcome? recordOutcome;
  final Color accentColor;

  const EchoResultDialog({
    super.key,
    required this.result,
    required this.recordOutcome,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FocusGridPalette.of(context);
    final otherLevels = EchoConfig.supportedLevels
        .where((level) => level != result.nLevel)
        .toList(growable: false);
    final record = recordOutcome;
    final isNewRecord = record != null && record.isNewRecord;

    final badgeLabel = () {
      if (!isNewRecord) return null;
      final delta = record.delta;
      if (delta == null || delta <= 0) {
        return 'NEW BEST!';
      }
      return 'NEW BEST! (+$delta%)';
    }();

    return Dialog(
      backgroundColor: palette.card,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: palette.border, width: 2),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 28, 22, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${result.accuracyPercent}%',
                key: const Key('echo_result_accuracy'),
                textAlign: TextAlign.center,
                style: theme.textTheme.displayMedium?.copyWith(
                  height: 1.08,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6,
                  color: palette.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (badgeLabel != null) ...[
                const SizedBox(height: 14),
                Center(
                  child: Container(
                    key: const Key('echo_new_best_badge'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: accentColor,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      badgeLabel,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: palette.badgeInk,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ] else if (record != null) ...[
                const SizedBox(height: 10),
                Text(
                  'Best: ${record.bestAccuracy}%',
                  key: const Key('echo_result_best_text'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: palette.inkMuted,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: palette.ground,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: palette.border, width: 1),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Hits: ${result.hits}/${result.totalTargets} · False taps: ${result.falseAlarms}',
                    key: const Key('echo_result_summary'),
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontSize: 14.5,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      color: palette.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _EchoPlayAgainButton(
                label: 'Play again (${result.nLevel} back · ${result.rounds})',
                accentColor: accentColor,
                onPressed: () => Navigator.of(context).pop(result.nLevel),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (var i = 0; i < otherLevels.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () =>
                            Navigator.of(context).pop(otherLevels[i]),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 4,
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${otherLevels[i]} back',
                            maxLines: 1,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text(
                  'Main menu',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EchoPlayAgainButton extends StatelessWidget {
  final String label;
  final Color accentColor;
  final VoidCallback onPressed;

  const _EchoPlayAgainButton({
    required this.label,
    required this.accentColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FocusGridPalette.of(context);
    final borderRadius = BorderRadius.circular(8);

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: label,
      child: Material(
        color: accentColor,
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          borderRadius: borderRadius,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: theme.textTheme.titleSmall?.copyWith(
                    height: 1.1,
                    color: palette.onAccent,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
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
