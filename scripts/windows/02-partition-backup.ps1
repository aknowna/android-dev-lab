<#
  FULL PARTITION BACKUP - needs root (Magisk). Read-only on the phone.

  Streams every raw partition from /dev/block/by-name to the PC, verifies each one
  with a SHA-256 computed on the phone AND on the PC, and writes a manifest.
  Also saves the eMMC boot areas (preloader) and the GPT partition tables.

  The irreplaceable MediaTek partitions (IMEI, radio calibration, device keys) are
  additionally copied into a separate CRITICAL folder. Copy that folder to a
  second location (USB stick / cloud you control) as soon as this finishes.

  Usage:
    .\02-partition-backup.ps1                 # everything except userdata
    .\02-partition-backup.ps1 -SkipSuper      # also skip 'super' (system/vendor/product, several GB;
                                              #   the stock firmware package contains it anyway)
    .\02-partition-backup.ps1 -Only nvram,nvdata,protect1,protect2   # just these
#>
param([switch]$SkipSuper, [string[]]$Only)
. "$PSScriptRoot\common.ps1"

# Partitions that cannot be regenerated from stock firmware. Lose these = no IMEI / no signal / broken DRM.
$Critical = 'nvram','nvdata','nvcfg','protect1','protect2','proinfo','persist','seccfg',
            'frp','metadata','md_udc','otp','efuse','sec1','para','expdb','logo','hw','prodpersist','utags','utagsBackup'

$serial = Assert-AdbDevice
if (-not (Test-Root)) {
    throw "No root. Open Magisk on the phone, run this again and approve the Superuser prompt for 'Shell'."
}

$dir = New-BackupDir $serial 'partitions'
$critDir = New-Item -ItemType Directory -Force (Join-Path $dir 'CRITICAL')
Write-Step "Backing up to $dir"

# Resolve by-name directory
$byName = '/dev/block/by-name'
if ((AdbSh "su -c 'ls $byName'") -match 'No such file') { $byName = '/dev/block/platform/bootdevice/by-name' }
AdbSh "su -c 'ls -l $byName'" | Set-Content -Encoding utf8 "$dir\by-name.txt"
AdbSh "su -c 'cat /proc/partitions'" | Set-Content -Encoding utf8 "$dir\proc-partitions.txt"
AdbSh 'getprop' | Set-Content -Encoding utf8 "$dir\getprop.txt"

$names = (AdbSh "su -c 'ls $byName'") -split "\s+" | Where-Object { $_ -and $_ -notmatch ':' } | Sort-Object -Unique
if ($Only) { $names = $names | Where-Object { $Only -contains $_ } }

# userdata: huge and encrypted. mmcblk0*: whole-disk / hardware-boot nodes that show up in
# by-name on this phone (mmcblk0 is the entire 62 GB chip); boot0/1 are handled separately below.
$skip = @('userdata','mmcblk0','mmcblk0boot0','mmcblk0boot1')
if ($SkipSuper) { $skip += 'super' }

$results = @()
function Backup-Block([string]$name, [string]$devPath, [string]$outFile) {
    $size = (AdbSh "su -c 'blockdev --getsize64 $devPath'").Trim()
    if ($size -notmatch '^\d+$') {
        Write-Warn "skipping $name (not a readable block device: $size)"
        return $null
    }
    Write-Step ("{0,-18} {1,14:N0} bytes" -f $name, [int64]$size)
    $devHash = ((AdbSh "su -c 'sha256sum $devPath'").Trim() -split '\s+')[0].ToLower()
    # exec-out needs the whole remote command wrapped in double quotes, or the
    # phone's shell treats "cat <path>" as a single word.
    Save-NativeBinary $Adb "exec-out `"su -c 'cat $devPath'`"" $outFile
    $pcHash = (Get-FileHash $outFile -Algorithm SHA256).Hash.ToLower()
    $pcSize = (Get-Item $outFile).Length
    $ok = ($devHash -eq $pcHash) -and ([int64]$size -eq $pcSize)
    if (-not $ok) { Write-Warn "$name MISMATCH (device $devHash / pc $pcHash, size $size vs $pcSize)" }
    [pscustomobject]@{ Name=$name; Bytes=$pcSize; DeviceSha256=$devHash; PcSha256=$pcHash; Verified=$ok }
}

foreach ($n in $names) {
    if ($skip -contains $n) { Write-Warn "skipping $n"; continue }
    $out = Join-Path $dir "$n.img"
    $r = Backup-Block $n "$byName/$n" $out
    if (-not $r) { continue }
    $results += $r
    if ($Critical -contains $n -and $r.Verified) { Copy-Item $out $critDir }
}

if (-not $Only) {
    # eMMC hardware boot partitions hold the MediaTek preloader
    foreach ($hw in 'mmcblk0boot0','mmcblk0boot1') {
        if ((AdbSh "su -c 'ls /dev/block/$hw'") -notmatch 'No such') {
            $r = Backup-Block $hw "/dev/block/$hw" (Join-Path $dir "$hw.img")
            if ($r) { $results += $r; if ($r.Verified) { Copy-Item (Join-Path $dir "$hw.img") $critDir } }
        }
    }
    # Primary GPT (first 34 x 512-byte sectors) and backup GPT (last 33 sectors) of the main disk
    Write-Step 'GPT tables'
    $diskBytes = [int64]((AdbSh "su -c 'blockdev --getsize64 /dev/block/mmcblk0'").Trim())
    $lastSkip = [int64]($diskBytes / 512) - 33
    Save-NativeBinary $Adb "exec-out `"su -c 'dd if=/dev/block/mmcblk0 bs=512 count=34 2>/dev/null'`"" "$dir\gpt-primary.bin"
    Save-NativeBinary $Adb "exec-out `"su -c 'dd if=/dev/block/mmcblk0 bs=512 skip=$lastSkip count=33 2>/dev/null'`"" "$dir\gpt-backup.bin"
    Copy-Item "$dir\gpt-primary.bin","$dir\gpt-backup.bin" $critDir
}

$results | Export-Csv -NoTypeInformation -Encoding utf8 "$dir\RESULTS.csv"
$bad = @($results | Where-Object { -not $_.Verified })
Write-Manifest $dir | Out-Null
Write-Manifest $critDir | Out-Null

Write-Host ''
if ($bad.Count) { Write-Warn "$($bad.Count) partition(s) failed verification: $($bad.Name -join ', '). Re-run with -Only <names>." }
else { Write-Step "All $($results.Count) partitions verified." }
Write-Host "NOW copy this folder somewhere off this PC: $critDir" -ForegroundColor Green
