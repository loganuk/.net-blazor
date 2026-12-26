using Microsoft.AspNetCore.Components.WebAssembly.Hosting;
using Proofline.Pages;

var builder = WebAssemblyHostBuilder.CreateDefault(args);
builder.RootComponents.Add<PipelineDemo>("#pipeline");
builder.RootComponents.Add<ContrastLab>("#lab");
builder.RootComponents.Add<UatCost>("#uat-cost");

await builder.Build().RunAsync();
