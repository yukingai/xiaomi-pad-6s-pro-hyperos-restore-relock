<#
.SYNOPSIS
    Step 02 - Test CDN mirrors, verify ROM MD5, extract .tgz, and audit flash_all.bat.

.DESCRIPTION
    Compatible with Windows PowerShell 5.1 (no && / || chains).
    1. Optional -TestCdn: probe official Xiaomi CDN mirrors (bigota returns 403;
       bn / cdnorg are expected to return 200).
    2. Verify the .tgz MD5 against -ExpectedMd5 (must match exactly).
    3. Extract with the Windows built-in `tar -xzf`.
    4. Audit the extracted flash_all.bat:
       - contains `product: sheng`
       - references anti_version.txt
       - does NOT contain `oem lock`
       - covers all 7 key _ab partitions:
         boot_ab, init_boot_ab, vendor_boot_ab, dtbo_ab,
         vbmeta_ab, vbmeta_system_ab, recovery_ab
    No fastboot commands are executed by this script.

.EXAMPLE
    .\02_verify_extract_audit_rom.ps1 -TgzPath "D:\rom\miui_SHENG_OS3.0.306.0.WNXCNXM_x.x.tgz" `
        -ExpectedMd5 "1e29f3b85543fec39ffdf0f6816d9ca6"
    .\02_verify_extract_audit_rom.ps1 ... -TestCdn
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$TgzPath,

    [Parameter(Mandatory = $true)]
    [string]$ExpectedMd5,

    [string]$ExtractDir = "D:\sheng_rom",

    [switch]$TestCdn
)

$ErrorActionPreference = "Stop"
Write-Host "=== Step 02: MD5 / extract / flash_all.bat audit ===" -ForegroundColor Cyan

# --- 0. Optional CDN mirror test ---
if ($TestCdn) {
    Write-Host "`n--- CDN mirror probe ---"
    $mirrors = @(
        "https://bigota.d.miui.com/",
        "https://bn.d.miui.com/",
        "https://cdnorg.d.miui.com/"
    )
    foreach ($url in $mirrors) {
        try {
            $resp = Invoke-WebRequest -Uri $url -Method Head -UseBasicParsing -TimeoutSec 15
            Write-Host ("[OK] {0} -> HTTP {1}" -f $url, $resp.StatusCode)
        } catch {
            $code = $null
            if ($_.Exception.Response) { $code = [int]$_.Exception.Response.StatusCode }
            Write-Warning ("{0} -> HTTP {1} (403 on bigota is a known detour: switch mirrors)" -f $url, $code)
        }
    }
}

# --- 1. Input file & MD5 ---
if (-not (Test-Path -LiteralPath $TgzPath)) {
    Write-Error "ROM archive not found: '$TgzPath'"
    exit 1
}

Write-Host "`n--- MD5 verification ---"
$actualMd5 = (Get-FileHash -LiteralPath $TgzPath -Algorithm MD5).Hash.ToLower()
$sizeBytes = (Get-Item -LiteralPath $TgzPath).Length
Write-Host ("[INFO] Size    : {0} bytes" -f $sizeBytes)
Write-Host ("[INFO] MD5     : {0}" -f $actualMd5)
Write-Host ("[INFO] Expected: {0}" -f $ExpectedMd5.ToLower())
if ($actualMd5 -ne $ExpectedMd5.ToLower()) {
    Write-Error "MD5 MISMATCH - the archive is corrupted or incomplete. Re-download."
    exit 1
}
Write-Host "[OK] MD5 verified."

# --- 2. Extraction with built-in tar ---
Write-Host "`n--- Extraction ---"
if (-not (Test-Path -LiteralPath $ExtractDir)) {
    New-Item -ItemType Directory -Path $ExtractDir -Force | Out-Null
}
# tar refuses to overwrite; extract into a clean target directory.
$existing = Get-ChildItem -LiteralPath $ExtractDir -Force
if ($existing) {
    Write-Error "Target '$ExtractDir' is not empty. Remove its contents first (watch for Windows directory handle locks)."
    exit 1
}
& tar -xzf "$TgzPath" -C "$ExtractDir"
if ($LASTEXITCODE -ne 0) {
    Write-Error "tar extraction failed (exit code $LASTEXITCODE)."
    exit 1
}
Write-Host "[OK] Extracted to $ExtractDir"

# --- 3. flash_all.bat audit ---
Write-Host "`n--- flash_all.bat audit ---"
$batPath = Join-Path $ExtractDir "flash_all.bat"
if (-not (Test-Path -LiteralPath $batPath)) {
    Write-Error "flash_all.bat not found under '$ExtractDir'."
    exit 1
}
$bat = Get-Content -LiteralPath $batPath -Encoding UTF8 -ErrorAction SilentlyContinue
if (-not $bat) {
    # Fall back to default encoding for non-UTF8 batch files.
    $bat = Get-Content -LiteralPath $batPath
}
$batText = ($bat -join "`n")

$checks = @()
$checks += @{ Label = "product: sheng present"; Ok = ($batText -match "product:\s*sheng") }
$checks += @{ Label = "anti_version.txt referenced"; Ok = ($batText -match "anti_version\.txt") }
$checks += @{ Label = "no 'oem lock' (relock belongs to flash_all_lock.bat)"; Ok = (-not ($batText -match "oem\s+lock")) }

$abPartitions = @("boot_ab", "init_boot_ab", "vendor_boot_ab", "dtbo_ab",
                  "vbmeta_ab", "vbmeta_system_ab", "recovery_ab")
$abFailures = @()
foreach ($p in $abPartitions) {
    if ($batText -notmatch [regex]::Escape($p)) { $abFailures += $p }
}
$checks += @{ Label = "all 7 key _ab partitions covered"; Ok = ($abFailures.Count -eq 0) }

$failed = $false
foreach ($c in $checks) {
    if ($c.Ok) {
        Write-Host ("[OK]   {0}" -f $c.Label) -ForegroundColor Green
    } else {
        Write-Host ("[FAIL] {0}" -f $c.Label) -ForegroundColor Red
        $failed = $true
    }
}
if ($abFailures.Count -gt 0) {
    Write-Warning ("Missing _ab partitions: {0}" -f ($abFailures -join ", "))
}
if ($failed) {
    Write-Error "flash_all.bat audit FAILED - do not flash this package."
    exit 1
}

Write-Host "`n=== Step 02 finished: ROM verified and audited ===" -ForegroundColor Green
