using Bunit;
using Proofline.Pages;

namespace Proofline.Tests;

public class ComponentTests : BunitContext
{
    [Fact]
    public void UatAndRetestIncludeBothBusinessUsersAndEngineers()
    {
        var estimate = Render<UatCost>();
        estimate.Find("#people").Input("3");
        estimate.Find("#engineers").Input("2");
        estimate.Find("#hours").Input("4");
        estimate.Find("#minutes").Input("15");

        Assert.Equal(["£900", "£56.25", "£956.25"], estimate.FindAll("dd").Select(item => item.TextContent));
        estimate.Find("#minutes").Input("0");
        Assert.Equal(["£900", "£0", "£900"], estimate.FindAll("dd").Select(item => item.TextContent));
    }

    [Fact]
    public void AFailedCheckBlocksDeploymentUntilTheLabelIsRestored()
    {
        var pipeline = Render<PipelineDemo>();
        pipeline.Find("button").Click();
        Assert.Contains("Failed", pipeline.Find(".scan").TextContent);
        Assert.Contains("Skipped", pipeline.Find(".deploy").TextContent);
        pipeline.Find("button").Click();
        Assert.Contains("Ready", pipeline.Find(".deploy").TextContent);
    }

    [Theory]
    [InlineData("#767676", "passes", "#fff")]
    [InlineData("#777777", "fails", "#000")]
    public void PreviewUsesReadableTextAcrossTheAaThreshold(string background, string verdict, string ink)
    {
        var lab = Render<ContrastLab>();
        lab.Find("input").Input(background);
        Assert.Contains(verdict, lab.Find("[role=status]").TextContent);
        Assert.Contains($"color:{ink}", lab.Find(".example").GetAttribute("style"));
    }
}
