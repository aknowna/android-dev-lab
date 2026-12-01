<#
  Re-checks every backup folder (or one you name) against its SHA256SUMS.txt.
  Run it after copying backups to another drive, and before you ever restore from one.

  Usage:
    .\03-verify.ps1                         # all folders under ..\backups
    .\03-verify.ps1 -Path E:\moto-backup\CRITICAL
#>
param([string]$Path)
. "$PSScriptRoot\common.ps1"

$targets = if ($Path) { Get-Item $Path } else {
    Get-ChildItem $Backups -Recurse -Filter SHA256SUMS.txt | ForEach-Object { $_.Directory }
}
$fail = 0
foreach ($t in $targets) {
    $sums = Join-Path $t.FullName 'SHA256SUMS.txt'
    if (-not (Test-Path $sums)) { Write-Warn "no manifest in $($t.FullName)"; $fail++; continue }
    $bad = 0; $n = 0
    foreach ($line in Get-Content $sums) {
        if ($line -notmatch '^([0-9a-f]{64})  (.+)$') { continue }
        $n++; $f = Join-Path $t.FullName $Matches[2]
        if (-not (Test-Path $f)) { Write-Warn "missing: $f"; $bad++; continue }
        if ((Get-FileHash $f -Algorithm SHA256).Hash.ToLower() -ne $Matches[1]) { Write-Warn "CORRUPT: $f"; $bad++ }
    }
    if ($bad) { Write-Warn "$($t.FullName): $bad of $n bad"; $fail++ } else { Write-Step "$($t.FullName): $n files OK" }
}
if ($fail) { exit 1 }
