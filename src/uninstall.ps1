#Requires -Version 5.1

$ErrorActionPreference = 'Stop'

$system32Ps = "$env:SystemRoot\System32\lock-bde.ps1"
$userPs     = "$env:USERPROFILE\.bin\lock-bde.ps1"
$regSys     = "HKCR\Drive\shell\lock-bde"
$regUser    = "HKCU\SOFTWARE\Classes\Drive\shell\lock-bde"

$isAdmin = ([System.Security.Principal.WindowsPrincipal][System.Security.Principal.WindowsIdentity]::GetCurrent()
           ).IsInRole([System.Security.Principal.WindowsBuiltInRole]::Administrator)

# When elevated, HKCU points to the Administrator's hive, not the invoking user's.
# Resolve the actual user's SID and target HKU\<SID> directly instead.
$sid          = ([System.Security.Principal.WindowsIdentity]::GetCurrent()).User.Value
$regUserBySid = "HKU\$sid\SOFTWARE\Classes\Drive\shell\lock-bde"

# Ensure HKU\<SID> is mounted
reg query "HKU\$sid" 2>$null 1>$null
if ($LASTEXITCODE -ne 0) {
    Write-Host "User hive not mounted under HKU, falling back to HKCU for detection." -ForegroundColor Yellow
    $regUserBySid = $regUser
}

# --- Detect all artifacts independently --------------------------------------

$hasSystem32Ps = Test-Path $system32Ps
$hasUserPs     = Test-Path $userPs

reg query $regSys       2>$null 1>$null; $hasRegSys  = $LASTEXITCODE -eq 0
reg query $regUserBySid 2>$null 1>$null; $hasRegUser = $LASTEXITCODE -eq 0

$anythingFound = $hasSystem32Ps -or $hasUserPs -or $hasRegSys -or $hasRegUser

if (-not $anythingFound) {
    Write-Host "Nothing to uninstall — no lock-bde artifacts detected." -ForegroundColor Yellow
    exit 0
}

# --- Report exactly what was found -------------------------------------------

Write-Host ""
Write-Host "Detected artifacts:" -ForegroundColor Cyan
if ($hasSystem32Ps) { Write-Host "  [FILE]      $system32Ps"               -ForegroundColor White }
if ($hasUserPs)     { Write-Host "  [FILE]      $userPs"                   -ForegroundColor White }
if ($hasRegSys)     { Write-Host "  [REGISTRY]  HKCR\Drive\shell\lock-bde" -ForegroundColor White }
if ($hasRegUser)    { Write-Host "  [REGISTRY]  HKCU\SOFTWARE\Classes\Drive\shell\lock-bde" -ForegroundColor White }

if (($hasSystem32Ps -and $hasUserPs) -or ($hasRegSys -and $hasRegUser)) {
    Write-Host ""
    Write-Host "  WARNING: Artifacts from multiple install types detected (sloppy install)." -ForegroundColor Yellow
}

Write-Host ""

# --- Elevation check ---------------------------------------------------------

$needsAdmin = $hasSystem32Ps -or $hasRegSys
if ($needsAdmin -and -not $isAdmin) {
    Write-Error "Some artifacts require elevation to remove (System32 file or HKCR registry entries). Re-run as Administrator."
    exit 1
}

# --- Confirm -----------------------------------------------------------------

$confirm = Read-Host "Proceed with complete removal of all detected artifacts? (y/n)"
if ($confirm -notmatch '^[Yy]') {
    Write-Host "Aborted." -ForegroundColor Yellow
    exit 0
}

Write-Host ""

# --- Remove all artifacts ----------------------------------------------------

$failed = $false

if ($hasSystem32Ps) {
    Remove-Item $system32Ps -Force
    Write-Host "Removed $system32Ps"
}

if ($hasUserPs) {
    Remove-Item $userPs -Force
    Write-Host "Removed $userPs"
}

if ($hasRegSys) {
    reg delete $regSys /f 2>$null
    if ($LASTEXITCODE -eq 0) {
        Write-Host "Removed HKCR registry entries."
    } else {
        Write-Host "WARNING: Failed to remove HKCR registry entries." -ForegroundColor Yellow
        $failed = $true
    }
}

if ($hasRegUser) {
    reg delete $regUserBySid /f 2>$null
    if ($LASTEXITCODE -eq 0) {
        Write-Host "Removed HKCU registry entries."
    } else {
        Write-Host "WARNING: Failed to remove HKCU registry entries." -ForegroundColor Yellow
        $failed = $true
    }
}

# --- Clean up .bin if empty --------------------------------------------------

$binDir = "$env:USERPROFILE\.bin"
if ((Test-Path $binDir) -and (-not (Get-ChildItem $binDir))) {
    Remove-Item $binDir -Force
    Write-Host ".bin directory was empty and has been removed."
} elseif (Test-Path $binDir) {
    Write-Host ".bin directory still has other files, leaving it in place."
}

Write-Host ""
if ($failed) {
    Write-Host "Uninstall completed with warnings — some artifacts may still remain." -ForegroundColor Yellow
} else {
    Write-Host "Uninstall complete." -ForegroundColor Green
}