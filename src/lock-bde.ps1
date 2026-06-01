$logDir  = "$env:TEMP\lock-bde"
$logFile = "$logDir\lock-bde_$(Get-Date -Format 'yyyy-MM-dd').log"

if (-not (Test-Path $logDir)) {
    New-Item -ItemType Directory -Path $logDir | Out-Null
}

function Write-Log {
    param([string]$Message)
    $entry = "[$(Get-Date -Format 'HH:mm:ss')] $Message"
    $entry | Out-File -FilePath $logFile -Append -Encoding utf8
}

Write-Log "---- Invocation start ----"
Write-Log "Raw args: $($args -join ' | ')"

if (-not $args[0]) {
    Write-Log "ERROR: No argument received. Script was invoked without a drive path."
    exit 1
}

$drive = Split-Path -Qualifier $args[0]
Write-Log "Resolved drive: $drive"

try {
    $output = manage-bde -lock $drive -ForceDismount 2>&1
    Write-Log "manage-bde output: $output"
    Write-Log "Exit code: $LASTEXITCODE"
} catch {
    Write-Log "EXCEPTION: $_"
}

Write-Log "---- Invocation end ----"