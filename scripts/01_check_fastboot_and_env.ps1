<#
.SYNOPSIS
    Step 01 - Check fastboot binary, host disk space, and device fastboot state.

.DESCRIPTION
    Compatible with Windows PowerShell 5.1 (no && / || chains).
    - Verifies fastboot.exe exists (default D:\platform-tools\fastboot.exe, override with -FastbootPath).
    - Reports free disk space on the drive holding the ROM workspace.
    - Runs `fastboot devices` and `fastboot getvar` to confirm:
        product = sheng, current-slot, unlocked, anti, battery-soc-ok.
    No flashing or state-changing commands are executed.

.EXAMPLE
    .\01_check_fastboot_and_env.ps1
    .\01_check_fastboot_and_env.ps1 -FastbootPath "E:\tools\platform-tools\fastboot.exe"
#>
[CmdletBinding()]
param(
    [string]$FastbootPath = "D:\platform-tools\fastboot.exe",
    [string]$ExpectedProduct = "sheng"
)

$ErrorActionPreference = "Stop"
Write-Host "=== Step 01: fastboot & environment check ===" -ForegroundColor Cyan

# --- 1. fastboot binary ---
if (-not (Test-Path -LiteralPath $FastbootPath)) {
    Write-Error "fastboot.exe not found at '$FastbootPath'. Install Google platform-tools or pass -FastbootPath."
    exit 1
}
$FastbootDir = Split-Path -Parent $FastbootPath
Write-Host "[OK] fastboot found: $FastbootPath"

# Put the fastboot dir on PATH (in-process only) so device tools resolve later.
if ($env:Path -notlike "*$FastbootDir*") {
    $env:Path = "$FastbootDir;$env:Path"
    Write-Host "[OK] prepended '$FastbootDir' to PATH (process-scoped)."
}

# --- 2. Disk free space (ROM + extraction needs > 20 GB) ---
$romDrive = (Get-PSDrive -Name ($FastbootPath.Substring(0, 1)))
$freeGB = [math]::Round($romDrive.Free / 1GB, 2)
Write-Host ("[INFO] Free space on drive {0}: {1} GB" -f $romDrive.Name, $freeGB)
if ($freeGB -lt 20) {
    Write-Warning "Less than 20 GB free - the ROM package plus extracted tree needs more room."
}

# --- 3. fastboot devices ---
Write-Host "`n--- fastboot devices ---"
$devicesOutput = & $FastbootPath devices 2>&1 | Out-String
Write-Host $devicesOutput.TrimEnd()
if ($devicesOutput -notmatch "\bfastboot\b") {
    Write-Warning "No device in fastboot mode detected. Check USB drivers/cable, or boot the device into bootloader mode."
    exit 1
}

# --- 4. fastboot getvar checks ---
Write-Host "`n--- fastboot getvar ---"
function Get-Var {
    param([string]$Name)
    $raw = & $FastbootPath getvar $Name 2>&1 | Out-String
    if ($raw -match ("{0}:\s*(.+)" -f [regex]::Escape($Name))) {
        return $Matches[1].Trim()
    }
    return $null
}

$product = Get-Var "product"
if ($product -ne $ExpectedProduct) {
    Write-Error "Device product is '$product', expected '$ExpectedProduct'. Wrong device or wrong ROM line."
    exit 1
}
Write-Host "[OK] product: $product"

foreach ($name in @("current-slot", "unlocked", "anti", "battery-soc-ok")) {
    $val = Get-Var $name
    if ($null -eq $val) {
        Write-Warning "$name : <not reported>"
    } else {
        Write-Host ("[OK] {0}: {1}" -f $name, $val)
    }
}

Write-Host "`n=== Step 01 finished: environment OK ===" -ForegroundColor Green
