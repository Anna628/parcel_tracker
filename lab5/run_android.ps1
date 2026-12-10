# Запуск застосунку на емуляторі / телефоні.
# Усі кеші та тимчасові файли збірки зберігаються на диску D:, щоб не займати C:.
# Окрім того, Java не може створити службовий сокет у %TEMP% з кирилицею
# в шляху (наприклад, C:\Users\<ім'я кирилицею>\...), тому TEMP теж переносимо на D:.
$env:TEMP = 'D:\flutter_build_cache\tmp'
$env:TMP = $env:TEMP
$env:JAVA_TOOL_OPTIONS = "-Djdk.net.unixdomain.tmpdir=$env:TEMP"
$env:GRADLE_USER_HOME = 'D:\flutter_build_cache\gradle'
$env:PUB_CACHE = 'D:\flutter_build_cache\pub'
New-Item -ItemType Directory -Force $env:TEMP, $env:GRADLE_USER_HOME, $env:PUB_CACHE | Out-Null

Set-Location $PSScriptRoot
flutter pub get
flutter run @args
