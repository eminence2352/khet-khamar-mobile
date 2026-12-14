param(
    [Parameter(Mandatory = $true)][string]$ServerIp,
    [ValidateRange(1,65535)][int]$Port = 5000,
    [ValidateSet('debug','release')][string]$BuildMode = 'release'
)
$ErrorActionPreference = 'Stop'
$taskAddress = $null
if (-not [Net.IPAddress]::TryParse($ServerIp, [ref]$taskAddress) -or $taskAddress.AddressFamily -ne [Net.Sockets.AddressFamily]::InterNetwork) {
    throw 'ServerIp must be the laptop IPv4 address shown by ipconfig.'
}
$taskRoot = Split-Path -Parent $PSScriptRoot
$taskUrl = "http://${ServerIp}:${Port}/api"
Invoke-RestMethod -Uri "$taskUrl/health" -TimeoutSec 5 | Out-Null
Push-Location (Join-Path $taskRoot 'mobile')
try {
    flutter build apk "--$BuildMode" "--dart-define=API_BASE_URL=$taskUrl"
    if ($LASTEXITCODE -ne 0) { throw 'APK build failed.' }
    $taskArtifacts = Join-Path $taskRoot 'artifacts'
    New-Item -ItemType Directory -Force -Path $taskArtifacts | Out-Null
    $taskApkName = "khet-khamar-lan-$BuildMode.apk"
    $taskApk = Join-Path $taskArtifacts $taskApkName
    Copy-Item -LiteralPath "build/app/outputs/flutter-apk/app-$BuildMode.apk" -Destination $taskApk
    $taskHash = (Get-FileHash -LiteralPath $taskApk -Algorithm SHA256).Hash
    Set-Content -LiteralPath "$taskApk.sha256" -Value "$taskHash  $taskApkName" -Encoding Ascii
    Write-Output "APK: $taskApk"
    Write-Output "On the phone's browser, check $taskUrl/health first. Keep both devices on the same Wi-Fi."
} finally { Pop-Location }
