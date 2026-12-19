<#
.SYNOPSIS
    Step 04 - Verify A/B slot state and (optionally) the flash log, then relock the bootloader.

.DESCRIPTION
    Compatible with Windows PowerShell 5.1 (no && / || chains).
    1. Checks the device via fastboot getvar:
        product = sheng, current-slot = a,
        slot-unbootable:a = no, slot-unbootable:b = no,
        slot-successful:a = yes, unlocked = yes, anti = 1
    2. If -FlashLogPath is given, audits it for successful writes of the 7 key
       _ab partitions: boot_ab, init_boot_ab, vendor_boot_ab, dtbo_ab,
       vbmeta_ab, vbmeta_system_ab, recovery_ab.
    3. Only after all checks pass, requires the user to type RELOCK-CNXM and runs:
        fastboot oem lock
    NOTE: this script executes a fastboot command (oem lock) - run only on the
    intended device, and only after the clean-all ROM has booted successfully.

.EXAMPLE
    .\04_verify_ab_and_relock_bl.ps1 -FastbootDir "D:\platform-tools"
    .\04_verify_ab_and_relock_bl.ps1 -FlashLogPath "D:\sheng_rom\flash_log.txt"
#>
[CmdletBinding()]
param(
    [string]$FastbootDir = "D:\platform-tools",

    [string]$FlashLogPath
)

$ErrorActionPreference = "Stop"
Write-Host "=== Step 04: A/B verification & bootloader relock ===" -ForegroundColor Cyan

# --- 1. fastboot availability ---
if (-not (Test-Path -LiteralPath (Join-Path $FastbootDir "fastboot.exe"))) {
    Write-Error "fastboot.exe not found in '$FastbootDir'."
    exit 1
}
$env:Path = "$FastbootDir;$env:Path"

$devicesOutput = & fastboot devices 2>&1 | Out-String
if ($devicesOutput -notmatch "\bfastboot\b") {
    Write-Error "No device in fastboot mode."
    exit 1
}

# --- 2. getvar checks ---
function Get-Var {
    param([string]$Name)
    $raw = & fastboot getvar $Name 2>&1 | Out-String
    if ($raw -match ("{0}:\s*(.+)" -f [regex]::Escape($Name))) {
        return $Matches[1].Trim()
    }
    return $null
}

$expectations = @(
    @{ Name = "product";           Expected = "sheng" },
    @{ Name = "current-slot";      Expected = "a" },
    @{ Name = "slot-unbootable:a"; Expected = "no" },
    @{ Name = "slot-unbootable:b"; Expected = "no" },
    @{ Name = "slot-successful:a"; Expected = "yes" },
    @{ Name = "unlocked";          Expected = "yes" },
    @{ Name = "anti";              Expected = "1" }
)

$failed = $false
foreach ($e in $expectations) {
    $val = Get-Var $e.Name
    if ($val -eq $e.Expected) {
        Write-Host ("[OK]   {0}: {1}" -f $e.Name, $val) -ForegroundColor Green
    } else {
        Write-Host ("[FAIL] {0}: got '{1}', expected '{2}'" -f $e.Name, $val, $e.Expected) -ForegroundColor Red
        $failed = $true
    }
}
if ($failed) {
    Write-Error "Slot state does not match expectations. DO NOT relock."
    exit 1
}

# --- 3. Optional flash log audit (7 key _ab partitions) ---
if ($FlashLogPath) {
    Write-Host "`n--- Flash log audit ---"
    if (-not (Test-Path -LiteralPath $FlashLogPath)) {
        Write-Error "Flash log not found: '$FlashLogPath'"
        exit 1
    }
    $logText = (Get-Content -LiteralPath $FlashLogPath -ErrorAction SilentlyContinue) -join "`n"
    $abPartitions = @("boot_ab", "init_boot_ab", "vendor_boot_ab", "dtbo_ab",
                      "vbmeta_ab", "vbmeta_system_ab", "recovery_ab")
    $missing = @()
    foreach ($p in $abPartitions) {
        if ($logText -match [regex]::Escape($p)) {
            Write-Host ("[OK]   {0} write record found" -f $p) -ForegroundColor Green
        } else {
            Write-Host ("[FAIL] {0} write record NOT found" -f $p) -ForegroundColor Red
            $missing += $p
        }
    }
    if ($missing.Count -gt 0) {
        Write-Error ("Missing _ab write records: {0}. DO NOT relock." -f ($missing -join ", "))
        exit 1
    }
}

# --- 4. Typed confirmation & relock ---
Write-Host ""
Write-Warning "Relocking the bootloader wipes data and is only safe from a verified-booting state."
$answer = Read-Host "Type RELOCK-CNXM (uppercase) to run 'fastboot oem lock', anything else to abort"
if ($answer -cne "RELOCK-CNXM") {
    Write-Host "Aborted by user." -ForegroundColor Yellow
    exit 1
}

& fastboot oem lock
if ($LASTEXITCODE -ne 0) {
    Write-Error "'fastboot oem lock' failed (exit code $LASTEXITCODE)."
    exit 1
}

Write-Host "`n=== Step 04 finished: relock issued ===" -ForegroundColor Green
Write-Host "The device will wipe and reboot. After it returns, verify 'fastboot getvar unlocked' shows 'unlocked: no'."
Write-Host "If you see 'Find Device storage corrupted', heal it via an official recovery factory reset - do NOT flash persist.img."
