<#
  STAGE ZERO SNAPSHOT - read-only, no root needed, safe to run any time.

  Records everything needed to identify the exact firmware this phone shipped with
  and to put it back: build fingerprint, carrier/software channel, bootloader state,
  partition layout, installed packages, settings.

  Usage:
    .\01-snapshot.ps1                 # adb info only
    .\01-snapshot.ps1 -Fastboot       # also reboots to bootloader for 'fastboot getvar all', then back
    .\01-snapshot.ps1 -Apks           # also pulls APKs of user-installed apps
    .\01-snapshot.ps1 -Sdcard         # also pulls internal storage (/sdcard) - photos etc. Can be large.
#>
param([switch]$Fastboot, [switch]$Apks, [switch]$Sdcard)
. "$PSScriptRoot\common.ps1"

$serial = Assert-AdbDevice
$dir = New-BackupDir $serial 'snapshot'
Write-Step "Saving snapshot to $dir"

# --- Identity / firmware ------------------------------------------------------
AdbSh 'getprop' | Set-Content -Encoding utf8 "$dir\getprop.txt"

$keys = 'ro.product.model','ro.product.device','ro.product.vendor.device','ro.boot.hardware.sku',
        'ro.build.fingerprint','ro.vendor.build.fingerprint','ro.build.id','ro.build.display.id',
        'ro.build.version.release','ro.build.version.security_patch','ro.carrier','ro.boot.carrier',
        'ro.mot.build.customerid','ro.mot.build.oem.product','ro.boot.hwrev','ro.boot.radio',
        'ro.board.platform','ro.hardware','ro.bootloader','ro.boot.verifiedbootstate',
        'ro.boot.flash.locked','ro.boot.vbmeta.device_state','ro.boot.slot_suffix',
        'ro.treble.enabled','ro.boot.dynamic_partitions','ro.product.first_api_level',
        'ro.build.ab_update','ro.virtual_ab.enabled','ro.crypto.state','ro.crypto.type'
$summary = foreach ($k in $keys) { "{0,-36} = {1}" -f $k, (AdbSh "getprop $k").Trim() }
$summary | Set-Content -Encoding utf8 "$dir\SUMMARY.txt"
$summary | Write-Host

# --- Layout / state -----------------------------------------------------------
AdbSh 'cat /proc/partitions'        | Set-Content -Encoding utf8 "$dir\proc-partitions.txt"
AdbSh 'ls -l /dev/block/by-name/'   | Set-Content -Encoding utf8 "$dir\by-name.txt"
AdbSh 'ls -l /dev/block/platform/*/by-name/' | Set-Content -Encoding utf8 "$dir\by-name-platform.txt"
AdbSh 'mount'                       | Set-Content -Encoding utf8 "$dir\mount.txt"
AdbSh 'df -h'                       | Set-Content -Encoding utf8 "$dir\df.txt"
AdbSh 'cat /proc/cmdline'           | Set-Content -Encoding utf8 "$dir\cmdline.txt"
AdbSh 'uname -a'                    | Set-Content -Encoding utf8 "$dir\uname.txt"
AdbSh 'dumpsys battery'             | Set-Content -Encoding utf8 "$dir\battery.txt"

# --- Software -----------------------------------------------------------------
AdbSh 'pm list packages -f -U --show-versioncode' | Set-Content -Encoding utf8 "$dir\packages-all.txt"
AdbSh 'pm list packages -3'                        | Set-Content -Encoding utf8 "$dir\packages-user.txt"
AdbSh 'pm list packages -d'                        | Set-Content -Encoding utf8 "$dir\packages-disabled.txt"
foreach ($ns in 'global','system','secure') {
    AdbSh "settings list $ns" | Set-Content -Encoding utf8 "$dir\settings-$ns.txt"
}

if ($Apks) {
    Write-Step 'Pulling user app APKs'
    $apkDir = New-Item -ItemType Directory -Force "$dir\apks"
    foreach ($line in (AdbSh 'pm list packages -3') -split "`n") {
        $pkg = ($line -replace '^package:','').Trim(); if (-not $pkg) { continue }
        $paths = (AdbSh "pm path $pkg") -split "`n" | ForEach-Object { ($_ -replace '^package:','').Trim() } | Where-Object { $_ }
        $pd = New-Item -ItemType Directory -Force (Join-Path $apkDir $pkg)
        foreach ($p in $paths) { Adb "pull `"$p`" `"$pd`"" | Out-Null }
    }
}

if ($Sdcard) {
    Write-Step 'Pulling /sdcard (this can take a while)'
    Adb "pull -a /sdcard/ `"$dir\sdcard`"" | Out-File -Encoding utf8 "$dir\sdcard-pull.log"
}

# --- Bootloader info ----------------------------------------------------------
if ($Fastboot) {
    Write-Step 'Rebooting to bootloader for getvar all (read-only)'
    Adb 'reboot bootloader' | Out-Null
    $ok = $false
    for ($i = 0; $i -lt 45; $i++) {
        Start-Sleep 2
        if ((Fastboot 'devices') -match $serial) { $ok = $true; break }
    }
    if ($ok) {
        Fastboot 'getvar all' | Set-Content -Encoding utf8 "$dir\fastboot-getvar-all.txt"
        Fastboot 'oem config' | Set-Content -Encoding utf8 "$dir\fastboot-oem-config.txt"
        Write-Step 'Rebooting back to Android'
        Fastboot 'reboot' | Out-Null
    } else {
        Write-Warn 'fastboot did not see the phone. Windows likely needs the Motorola/Google fastboot driver. Phone is sitting in bootloader: use volume keys to select START.'
    }
}

$m = Write-Manifest $dir
Write-Step "Done. Manifest: $m"
Write-Host  "Also write down the IMEI (dial *#06#) and keep it with the phone's box. Do not upload it anywhere."
