<#
  Read-only hardware/feature check for a GSI, over adb (no root needed).
  Prints a summary table and saves the raw dumps to backups\<stamp>-<serial>-hwcheck\.
#>
. "$PSScriptRoot\common.ps1"
$serial = (Adb 'get-serialno').Trim()
$dir = New-BackupDir $serial 'hwcheck'

function Dump([string]$name, [string]$cmd) {
    $o = AdbSh $cmd
    $o | Set-Content -Encoding utf8 (Join-Path $dir "$name.txt")
    return $o
}
function Prop([string]$p) { (AdbSh "getprop $p").Trim() }

$r = [ordered]@{}

# Wi-Fi
$wifi = Dump 'wifi' 'dumpsys wifi'
$r['Wi-Fi enabled']   = [bool]($wifi -match 'Wi-Fi is enabled')
$r['Wi-Fi connected'] = [bool]($wifi -match 'mNetworkInfo.*state: CONNECTED|curState=L2ConnectedState|curState=.*Connected')
$scan = ([regex]::Matches($wifi, 'SSID: ')).Count
$r['Wi-Fi scan results'] = $scan

# Bluetooth
$bt = Dump 'bluetooth' 'dumpsys bluetooth_manager'
$r['Bluetooth state'] = (([regex]::Match($bt, 'state: (\w+)')).Groups[1].Value)
$r['Bluetooth address present'] = [bool]($bt -match 'address: [0-9A-F]{2}:')

# Telephony / SIM / modem
$tel = Dump 'telephony' 'dumpsys telephony.registry'
$r['SIM state']        = Prop 'gsm.sim.state'
$r['Operator']         = Prop 'gsm.operator.alpha'
$r['Network type']     = Prop 'gsm.network.type'
$r['Baseband']         = Prop 'gsm.version.baseband'
$r['Voice reg state']  = (([regex]::Match($tel, 'mVoiceRegState=(\d+)\((\w+)\)')).Groups[2].Value)
$r['Data reg state']   = (([regex]::Match($tel, 'mDataRegState=(\d+)\((\w+)\)')).Groups[2].Value)
$ims = Dump 'ims' 'dumpsys telephony_ims'
$r['IMS registered']   = [bool]($ims -match 'REGISTERED|isRegistered=true')

# Audio
$audio = Dump 'audio' 'dumpsys media.audio_flinger'
$r['Audio output threads'] = ([regex]::Matches($audio, 'Output thread')).Count
$r['Audio HAL loaded'] = [bool]($audio -match 'Hw modules|HwModule|primary')

# Camera
$cam = Dump 'camera' 'dumpsys media.camera'
$r['Cameras found'] = (([regex]::Match($cam, 'Number of camera devices: (\d+)')).Groups[1].Value)

# Location / GNSS
$loc = Dump 'location' 'dumpsys location'
$r['GNSS HAL present'] = [bool]($loc -match 'gps provider|GnssLocationProvider|gnss')
$r['Location enabled'] = [bool]($loc -match 'location \[u0\]: true|Location Setting: true|enabled=true')

# Fingerprint
$fp = Dump 'fingerprint' 'dumpsys fingerprint'
$r['Fingerprint sensor'] = [bool]($fp -match 'sensorId|"id"|prints|Sensor')

# Sensors
$sens = Dump 'sensors' 'dumpsys sensorservice'
$r['Sensors listed'] = ([regex]::Matches($sens, '\| 0x[0-9a-f]+\)?')).Count
foreach ($s in 'accelerometer','proximity','light','magnetic','gyroscope') { $r["Sensor: $s"] = [bool]($sens -imatch $s) }

# Battery / charging
$bat = Dump 'battery' 'dumpsys battery'
$r['Battery level %'] = (([regex]::Match($bat, 'level: (\d+)')).Groups[1].Value)
$r['USB charging']    = [bool]($bat -match 'USB powered: true')
$r['Battery health']  = (([regex]::Match($bat, 'health: (\d+)')).Groups[1].Value) + ' (2 = good)'

# Display / vibration / storage
$disp = Dump 'display' 'dumpsys display'
$r['Display'] = (([regex]::Match($disp, '(\d+) x (\d+), \d+(\.\d+)? fps')).Value)
$r['Brightness control'] = [bool]($disp -match 'mScreenBrightness|brightness')
$vib = Dump 'vibrator' 'dumpsys vibrator_manager'
$r['Vibrator present'] = [bool]($vib -match 'vibratorIds|Vibrator')
$r['Storage encrypted'] = Prop 'ro.crypto.state'
$r['SELinux'] = (AdbSh 'getenforce').Trim()

# Build
$r['ROM'] = Prop 'ro.lineage.version'
$r['Android'] = Prop 'ro.build.version.release'

$r.GetEnumerator() | ForEach-Object { '{0,-28} {1}' -f $_.Key, $_.Value } | Tee-Object -FilePath (Join-Path $dir 'SUMMARY.txt')
Write-Host "Raw dumps: $dir"
