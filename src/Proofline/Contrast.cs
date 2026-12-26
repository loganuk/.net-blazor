using System.Globalization;

namespace Proofline;

public static class Contrast
{
    public static double Ratio(string first, string second)
    {
        var a = Luminance(first);
        var b = Luminance(second);
        return (Math.Max(a, b) + 0.05) / (Math.Min(a, b) + 0.05);
    }

    // WCAG relative luminance is calculated in linear sRGB, not encoded RGB.
    private static double Luminance(string colour)
    {
        if (colour.Length != 7 || colour[0] != '#')
        {
            throw new FormatException("Expected a six-digit hex colour starting with #.");
        }

        double Channel(int start)
        {
            var value = byte.Parse(colour.AsSpan(start, 2), NumberStyles.AllowHexSpecifier, CultureInfo.InvariantCulture) / 255d;
            return value <= 0.04045 ? value / 12.92 : Math.Pow((value + 0.055) / 1.055, 2.4);
        }

        return 0.2126 * Channel(1) + 0.7152 * Channel(3) + 0.0722 * Channel(5);
    }
}
