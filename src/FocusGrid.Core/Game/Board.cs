namespace FocusGrid.Core.Game;

public class Board
{
    public const int DefaultSide = 5;
    public const int MinSide = 2;

    public int Side { get; }
    public int Size { get; }

    public IReadOnlyList<int> Values { get; }

    public Board(int side = DefaultSide)
    {
        ArgumentOutOfRangeException.ThrowIfLessThan(side, MinSide);

        Side = side;
        Size = side * side;

        Values =
        [
            .. Enumerable
                .Range(1, Size)
                .Shuffle()
        ];
    }
}
