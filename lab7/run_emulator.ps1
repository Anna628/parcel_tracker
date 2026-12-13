# Запуск ParcelTrack (лабораторна №7) на Android-емуляторі.
#
#   .\run_emulator.ps1               # dev-конфігурація (за замовчуванням)
#   .\run_emulator.ps1 -Flavor prod  # prod-конфігурація
#   .\run_emulator.ps1 -Avd Pixel_7_API33
#
# Якщо жоден пристрій не підключено, скрипт сам запускає емулятор і чекає,
# поки Android повністю завантажиться, а потім виконує flutter run.
param(
    [ValidateSet('dev', 'prod')]
    [string]$Flavor = 'dev',
    [string]$Avd = 'Pixel_7',
    [switch]$Release
)

$ErrorActionPreference = 'Stop'

# Кеші та тимчасові файли збірки — на D:, бо Java не може створити службовий
# сокет у %TEMP% з кирилицею в шляху (C:\Users\<ім'я кирилицею>\...).
$env:TEMP = 'D:\flutter_build_cache\tmp'
$env:TMP = $env:TEMP
$env:JAVA_TOOL_OPTIONS = "-Djdk.net.unixdomain.tmpdir=$env:TEMP"
$env:GRADLE_USER_HOME = 'D:\flutter_build_cache\gradle'
$env:PUB_CACHE = 'D:\flutter_build_cache\pub'
New-Item -ItemType Directory -Force $env:TEMP, $env:GRADLE_USER_HOME, $env:PUB_CACHE | Out-Null

# Android SDK: з налаштувань Flutter, інакше стандартні змінні.
$sdk = $env:ANDROID_HOME
if (-not $sdk) { $sdk = $env:ANDROID_SDK_ROOT }
if (-not $sdk) {
    $line = (flutter config --list 2>$null | Select-String 'android-sdk:\s*(.+)$')
    if ($line) { $sdk = $line.Matches[0].Groups[1].Value.Trim() }
}
if (-not $sdk) { $sdk = 'D:\Android_2' }
$adb = Join-Path $sdk 'platform-tools\adb.exe'
if (-not (Test-Path $adb)) { $adb = 'adb' }
$emulator = Join-Path $sdk 'emulator\emulator.exe'

function Get-Devices {
    & $adb devices | Select-Object -Skip 1 | Where-Object { $_ -match '\tdevice$' } | ForEach-Object { ($_ -split "`t")[0] }
}

& $adb start-server | Out-Null
$devices = @(Get-Devices)
if ($devices.Count -eq 0) {
    if (-not (Test-Path $emulator)) { throw "Не знайдено емулятор: $emulator" }
    Write-Host "Запускаю емулятор $Avd..." -ForegroundColor Cyan
    Start-Process -FilePath $emulator -ArgumentList @('-avd', $Avd, '-netdelay', 'none', '-netspeed', 'full') | Out-Null
    & $adb wait-for-device
    Write-Host 'Чекаю, поки Android завантажиться...' -ForegroundColor Cyan
    $deadline = (Get-Date).AddMinutes(5)
    do {
        Start-Sleep -Seconds 3
        $booted = (& $adb shell getprop sys.boot_completed 2>$null) -join ''
    } until ($booted.Trim() -eq '1' -or (Get-Date) -gt $deadline)
    if ($booted.Trim() -ne '1') { throw 'Емулятор не завантажився за 5 хвилин.' }
    $devices = @(Get-Devices)
}
$device = $devices[0]
Write-Host "Пристрій: $device; конфігурація: $Flavor" -ForegroundColor Green

Set-Location $PSScriptRoot
flutter pub get
$mode = if ($Release) { '--release' } else { '--debug' }
flutter run -d $device --flavor $Flavor "--dart-define-from-file=env/$Flavor.json" $mode
