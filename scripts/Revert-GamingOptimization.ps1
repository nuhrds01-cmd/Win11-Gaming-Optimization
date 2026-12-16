<#
.SYNOPSIS
    Reverts the gaming, power, Wi-Fi, GPU, and DWM border settings applied by
    Apply-GamingOptimization.ps1 back to the prior system defaults.
.NOTES
    Run from an elevated (Administrator) PowerShell session.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal($identity)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Run Revert-GamingOptimization.ps1 from an elevated Administrator PowerShell prompt.'
}

Write-Host '1. Reverting AC USB Selective Suspend and PCIe ASPM to prior Acer defaults...'
& powercfg.exe /setacvalueindex SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 1
& powercfg.exe /setacvalueindex SCHEME_CURRENT 501a4d13-42af-4429-9fd1-a8218c268e20 ee12f906-d277-404b-b6da-e5fa1a576df5 2
& powercfg.exe /setactive SCHEME_CURRENT

Write-Host '2. Re-enabling USB power-saving on USB controllers/hubs...'
$usbTargets = @(Get-PnpDevice -Status OK -ErrorAction SilentlyContinue | Where-Object {
    $_.Class -eq 'USB' -or $_.InstanceId -match 'VID_3537|VID_1038'
})
$powerItems = @(Get-CimInstance -Namespace root\wmi -ClassName MSPower_DeviceEnable -ErrorAction SilentlyContinue)
foreach ($dev in $usbTargets) {
    foreach ($item in ($powerItems | Where-Object { $_.InstanceName -like "$($dev.InstanceId)*" })) {
        if ($item.Enable -eq $false) {
            Set-CimInstance -InputObject $item -Property @{ Enable = $true }
        }
    }
}

Write-Host '3. Removing explicit HwSchMode override and reverting DirectXUserGlobalSettings...'
Remove-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -Name 'HwSchMode' -ErrorAction SilentlyContinue
$dxPath = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
$currDx = (Get-ItemProperty -Path $dxPath -Name 'DirectXUserGlobalSettings' -ErrorAction SilentlyContinue).DirectXUserGlobalSettings
if ($currDx) {
    $revertedDx = ($currDx -replace 'SwapEffectUpgradeEnable=1;?', '')
    Set-ItemProperty -Path $dxPath -Name 'DirectXUserGlobalSettings' -Value $revertedDx -Type String
}

Write-Host '4. Reverting Killer Wi-Fi 6E advanced properties...'
$wifi = Get-NetAdapter -Name 'Wi-Fi' -ErrorAction SilentlyContinue
if ($wifi) {
    Set-NetAdapterAdvancedProperty -Name 'Wi-Fi' -DisplayName 'Packet Coalescing' -DisplayValue 'Enabled' -NoRestart -ErrorAction SilentlyContinue
    Set-NetAdapterAdvancedProperty -Name 'Wi-Fi' -DisplayName 'MIMO Power Save Mode' -DisplayValue 'Auto SMPS' -NoRestart -ErrorAction SilentlyContinue
    Set-NetAdapterAdvancedProperty -Name 'Wi-Fi' -DisplayName 'Preferred Band' -DisplayValue '1. No Preference' -NoRestart -ErrorAction SilentlyContinue
    Restart-NetAdapter -Name 'Wi-Fi'
}

Write-Host 'Revert complete.'
