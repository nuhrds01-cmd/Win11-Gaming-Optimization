<#
.SYNOPSIS
    Read-only verification of gaming, power, GPU, Wi-Fi, audio, and DWM settings.
#>
[CmdletBinding()]
param()

Write-Output '=== Active Power Scheme & AC Settings ==='
& powercfg.exe /getactivescheme
& powercfg.exe /q SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 |
    Select-String 'Current AC|Current DC|Power Setting'
& powercfg.exe /q SCHEME_CURRENT 501a4d13-42af-4429-9fd1-a8218c268e20 ee12f906-d277-404b-b6da-e5fa1a576df5 |
    Select-String 'Current AC|Current DC|Power Setting'

Write-Output "`n=== Graphics, Game Mode & DWM ==="
[pscustomobject]@{
    HwSchMode                 = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -ErrorAction SilentlyContinue).HwSchMode
    AutoGameModeEnabled       = (Get-ItemProperty 'HKCU:\Software\Microsoft\GameBar' -ErrorAction SilentlyContinue).AutoGameModeEnabled
    DirectXUserGlobalSettings = (Get-ItemProperty 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences' -ErrorAction SilentlyContinue).DirectXUserGlobalSettings
    DwmColorPrevalence        = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\DWM' -ErrorAction SilentlyContinue).ColorPrevalence
    ThemeColorPrevalence      = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -ErrorAction SilentlyContinue).ColorPrevalence
} | Format-List

Write-Output '=== Wi-Fi Status & Advanced Properties ==='
Get-NetAdapter -Name 'Wi-Fi' -ErrorAction SilentlyContinue | Select-Object Name, Status, LinkSpeed | Format-Table -AutoSize
Get-NetAdapterAdvancedProperty -Name 'Wi-Fi' -ErrorAction SilentlyContinue |
    Where-Object { $_.DisplayName -in @('Packet Coalescing', 'MIMO Power Save Mode', 'Preferred Band') } |
    Select-Object DisplayName, DisplayValue | Format-Table -AutoSize

Write-Output '=== Audio Services ==='
Get-Service Audiosrv, AudioEndpointBuilder, RtkAudioUniversalService, IntelAudioService -ErrorAction SilentlyContinue |
    Select-Object Name, Status, StartType | Format-Table -AutoSize
