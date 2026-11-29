const int Size = 5;

var board = InitBoard(Size);
PrintBoard(board);

static int[][] InitBoard(int size)
{
    var board = Enumerable
        .Range(1, size * size)
        .Shuffle()
        .Chunk(size)
        .ToArray();

    return CheckBoardValues(board);
}

static void PrintBoard(int[][] board)
{
    var rows = board
        .Select(row => string.Join(" ", row
            .Select(n => $"{n,3}")));

    Console.WriteLine(string.Join(Environment.NewLine, rows));
}

static int[][] CheckBoardValues(int[][] board)
{
    var expectedSet = new HashSet<int>(Enumerable
        .Range(1, board.Length * board.Length));

    var actualSet = board
        .SelectMany(row => row)
        .ToHashSet();

    if (!actualSet.SetEquals(expectedSet))
    {
        throw new ArgumentException(
            $"Invalid board values: {string.Join(",", actualSet)}",
            nameof(board));
    }

    return board;
}
