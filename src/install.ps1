#Requires -Version 5.1

$ErrorActionPreference = 'Stop'

$psSrc   = ".\lock-bde.ps1"
$regSys  = ".\Add_Lock_Drive_to_context_menu_system.reg"
$regUser = ".\Add_Lock_Drive_to_context_menu_user.reg"

# --- Preflight checks --------------------------------------------------------

# 1. Required source files present
foreach ($f in @($psSrc, $regSys, $regUser)) {
    if (-not (Test-Path $f)) {
        Write-Error "Missing required file: $f  (run install.ps1 from the same folder as the other files)"
        exit 1
    }
}

# 2. manage-bde available (BitLocker feature present)
if (-not (Get-Command manage-bde -ErrorAction SilentlyContinue)) {
    Write-Error "manage-bde not found. BitLocker tools may not be installed on this system."
    exit 1
}

# --- Prompt ------------------------------------------------------------------

Write-Host ""
Write-Host "Where would you like to install lock-bde?" -ForegroundColor Cyan
Write-Host "  [1] System-wide  (copies to System32, menu visible to all users) -- requires elevation"
Write-Host "  [2] User-only    (copies to ~/.bin, menu visible to current user only)"
Write-Host ""

do {
    $choice = Read-Host "Enter 1 or 2"
} while ($choice -notin @('1', '2'))

# --- Elevation check (system-wide only) --------------------------------------

if ($choice -eq '1') {
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
               ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $isAdmin) {
        Write-Error "System-wide install requires elevation. Re-run this script as Administrator."
        exit 1
    }
}

# --- Install -----------------------------------------------------------------

if ($choice -eq '1') {

    $dest = "$env:SystemRoot\System32\lock-bde.ps1"

    if (Test-Path $dest) {
        Write-Host "WARNING: $dest already exists and will be overwritten." -ForegroundColor Yellow
    }
    Copy-Item $psSrc $dest -Force
    Write-Host "lock-bde.ps1 copied to $dest"

    reg import $regSys
    if ($LASTEXITCODE -ne 0) {
        Write-Error "reg import failed (exit code $LASTEXITCODE)."
        exit 1
    }
    Write-Host "Registry entries imported (system-wide)."

} else {

    $binDir  = "$env:USERPROFILE\.bin"
    $psDest  = "$binDir\lock-bde.ps1"

    if (-not (Test-Path $binDir)) {
        New-Item -ItemType Directory -Path $binDir | Out-Null
        Write-Host ".bin directory created."
    } else {
        Write-Host ".bin directory already exists, skipping."
    }

    if (Test-Path $psDest) {
        Write-Host "WARNING: $psDest already exists and will be overwritten." -ForegroundColor Yellow
    }
    Copy-Item $psSrc $psDest -Force
    Write-Host "lock-bde.ps1 copied to $psDest"

    $regImport = Start-Process -FilePath "reg.exe" -ArgumentList "import `"$(Resolve-Path $regUser)`"" -Verb Open -PassThru -Wait
    if ($regImport.ExitCode -ne 0) {
        Write-Error "reg import failed (exit code $($regImport.ExitCode))."
        exit 1
    }
    Write-Host "Registry entries imported (user-only)."
    # Using this for the user value because USERPROFILE doesn't properly expand the path in regedit.
    $cmd = "powershell.exe -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$env:USERPROFILE\.bin\lock-bde.ps1`" %1"
    Set-ItemProperty -Path "HKCU:\SOFTWARE\Classes\Drive\shell\lock-bde\command" -Name "(default)" -Value $cmd
    Write-Host "Command path expanded and updated for current user."

}

Write-Host ""
Write-Host "Install complete." -ForegroundColor Green