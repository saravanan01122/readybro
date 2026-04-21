# Build and Deploy All Three ReadyBro Apps
# ==========================================
# Deploys Firestore rules/indexes + Cloud Functions from rbnet (master),
# then clean-builds and deploys hosting for all 3 apps.
#
# Usage: .\build_all.ps1              - Full deploy (Firestore + Functions + Hosting)
#        .\build_all.ps1 -HostingOnly - Skip Firestore rules/indexes and Cloud Functions

param(
    [switch]$HostingOnly
)

$ErrorActionPreference = "Stop"
$rootDir = Split-Path -Parent $MyInvocation.MyCommand.Path

Write-Host "`n=========================================" -ForegroundColor Cyan
Write-Host "  READYBRO MONOREPO - FULL DEPLOYMENT" -ForegroundColor Cyan
Write-Host "=========================================" -ForegroundColor Cyan

# ── Step 0: Deploy Firestore Rules, Indexes & Cloud Functions from rbnet (master) ──
if (-not $HostingOnly) {
    Write-Host "`n=== Deploying Firestore Rules & Indexes (from rbnet - master) ===" -ForegroundColor Magenta
    Set-Location "$rootDir\rbnet"
    firebase deploy --only firestore:rules,firestore:indexes
    if ($LASTEXITCODE -ne 0) { Write-Host "Firestore rules/indexes deploy FAILED" -ForegroundColor Red; exit 1 }
    Write-Host "Firestore rules & indexes deploy SUCCESS" -ForegroundColor Green

    Write-Host "`n=== Deploying Cloud Functions (from rbnet) ===" -ForegroundColor Magenta
    Set-Location "$rootDir\rbnet"
    firebase deploy --only functions
    if ($LASTEXITCODE -ne 0) { Write-Host "Cloud Functions deploy FAILED" -ForegroundColor Red; exit 1 }
    Write-Host "Cloud Functions deploy SUCCESS" -ForegroundColor Green
} else {
    Write-Host "`n[Skipping Firestore & Functions - HostingOnly mode]" -ForegroundColor Yellow
}

# ── Step 1: Clean Build All Apps ──
$apps = @(
    @{ Name = "EngineerBro"; Dir = "$rootDir\engineerbro" },
    @{ Name = "AdminBro";    Dir = "$rootDir\adminbro" },
    @{ Name = "ReadyBro";    Dir = "$rootDir\rbnet" }
)

foreach ($app in $apps) {
    Write-Host "`n=== Building $($app.Name) ===" -ForegroundColor Cyan
    Set-Location $app.Dir

    Write-Host "  Cleaning..." -ForegroundColor Yellow
    flutter clean
    if ($LASTEXITCODE -ne 0) { Write-Host "$($app.Name) clean FAILED" -ForegroundColor Red; exit 1 }

    Write-Host "  Getting dependencies..." -ForegroundColor Yellow
    flutter pub get
    if ($LASTEXITCODE -ne 0) { Write-Host "$($app.Name) pub get FAILED" -ForegroundColor Red; exit 1 }

    Write-Host "  Building web release..." -ForegroundColor Yellow
    flutter build web --release
    if ($LASTEXITCODE -ne 0) { Write-Host "$($app.Name) build FAILED" -ForegroundColor Red; exit 1 }

    Write-Host "$($app.Name) build SUCCESS" -ForegroundColor Green
}

# ── Step 2: Deploy Hosting for All Apps ──
foreach ($app in $apps) {
    Write-Host "`n=== Deploying $($app.Name) Hosting ===" -ForegroundColor Cyan
    Set-Location $app.Dir
    firebase deploy --only hosting
    if ($LASTEXITCODE -ne 0) { Write-Host "$($app.Name) deploy FAILED" -ForegroundColor Red; exit 1 }
    Write-Host "$($app.Name) deploy SUCCESS" -ForegroundColor Green
}

# ── Summary ──
Set-Location $rootDir
Write-Host "`n=========================================" -ForegroundColor Green
Write-Host "  ALL BUILDS AND DEPLOYMENTS COMPLETE!" -ForegroundColor Green
Write-Host "=========================================" -ForegroundColor Green
Write-Host "`nLive URLs:" -ForegroundColor Cyan
Write-Host "  ReadyBro:    https://ready-bro-b158a.web.app" -ForegroundColor White
Write-Host "  EngineerBro: https://engineerbro-990c5.web.app" -ForegroundColor White
Write-Host "  AdminBro:    https://adminbro-990c5.web.app" -ForegroundColor White
Write-Host ""
