# Запуск на підключеному телефоні або вже відкритому емуляторі.
# Застосунок має flavors, тож потрібно вказати конфігурацію: dev (за замовчуванням) або prod.
#   .\run_android.ps1
#   .\run_android.ps1 -Flavor prod
# Емулятор, якого ще не запущено, відкриває run_emulator.ps1.
param(
    [ValidateSet('dev', 'prod')]
    [string]$Flavor = 'dev'
)

& (Join-Path $PSScriptRoot 'run_emulator.ps1') -Flavor $Flavor
