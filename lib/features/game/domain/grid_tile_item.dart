/// Visual series of a board tile.
///
/// In [GameMode.switchGrid], [primary] maps to blue ascending tiles (`#60A3FB`)
/// and [secondary] maps to white descending tiles (`#FFFFFF`).
enum TileSeries { primary, secondary }

/// Immutable representation of a single tile/step on a FocusGrid board.
final class GridTileItem {
  /// Unique 0-based order of this tile in the round sequence (`0 .. N² - 1`).
  final int stepIndex;

  /// Numeric label displayed on the tile.
  final int value;

  /// Series distinguishing parallel sequences (e.g. blue vs white in Switch).
  final TileSeries series;

  const GridTileItem({
    required this.stepIndex,
    required this.value,
    required this.series,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GridTileItem &&
        other.stepIndex == stepIndex &&
        other.value == value &&
        other.series == series;
  }

  @override
  int get hashCode => Object.hash(stepIndex, value, series);

  @override
  String toString() {
    return 'GridTileItem(stepIndex: $stepIndex, value: $value, '
        'series: $series)';
  }
}
