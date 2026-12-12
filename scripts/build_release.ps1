<#
.SYNOPSIS
    Builds the demo and live Android release APKs for Hermes and copies them to dist/.
#>
param(
    [string]$ApiUrl = 'https://hermes-api-ijen.onrender.com'
)

$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$appDir = Join-Path $repoRoot 'app'
$distDir = Join-Path $repoRoot 'dist'
$releaseApkPath = Join-Path $appDir 'build\app\outputs\flutter-apk\app-release.apk'
$buildDate = Get-Date -Format 'yyyy-MM-dd'

function Invoke-FlutterStep {
    param(
        [Parameter(Mandatory = $true)]
        [string]$StepLabel,

        [Parameter(Mandatory = $true)]
        [string[]]$Arguments
    )

    Write-Host "`n==> $StepLabel" -ForegroundColor Cyan
    # Windows PowerShell does not stop on non-zero exit codes from native binaries.
    $global:LASTEXITCODE = 0
    & flutter @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "Pasul '$StepLabel' a eșuat (cod de ieșire: $LASTEXITCODE)."
    }
}

function Build-ReleaseApk {
    param(
        [Parameter(Mandatory = $true)]
        [string]$VariantName,

        [Parameter(Mandatory = $true)]
        [string]$DartDefine,

        [Parameter(Mandatory = $true)]
        [string]$DestinationPath
    )

    Invoke-FlutterStep -StepLabel "Build release ($VariantName)" -Arguments @(
        'build', 'apk', '--release', "--dart-define=$DartDefine"
    )

    if (-not (Test-Path -LiteralPath $releaseApkPath)) {
        throw "APK-ul generat nu a fost găsit la: $releaseApkPath"
    }

    # Copy immediately because the next build overwrites app-release.apk.
    Copy-Item -LiteralPath $releaseApkPath -Destination $DestinationPath -Force
}

$pushedLocation = $false
try {
    if (-not (Test-Path -LiteralPath $appDir)) {
        throw "Directorul aplicației nu a fost găsit la: $appDir"
    }

    if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
        throw 'Comanda "flutter" nu este în PATH. Verifică instalarea Flutter SDK.'
    }

    New-Item -ItemType Directory -Path $distDir -Force | Out-Null

    Push-Location -LiteralPath $appDir
    $pushedLocation = $true

    Invoke-FlutterStep -StepLabel 'flutter clean' -Arguments @('clean')
    Invoke-FlutterStep -StepLabel 'flutter pub get' -Arguments @('pub', 'get')

    $demoApkPath = Join-Path $distDir "hermes-demo-$buildDate.apk"
    $liveApkPath = Join-Path $distDir "hermes-live-$buildDate.apk"

    Build-ReleaseApk -VariantName 'demo' -DartDefine 'DEMO=true' -DestinationPath $demoApkPath
    Build-ReleaseApk -VariantName 'live' -DartDefine "API_URL=$ApiUrl" -DestinationPath $liveApkPath

    Write-Host "`nBuild finalizat cu succes. APK-uri generate în dist/:" -ForegroundColor Green
    foreach ($apkPath in @($demoApkPath, $liveApkPath)) {
        $artifact = Get-Item -LiteralPath $apkPath
        $sizeMb = [math]::Round($artifact.Length / 1MB, 2).ToString(
            '0.00',
            [System.Globalization.CultureInfo]::InvariantCulture
        )
        Write-Host ("  - {0} ({1} MB)" -f $artifact.FullName, $sizeMb)
    }
}
catch {
    Write-Host "`nEROARE: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
finally {
    if ($pushedLocation) {
        Pop-Location
    }
}
