# Deploy Both ReadyBro and EngineerBro Apps

Write-Host "`nDEPLOYING BOTH APPS TO PRODUCTION" -ForegroundColor Cyan
Write-Host "====================================" -ForegroundColor Cyan

$ErrorActionPreference = "Continue"
$rootDir = Split-Path -Parent $MyInvocation.MyCommand.Path

# Deploy ReadyBro
Write-Host "`n`nPART 1: DEPLOYING READYBRO CUSTOMER APP" -ForegroundColor Magenta
Write-Host "==========================================" -ForegroundColor Magenta
& "$rootDir\rbnet\deploy_readybro.ps1"
$readyBroSuccess = $?

# Deploy EngineerBro
Write-Host "`n`nPART 2: DEPLOYING ENGINEERBRO SERVICE PROVIDER APP" -ForegroundColor Magenta
Write-Host "===================================================" -ForegroundColor Magenta
& "$rootDir\engineerbro\deploy_engineerbro.ps1"
$engineerBroSuccess = $?

# Summary
Write-Host "`n`n📊 DEPLOYMENT SUMMARY" -ForegroundColor Cyan
Write-Host "=====================" -ForegroundColor Cyan

if ($readyBroSuccess) {
    Write-Host "`n✅ ReadyBro Customer App:" -ForegroundColor Green
    Write-Host "   🌐 https://ready-bro-b158a.web.app" -ForegroundColor White
} else {
    Write-Host "`n❌ ReadyBro Customer App: FAILED" -ForegroundColor Red
}

if ($engineerBroSuccess) {
    Write-Host "`n✅ EngineerBro Service Provider App: DEPLOYED" -ForegroundColor Green
    Write-Host "   Run 'firebase hosting:sites:list' to get URL" -ForegroundColor White
} else {
    Write-Host "`n❌ EngineerBro Service Provider App: FAILED" -ForegroundColor Red
}

Write-Host "`n`n🧪 NEXT STEPS:" -ForegroundColor Yellow
Write-Host "1. Test ReadyBro: Create a booking" -ForegroundColor White
Write-Host "2. Test EngineerBro: Accept the booking" -ForegroundColor White
Write-Host "3. Verify real-time sync between apps" -ForegroundColor White
Write-Host "4. Monitor Firebase Console for errors" -ForegroundColor White

Write-Host "`n" -ForegroundColor White
