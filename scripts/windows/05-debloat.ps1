<#
  Reversible debloat for a LineageOS GSI (written for LineageOS 21 on tonga).
  Uses "pm uninstall --user 0": hides the app for user 0, while the APK stays in /system.
  Undo everything:  .\05-debloat.ps1 -Restore
#>
param([switch]$Restore)
. "$PSScriptRoot\common.ps1"

$Packages = @(
    'org.lineageos.audiofx',          # AudioFX
    'com.android.calculator2',        # Calculator
    'org.lineageos.etar',             # Calendar
    'com.android.messaging',          # Messaging
    'org.lineageos.recorder',         # Recorder
    'com.android.dialer',             # Phone
    'org.lineageos.eleven',           # Music
    'org.lineageos.glimpse',          # Gallery
    'com.android.contacts',           # Contacts
    # Extra dead weight
    'com.android.egg',                # Easter egg
    'com.android.dreams.basic',       # Screensaver
    'com.android.dreams.phototable',  # Screensaver
    'com.android.wallpaper.livepicker',
    'org.lineageos.backgrounds',
    'com.android.printspooler',
    'com.android.bips',               # Built-in print service
    'com.android.bookmarkprovider',
    'com.google.android.apps.googlecamera.fishfood',  # Lens launcher stub
    'com.android.apps.tag',           # NFC tag viewer
    'com.android.stk',                # SIM toolkit
    'com.android.simappdialog',
    'com.android.cellbroadcastreceiver',
    'com.android.smspush',            # WAP push
    'com.android.mms.service',
    'com.stevesoltys.seedvault',      # Backup
    'com.android.calllogbackup',
    'com.android.emergency',          # Emergency info
    'com.android.managedprovisioning',# Work profile setup
    'me.phh.qcrilam',                 # Qualcomm RIL helper (useless on MTK)
    # Round 2: RAM trim (measured with dumpsys meminfo)
    'com.android.settings.intelligence',       # Settings search indexer (~76 MB while active)
    'com.android.cellbroadcastreceiver.module',# Emergency alerts module (~14 MB)
    # com.android.devicelockcontroller (~11 MB) is a framework "protected package":
    # uninstall/disable are refused even as root, so it stays.
    'com.android.statementservice',            # App-link verifier (~9 MB)
    'com.android.healthconnect.controller',    # Health Connect UI (~9 MB)
    'com.android.nfc'                          # NFC stack; tonga has no NFC hardware
    # Round 3 (launcher swap to KISS) was tried and reverted: no RAM gain.
)

$serial = (Adb 'get-serialno').Trim()
$log = Join-Path $Root "backups\debloat-$serial.log"
foreach ($p in $Packages) {
    if ($Restore) { $r = AdbSh "cmd package install-existing --user 0 $p" }
    else          { $r = AdbSh "pm uninstall -k --user 0 $p" }
    $line = '{0,-48} {1}' -f $p, ($r.Trim() -replace "`n",' ')
    $line; Add-Content -Encoding utf8 $log "$(Get-Date -Format s) $(if($Restore){'RESTORE'}else{'REMOVE'}) $line"
}
