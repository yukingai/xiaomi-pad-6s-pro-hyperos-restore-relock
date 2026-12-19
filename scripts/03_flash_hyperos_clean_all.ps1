<#
.SYNOPSIS
    Step 03 - Run flash_all.bat (clean-all flash) with safety guards and typed confirmation.

.DESCRIPTION
    Compatible with Windows PowerShell 5.1 (no && / || chains).
    1. Validates -RomDir and -FastbootDir are English-only, space-free paths
       (batch files and fastboot PATH handling break on spaces / Unicode paths).
    2. Re-audits flash_all.bat: must NOT contain `oem lock`
       (relocking belongs to flash_all_lock.bat / step 04 only).
    3. Prepends -FastbootDir to $env:Path so the bare `fastboot` calls inside
       flash_all.bat resolve.
    4. Checks the connected device: fastboot devices + getvar product must be `sheng`.
    5. Requires the user to type FLASH to confirm before running:
       cmd /c flash_all.bat
    NOTE: this script DOES execute fastboot via the ROM's own batch file - run it
    only on the intended device.

.EXAMPLE
    .\03_flash_hyperos_clean_all.ps1 -RomDir "D:\sheng_rom" -FastbootDir "D:\platform-tools"
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$RomDir,

    [string]$FastbootDir = "D:\platform-tools"
)

$ErrorActionPreference = "Stop"
Write-Host "=== Step 03: clean-all flash (flash_all.bat) ===" -ForegroundColor Cyan

# --- 1. Path validation: English-only, no spaces ---
foreach ($p in @($RomDir, $FastbootDir)) {
    if (-not (Test-Path -LiteralPath $p)) {
        Write-Error "Path does not exist: '$p'"
        exit 1
    }
    if ($p -match "\s") {
        Write-Error "Path contains spaces ('$p'). Move the tools/ROM to an English, space-free path."
        exit 1
    }
    if ($p -match "[^\x00-\x7F]") {
        Write-Error "Path contains non-ASCII characters ('$p'). Use an English-only path."
        exit 1
    }
}
Write-Host "[OK] Paths valid and space-free."

# --- 2. flash_all.bat must not contain oem lock ---
$batPath = Join-Path $RomDir "flash_all.bat"
if (-not (Test-Path -LiteralPath $batPath)) {
    Write-Error "flash_all.bat not found under '$RomDir'. Run step 02 first."
    exit 1
}
$batText = (Get-Content -LiteralPath $batPath) -join "`n"
if ($batText -match "oem\s+lock") {
    Write-Error "SAFETY STOP: flash_all.bat contains 'oem lock'. This is not a clean-all-only script. Abort."
    exit 1
}
if ($batText -notmatch "product:\s*sheng") {
    Write-Error "SAFETY STOP: flash_all.bat does not target product: sheng. Wrong package?"
    exit 1
}
Write-Host "[OK] flash_all.bat audited: targets 'sheng', no 'oem lock'."

# --- 3. Fastboot on PATH ---
if (-not (Test-Path -LiteralPath (Join-Path $FastbootDir "fastboot.exe"))) {
    Write-Error "fastboot.exe not found in '$FastbootDir'."
    exit 1
}
$env:Path = "$FastbootDir;$env:Path"
Write-Host "[OK] '$FastbootDir' prepended to PATH."

# --- 4. Device check ---
$devicesOutput = & fastboot devices 2>&1 | Out-String
if ($devicesOutput -notmatch "\bfastboot\b") {
    Write-Error "No device in fastboot mode. Check connection and bootloader state."
    exit 1
}
$productRaw = (& fastboot getvar product 2>&1 | Out-String)
if ($productRaw -notmatch "product:\s*sheng") {
    Write-Error ("Device product check failed - expected 'sheng'. Output:`n{0}" -f $productRaw.TrimEnd())
    exit 1
}
Write-Host "[OK] Device connected, product: sheng."

# --- 5. Typed confirmation ---
Write-Host ""
Write-Warning "This will CLEAN-ALL FLASH the device: all user data on the active slot(s) will be wiped."
$answer = Read-Host "Type FLASH (uppercase) to continue, anything else to abort"
if ($answer -cne "FLASH") {
    Write-Host "Aborted by user." -ForegroundColor Yellow
    exit 1
}

# --- 6. Execute flash_all.bat ---
Write-Host "`n--- Flashing (do not touch the device or cable) ---"
Push-Location $RomDir
try {
    # cmd /c so the batch file runs in its native environment.
    cmd /c flash_all.bat
    $exitCode = $LASTEXITCODE
} finally {
    Pop-Location
}

if ($exitCode -ne 0) {
    Write-Error ("flash_all.bat exited with code {0}. Review the output above." -f $exitCode)
    exit 1
}

Write-Host "`n=== Step 03 finished: clean-all flash completed ===" -ForegroundColor Green
Write-Host "Next: run scripts\04_verify_ab_and_relock_bl.ps1 after the device has booted successfully."
