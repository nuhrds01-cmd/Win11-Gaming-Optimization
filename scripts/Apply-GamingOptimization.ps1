<#
.SYNOPSIS
    Applies Windows 11 gaming, USB, Wi-Fi, GPU, and default border settings
    for Acer Predator PHN16S-71 (Core Ultra 9 275HX / RTX 5070 Ti Laptop GPU).
.NOTES
    Run from an elevated (Administrator) PowerShell session.
#>
[CmdletBinding()]
param(
    [switch]$SkipWifi,
    [switch]$SkipAppearance
)

$ErrorActionPreference = 'Stop'

$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal($identity)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Run Apply-GamingOptimization.ps1 from an elevated Administrator PowerShell prompt.'
}

Write-Host '1. Configuring Game Mode & Optimizations for Windowed Games...'
$gbPath = 'HKCU:\Software\Microsoft\GameBar'
if (-not (Test-Path $gbPath)) { New-Item -Path $gbPath -Force | Out-Null }
Set-ItemProperty -Path $gbPath -Name 'AutoGameModeEnabled' -Value 1 -Type DWord

$dxPath = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
if (-not (Test-Path $dxPath)) { New-Item -Path $dxPath -Force | Out-Null }
$currDx = (Get-ItemProperty -Path $dxPath -Name 'DirectXUserGlobalSettings' -ErrorAction SilentlyContinue).DirectXUserGlobalSettings
if (-not $currDx) { $currDx = '' }
if ($currDx -notmatch 'SwapEffectUpgradeEnable=') {
    $newDx = ($currDx.TrimEnd(';') + ';SwapEffectUpgradeEnable=1;').TrimStart(';')
    Set-ItemProperty -Path $dxPath -Name 'DirectXUserGlobalSettings' -Value $newDx -Type String
}

Write-Host '2. Configuring AC Power Plan (USB Selective Suspend Off, PCIe ASPM Off)...'
& powercfg.exe /setacvalueindex SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0
& powercfg.exe /setacvalueindex SCHEME_CURRENT 501a4d13-42af-4429-9fd1-a8218c268e20 ee12f906-d277-404b-b6da-e5fa1a576df5 0
& powercfg.exe /setactive SCHEME_CURRENT

Write-Host '3. Disabling USB power-saving on USB controllers, hubs, GameSir, and SteelSeries devices...'
$usbTargets = @(Get-PnpDevice -Status OK -ErrorAction SilentlyContinue | Where-Object {
    $_.Class -eq 'USB' -or $_.InstanceId -match 'VID_3537|VID_1038'
})
$powerItems = @(Get-CimInstance -Namespace root\wmi -ClassName MSPower_DeviceEnable -ErrorAction SilentlyContinue)
foreach ($dev in $usbTargets) {
    foreach ($item in ($powerItems | Where-Object { $_.InstanceName -like "$($dev.InstanceId)*" })) {
        if ($item.Enable -eq $true) {
            Set-CimInstance -InputObject $item -Property @{ Enable = $false }
        }
    }
}

Write-Host '4. Enabling Hardware-Accelerated GPU Scheduling (HAGS)...'
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -Name 'HwSchMode' -Value 2 -Type DWord

if (-not $SkipWifi) {
    Write-Host '5. Applying low-latency Intel/Killer Wi-Fi 6E settings...'
    $wifi = Get-NetAdapter -Name 'Wi-Fi' -ErrorAction SilentlyContinue
    if ($wifi) {
        Set-NetAdapterAdvancedProperty -Name 'Wi-Fi' -DisplayName 'Packet Coalescing' -DisplayValue 'Disabled' -NoRestart -ErrorAction SilentlyContinue
        Set-NetAdapterAdvancedProperty -Name 'Wi-Fi' -DisplayName 'MIMO Power Save Mode' -DisplayValue 'No SMPS' -NoRestart -ErrorAction SilentlyContinue
        Set-NetAdapterAdvancedProperty -Name 'Wi-Fi' -DisplayName 'Preferred Band' -DisplayValue '5. Prefer 5GHz + 6GHz band' -NoRestart -ErrorAction SilentlyContinue
        Restart-NetAdapter -Name 'Wi-Fi'
    }
} else {
    Write-Host '5. Skipping Wi-Fi tuning (-SkipWifi).'
}

if (-not $SkipAppearance) {
    Write-Host '6. Restoring default Windows 11 window border behavior (keeping Dark Mode)...'
    Set-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\DWM' -Name 'ColorPrevalence' -Value 0 -Type DWord
    Set-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -Name 'ColorPrevalence' -Value 0 -Type DWord
} else {
    Write-Host '6. Skipping appearance changes (-SkipAppearance).'
}

Write-Host 'Done. Reboot when convenient to ensure HAGS is active at kernel startup.'
