namespace Proofline.Tests;

public class ContrastTests
{
    [Theory]
    [InlineData("#000000", "#FFFFFF", 21)]
    [InlineData("#ffffff", "#ffffff", 1)]
    [InlineData("#ff0000", "#ffffff", 3.998)]
    [InlineData("#FFFFFF", "#767676", 4.542)]
    [InlineData("#777777", "#ffffff", 4.478)]
    public void CalculatesRelativeLuminanceRatio(string first, string second, double expected)
    {
        Assert.Equal(expected, Contrast.Ratio(first, second), 3);
        Assert.Equal(expected, Contrast.Ratio(second, first), 3);
    }

    [Theory]
    [InlineData("#xyzxyz")]
    [InlineData("#fff")]
    [InlineData("xffcc00")]
    public void RejectsInvalidColours(string colour)
    {
        Assert.Throws<FormatException>(() => Contrast.Ratio(colour, "#ffffff"));
    }
}
