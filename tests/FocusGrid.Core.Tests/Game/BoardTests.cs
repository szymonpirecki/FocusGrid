using FocusGrid.Core.Game;

namespace FocusGrid.Core.Tests.Game;

public class BoardTests
{
    private const int ExpectedSize = Board.DefaultSide * Board.DefaultSide;

    private readonly Board _board = new();

    [Fact]
    public void NewBoard_UsesDefaultSide()
    {
        Assert.Equal(Board.DefaultSide, _board.Side);
    }

    [Fact]
    public void NewBoard_HasCellForEachNumber()
    {
        Assert.Equal(ExpectedSize, _board.Size);
        Assert.Equal(ExpectedSize, _board.Values.Count);
    }

    [Fact]
    public void NewBoard_ContainsNoDuplicates()
    {
        Assert.Distinct(_board.Values);
    }

    [Fact]
    public void NewBoard_ContainsExactlyNumbersFromOneToSize()
    {
        var expected = Enumerable.Range(1, ExpectedSize);

        Assert.Equal(expected, _board.Values.Order());
    }

    [Fact]
    public void NewBoard_IsShuffled()
    {
        var sorted = Enumerable.Range(1, ExpectedSize);

        Assert.NotEqual(sorted, _board.Values);
    }

    [Theory]
    [InlineData(1)]
    [InlineData(0)]
    [InlineData(-1)]
    public void NewBoard_WithSideBelowMinimum_Throws(int side)
    {
        Assert.Throws<ArgumentOutOfRangeException>(() => new Board(side));
    }
}
