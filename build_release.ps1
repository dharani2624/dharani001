param(
    [switch]$CreateKeystore,
    [string]$KeystorePath = "Source-Code\android\upload-keystore.jks",
    [string]$KeyAlias = "upload"
)

$ErrorActionPreference = "Stop"

Write-Host "=== Urbania Release Build Script ===" -ForegroundColor Cyan

# 1. Check required toolchain
$missing = @()
foreach ($tool in @("flutter", "java", "keytool")) {
    if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) {
        $missing += $tool
    }
}

if ($missing.Count -gt 0) {
    Write-Host ""
    Write-Host "MISSING REQUIRED TOOLS: $($missing -join ', ')" -ForegroundColor Red
    Write-Host "Install these tools first, restart PowerShell, and re-run .\build_release.ps1:"
    Write-Host "  1) JDK 17 (gives java, javac, keytool):  winget install EclipseAdoptium.Temurin.17.JDK"
    Write-Host "  2) Flutter SDK:                          https://docs.flutter.dev/get-started/install/windows/mobile"
    Write-Host "  3) Android Studio / Android SDK + cmdline-tools, then run: flutter doctor --android-licenses"
    exit 1
}

# 2. Optional release signing keystore (.jks)
if ($CreateKeystore) {
    if (Test-Path $KeystorePath) {
        Write-Host "Keystore already exists at $KeystorePath" -ForegroundColor Yellow
    } else {
        Write-Host "Generating Java Keystore (.jks) at $KeystorePath ..." -ForegroundColor Cyan
        New-Item -ItemType Directory -Force -Path (Split-Path $KeystorePath) | Out-Null
        keytool -genkey -v -keystore $KeystorePath -keyalg RSA -keysize 2048 -validity 10000 -alias $KeyAlias
    }
}

$sourceDir = Join-Path $PSScriptRoot "Source-Code"
$apkDir = Join-Path $PSScriptRoot "apk"
New-Item -ItemType Directory -Force -Path $apkDir | Out-Null

Push-Location $sourceDir
try {
    # 3. Generate missing Android/Web platform wrapper files cleanly without overwriting lib/ or assets/
    if (-not (Test-Path "android\gradlew.bat")) {
        Write-Host "Scaffolding Android & Web platform files via flutter create..." -ForegroundColor Cyan
        $mainBackup = Get-Content "lib\main.dart" -Raw
        $pubspecBackup = Get-Content "pubspec.yaml" -Raw
        $testBackup = Get-Content "test\widget_test.dart" -Raw
        flutter create . --project-name urbania --org com.example --platforms=android,web
        Set-Content "lib\main.dart" $mainBackup -NoNewline
        Set-Content "pubspec.yaml" $pubspecBackup -NoNewline
        Set-Content "test\widget_test.dart" $testBackup -NoNewline
    }

    Write-Host "Running flutter pub get..." -ForegroundColor Cyan
    flutter pub get

    Write-Host "Running flutter analyze..." -ForegroundColor Cyan
    flutter analyze

    Write-Host "Running flutter test..." -ForegroundColor Cyan
    flutter test

    Write-Host "Building release APK (.apk)..." -ForegroundColor Cyan
    flutter build apk --release

    Write-Host "Building release Android App Bundle (.aab)..." -ForegroundColor Cyan
    flutter build appbundle --release

    $apkOut = Join-Path $apkDir "urbania-1.0.0.apk"
    $aabOut = Join-Path $apkDir "urbania-1.0.0.aab"

    Copy-Item "build\app\outputs\flutter-apk\app-release.apk" $apkOut -Force
    Copy-Item "build\app\outputs\bundle\release\app-release.aab" $aabOut -Force

    Write-Host ""
    Write-Host "=== BUILD SUCCEEDED ===" -ForegroundColor Green
    Get-Item $apkOut, $aabOut | Select-Object FullName, @{Name="SizeMB";Expression={[math]::Round($_.Length / 1MB, 2)}} | Format-Table -AutoSize
}
finally {
    Pop-Location
}
