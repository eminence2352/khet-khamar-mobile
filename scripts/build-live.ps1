param([Parameter(Mandatory = $true)][string]$ApiBaseUrl)
$ErrorActionPreference = 'Stop'
$taskUrl = $ApiBaseUrl.TrimEnd('/')
$taskUri = $null
if (-not [Uri]::TryCreate($taskUrl, [UriKind]::Absolute, [ref]$taskUri) -or $taskUri.Scheme -ne 'https' -or $taskUri.AbsolutePath -ne '/api' -or $taskUri.UserInfo -or $taskUri.Query -or $taskUri.Fragment) {
    throw 'Use the deployed HTTPS API URL ending in /api.'
}
$taskHealth = Invoke-RestMethod -Uri "$taskUrl/health" -TimeoutSec 75
if ($taskHealth.status -ne 'ok') { throw 'The live API health check failed.' }
$taskRoot = Split-Path -Parent $PSScriptRoot
Push-Location (Join-Path $taskRoot 'mobile')
try {
    flutter build apk --release "--dart-define=API_BASE_URL=$taskUrl" "--dart-define=LIVE_API_BASE_URL=$taskUrl"
    if ($LASTEXITCODE -ne 0) { throw 'APK build failed.' }
    $taskArtifacts = Join-Path $taskRoot 'artifacts'
    New-Item -ItemType Directory -Force -Path $taskArtifacts | Out-Null
    $taskApk = Join-Path $taskArtifacts 'khet-khamar-live-demo.apk'
    Copy-Item -LiteralPath 'build/app/outputs/flutter-apk/app-release.apk' -Destination $taskApk
    $taskHash = (Get-FileHash -LiteralPath $taskApk -Algorithm SHA256).Hash
    Set-Content -LiteralPath "$taskApk.sha256" -Value "$taskHash  khet-khamar-live-demo.apk" -Encoding Ascii
    Write-Output "APK: $taskApk"
    Write-Output 'Demo signing only: configure a private release key before Play Store distribution.'
    Write-Output 'Server connection still supports the laptop demo URL.'
} finally { Pop-Location }
