# Proofline

[Source](https://github.com/loganuk/.net-blazor) · Intended host: `https://test.breffni.co.uk`

A standalone .NET 10 Blazor WebAssembly site about automated delivery. An illustrative checkout follows a discount rule through the software development life cycle, shows the cost of a missed defect and explains when manual testing makes sense. The guide and FAQ are HTML so visitors can read them immediately. Three Razor components run in the browser: a simulated release gate, a WCAG contrast calculator and an estimator for planned user acceptance testing (UAT) and one extra retest. No server, database or account is needed.

The UAT estimator assumes 1–30 business users and 1–10 software engineers attend both sessions at a fixed £45 per person per hour. It values staff time, not guaranteed cash savings.

## Run locally

Use the SDK pinned in [global.json](global.json), Node.js 26 and PowerShell 7.4 or newer. On Windows, if the SDK is installed in your profile rather than on PATH:

```powershell
$env:DOTNET_ROOT = "$HOME\.dotnet"
$env:PATH = "$env:DOTNET_ROOT;$env:PATH"
dotnet run --project .\src\Proofline --launch-profile http
```

Open `http://localhost:5136`. Stop the server with Ctrl+C.

## Run CI locally

From the repository root, run one command at a time. The script also detects the pinned SDK in your profile.

```powershell
pwsh -File .\ci\verify.ps1 -InstallBrowsers
pwsh -File .\ci\verify.ps1 -Weekly -InstallBrowsers
```

Each run replaces `artifacts/publish` and `artifacts/reports`. Omit `-InstallBrowsers` once the matching browsers are installed. Weekly checks require Chrome and use checksum-verified Lychee on Windows or Linux x64. Playwright starts a private server on port 4273. Run `npm run serve` after verification to preview the tested build yourself.

| Mode | Checks |
| --- | --- |
| Both | Locked NuGet restore, npm ci, .NET format and analyzers, Oxlint, Release build, xUnit, bUnit, Cobertura coverage, static publish and axe WCAG A/AA scans |
| Main | Desktop and mobile Chromium, keyboard journeys, viewport, release demo, contrast lab and FAQ |
| Weekly | The same journeys in Firefox and WebKit, three Lighthouse audits and Lychee link checks |

Build warnings, failed tests, serious/critical axe violations and broken test tooling fail CI. Lower-severity axe findings are logged. Broken links and Lighthouse targets are advisory: 90 performance/SEO and 95 accessibility/best practices. Automated checks do not replace keyboard, zoom and screen-reader reviews.

See `artifacts/reports/summary.md` and the CI job summary for results. The `quality-reports` artifact contains TRX, JUnit, coverage, the Playwright HTML report, failure traces/screenshots and weekly audits. No reports are deployed.

## GitHub Actions and Cloudflare Pages

[The workflow](.github/workflows/main.yml) checks only pushes to `main` (including merges) for deployment. Test branches and pull requests do not trigger it. Mondays at 03:37 UTC and **Run workflow** run weekly checks only. No deployment credentials are passed to the checks.

Before the first push to `main`:

1. In Cloudflare Workers & Pages, create a **Pages Direct Upload** project named `proofline-breffni`, production branch `main`. Do not enable native Git builds. If the name is unavailable, update `--project-name` in the workflow to match the project you create.
2. In the Pages project, add `test.breffni.co.uk` under **Custom domains**. Confirm only the `test` CNAME points to the project's assigned `pages.dev` hostname. Do not change the apex or `www`. If `test` is already in use, stop and resolve the conflict before changing DNS.
3. In GitHub repository **Settings > Secrets and variables > Actions**, set `CLOUDFLARE_ACCOUNT_ID` and `CLOUDFLARE_API_TOKEN` (Cloudflare Pages Edit on the target account). Do not put credentials in the app or source files.
4. Push to `main`. After checks pass, a separate job uploads the exact `artifacts/publish/wwwroot` artifact using the GitHub-only Wrangler action. It then checks `revision.txt` on the custom domain. Initial DNS/TLS provisioning can take longer than the check; retry the failed job once the domain is active. A failed verification does not roll back a deployment.

## Azure DevOps

Create an Azure Pipeline from [azure-pipelines.yml](azure-pipelines.yml), or include [ci/azure-steps.yml](ci/azure-steps.yml) in a job on an Ubuntu hosted agent. The template checks out this repository, installs .NET and Node, runs the same PowerShell checks and publishes test results, coverage and diagnostics. Scheduled builds select weekly mode; set the template parameter `weekly: true` to force it in another job.

Azure DevOps never deploys or needs Cloudflare secrets. The supplied pipeline mirrors the `main` and weekly triggers; leave it unregistered if GitHub is the only desired CI provider to avoid duplicate runs.
