#requires -Version 7.4
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

if ($IsWindows) {
    $platform = 'lychee-x86_64-pc-windows-msvc'
    $archive = "$platform.zip"
    $digest = '32975d1493ee1a975d6bb41e4fb56fe419cb442ded628bb772ba2e614acfacad'
} elseif ($IsLinux) {
    $platform = 'lychee-x86_64-unknown-linux-gnu'
    $archive = "$platform.tar.gz"
    $digest = '1f4e0ef7f6554a6ed33dd7ac144fb2e1bbed98598e7af973042fc5cd43951c9a'
} else {
    throw 'The weekly link check supports Windows and Linux x64.'
}

$tools = 'artifacts/tools'
New-Item -ItemType Directory $tools -Force | Out-Null
$url = "https://github.com/lycheeverse/lychee/releases/download/lychee-v0.24.2/$archive"
Invoke-WebRequest $url -OutFile "$tools/$archive"
if ((Get-FileHash "$tools/$archive" -Algorithm SHA256).Hash -ne $digest) {
    throw 'The Lychee release checksum did not match.'
}
if ($IsWindows) {
    Expand-Archive "$tools/$archive" -DestinationPath $tools -Force
    $lychee = "$tools/$platform/lychee.exe"
} else {
    tar -xzf "$tools/$archive" -C $tools
    $lychee = "$tools/$platform/lychee"
}

$site = 'artifacts/publish/wwwroot'
$PSNativeCommandUseErrorActionPreference = $false
& $lychee --no-progress --exclude-all-private --include-fragments --max-retries 1 --timeout 15 `
    --root-dir $site --format markdown --output artifacts/reports/links.md "$site/index.html"
if ($LASTEXITCODE -eq 2) {
    Write-Warning 'Lychee found broken links. See the quality summary.'
    exit 0
} elseif ($LASTEXITCODE) {
    throw "Lychee could not check the site (exit $LASTEXITCODE)."
}
