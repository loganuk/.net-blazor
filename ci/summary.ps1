#requires -Version 7.4
param([switch] $Weekly)

$ErrorActionPreference = 'Stop'
$reports = 'artifacts/reports'
if (!(Test-Path $reports)) { return }

$summary = @(
    '## .NET and Blazor'
    ''
    if (Test-Path "$reports/dotnet.trx") {
        $counts = ([xml](Get-Content "$reports/dotnet.trx" -Raw)).TestRun.ResultSummary.Counters
        "$($counts.passed) of $($counts.total) tests passed; $($counts.failed) failed, $($counts.notExecuted) skipped."
    } else { 'No .NET test report. Check the build log.' }

    ''
    '## Playwright and axe'
    ''
    $browserReports = Get-ChildItem $reports -Filter browser.xml -File -Recurse
    if ($browserReports) {
        $suites = foreach ($report in $browserReports) {
            ([xml](Get-Content $report.FullName -Raw)).testsuites.testsuite
        }
        '| Browser | Passed | Failed | Skipped | Total |'
        '| --- | ---: | ---: | ---: | ---: |'
        foreach ($group in ($suites | Group-Object hostname)) {
            $total = ($group.Group | Measure-Object tests -Sum).Sum
            $failed = ($group.Group | Measure-Object failures -Sum).Sum + ($group.Group | Measure-Object errors -Sum).Sum
            $skipped = ($group.Group | Measure-Object skipped -Sum).Sum
            "| $($group.Name) | $($total - $failed - $skipped) | $failed | $skipped | $total |"
        }
    } else { 'No browser report. Check the test log.' }

    if ($Weekly) {
        ''
        '## Lighthouse (out of 100)'
        ''
        if (Test-Path "$reports/lighthouse/manifest.json") {
            $runs = Get-Content "$reports/lighthouse/manifest.json" -Raw | ConvertFrom-Json
            $targets = node -p "JSON.stringify(require('./.lighthouserc.cjs').ci.assert.assertions)" | ConvertFrom-Json -AsHashtable
            '| Category | Run 1 | Run 2 | Run 3 | Advisory target |'
            '| --- | ---: | ---: | ---: | ---: |'
            foreach ($key in $targets.Keys) {
                $name = $key.Split(':')[1]
                $values = foreach ($run in $runs) {
                    $score = $run.summary.$name
                    if ($null -eq $score) { 'N/A' } else { [math]::Round(100 * $score) }
                }
                "| $name | $($values -join ' | ') | $([math]::Round(100 * $targets[$key][1].minScore)) |"
            }
        } else { 'No Lighthouse report. Check the audit log.' }
        ''
        '## Lychee'
        ''
        if (Test-Path "$reports/links.md") { Get-Content "$reports/links.md" }
        else { 'No link report. Check the link checker log.' }
    }
)
$summary | Set-Content "$reports/summary.md" -Encoding utf8NoBOM
if ($env:GITHUB_STEP_SUMMARY) {
    $summary | Add-Content $env:GITHUB_STEP_SUMMARY -Encoding utf8NoBOM
} elseif ($env:TF_BUILD) {
    Write-Host "##vso[task.uploadsummary]$(Resolve-Path "$reports/summary.md")"
} else {
    $summary
}
