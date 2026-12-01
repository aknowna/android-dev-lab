# Shared helpers for the Windows scripts. Dot-source this file.
$ErrorActionPreference = 'Stop'
$Root      = Split-Path $PSScriptRoot -Parent
$Tools     = Join-Path $Root 'tools\platform-tools'
$Adb       = Join-Path $Tools 'adb.exe'
$FastbootExe = Join-Path $Tools 'fastboot.exe'
$Backups   = Join-Path $Root 'backups'

# Expected device. Everything refuses to run against a different phone.
# Set $env:EXPECTED_CODENAME to your phone's ro.product.device (default: tonga).
$ExpectedCodename = if ($env:EXPECTED_CODENAME) { $env:EXPECTED_CODENAME } else { 'tonga' }

function Write-Step($msg) { Write-Host "==> $msg" -ForegroundColor Cyan }
function Write-Warn($msg) { Write-Host "!!  $msg" -ForegroundColor Yellow }

# Run a native command through cmd.exe so stdout/stderr are captured as plain text
# (PowerShell 5.1 wraps native stderr in error records otherwise).
function Invoke-Native([string]$exe, [string]$arguments) {
    $out = cmd /c "`"$exe`" $arguments 2>&1"
    return ($out -join "`n")
}

# Binary-safe: stream a command's stdout straight into a file via cmd.exe redirection.
# Never use PowerShell '>' for binary data in 5.1 - it re-encodes and corrupts it.
function Save-NativeBinary([string]$exe, [string]$arguments, [string]$outFile) {
    cmd /c "`"$exe`" $arguments > `"$outFile`""
    if ($LASTEXITCODE -ne 0) { throw "Command failed ($LASTEXITCODE): $exe $arguments" }
}

function Adb([string]$arguments)   { Invoke-Native $Adb $arguments }
function AdbSh([string]$command)   { Invoke-Native $Adb "shell $command" }
function Fastboot([string]$args2)  { Invoke-Native $FastbootExe $args2 }

function Assert-AdbDevice {
    $state = (Adb 'get-state').Trim()
    if ($state -ne 'device') {
        throw "adb state is '$state'. Connect the phone, enable USB debugging and tap Allow on the phone."
    }
    $dev = (AdbSh 'getprop ro.product.device').Trim()
    $prod = (AdbSh 'getprop ro.product.vendor.device').Trim()
    if ($dev -ne $ExpectedCodename -and $prod -ne $ExpectedCodename) {
        throw "Connected device is '$dev'/'$prod', expected '$ExpectedCodename'. Refusing to continue."
    }
    return (AdbSh 'getprop ro.serialno').Trim()
}

function Test-Root {
    $id = AdbSh "su -c id"
    return ($id -match 'uid=0')
}

function New-BackupDir([string]$serial, [string]$kind) {
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $dir = Join-Path $Backups "$stamp-$serial-$kind"
    New-Item -ItemType Directory -Force $dir | Out-Null
    return $dir
}

function Write-Manifest([string]$dir) {
    $manifest = Join-Path $dir 'SHA256SUMS.txt'
    Get-ChildItem $dir -Recurse -File | Where-Object { $_.Name -ne 'SHA256SUMS.txt' } | ForEach-Object {
        $h = (Get-FileHash $_.FullName -Algorithm SHA256).Hash.ToLower()
        $rel = $_.FullName.Substring($dir.Length + 1)
        "$h  $rel"
    } | Set-Content -Encoding utf8 $manifest
    return $manifest
}
