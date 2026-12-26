#requires -Version 7.4
[CmdletBinding()]
param(
    [switch] $Weekly,
    [switch] $InstallBrowsers,
    [ValidateSet('All', 'Build', 'Test', 'Publish')]
    [string] $Stage = 'All'
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
$env:DOTNET_CLI_TELEMETRY_OPTOUT = '1'
Push-Location (Split-Path $PSScriptRoot)
try {
    $sdk = (Get-Content global.json -Raw | ConvertFrom-Json).sdk.version
    if (Test-Path -LiteralPath "$HOME/.dotnet/sdk/$sdk") {
        $env:DOTNET_ROOT = "$HOME/.dotnet"
        $env:PATH = $env:DOTNET_ROOT + [IO.Path]::PathSeparator + $env:PATH
    }
    $site = 'artifacts/publish/wwwroot'
    $reports = 'artifacts/reports'
    $npm = if ($IsWindows) { 'npm.cmd' } else { 'npm' }
    if ($Stage -in 'All', 'Build') {
        if (Test-Path -LiteralPath 'artifacts/publish') {
            Remove-Item -LiteralPath 'artifacts/publish' -Recurse -Force
        }
        if (Test-Path -LiteralPath 'artifacts/reports') {
            Remove-Item -LiteralPath 'artifacts/reports' -Recurse -Force
        }
        New-Item -ItemType Directory -Path $reports | Out-Null

        dotnet restore Proofline.slnx --locked-mode
        & $npm ci --no-fund
        dotnet format Proofline.slnx --verify-no-changes --no-restore --severity warn
        & $npm run lint
        dotnet build Proofline.slnx -c Release --no-restore
    }
    if ($Stage -in 'All', 'Test') {
        dotnet test tests/Proofline.Tests -c Release --no-build --results-directory $reports `
            --logger 'trx;LogFileName=dotnet.trx' --collect 'XPlat Code Coverage'
    }
    if ($Stage -in 'All', 'Publish') {
        dotnet publish src/Proofline -c Release --no-restore -o artifacts/publish
        foreach ($file in 'index.html', 'css/app.css', 'mark.svg') {
            if (!(Get-Item -LiteralPath "$site/$file").Length) { throw "Empty publish file: $file" }
        }
        if (!(Get-ChildItem "$site/_framework/Proofline*.wasm")) { throw 'Missing Blazor application bundle.' }
        if ($env:GITHUB_SHA) {
            Set-Content "$site/revision.txt" $env:GITHUB_SHA -NoNewline -Encoding utf8NoBOM
        }
    }
    if ($Stage -ne 'All') { return }

    $failures = @()
    try {
        if ($InstallBrowsers) {
            if ($IsLinux) { & $npm run install:browsers -- --with-deps }
            else { & $npm run install:browsers }
        }
        & $npm run test:e2e
    } catch [System.Management.Automation.NativeCommandExitException] {
        $failures += "Playwright: $_"
    }
    if ($Weekly) {
        try {
            & $npm run test:lighthouse
        } catch [System.Management.Automation.NativeCommandExitException] {
            $failures += "Lighthouse: $_"
        }
        & "$PSScriptRoot/links.ps1"
    }
    if ($failures.Count) { throw ($failures -join "`n") }
} finally {
    try {
        if ($Stage -eq 'All') { & "$PSScriptRoot/summary.ps1" -Weekly:$Weekly }
    } finally {
        Pop-Location
    }
}
