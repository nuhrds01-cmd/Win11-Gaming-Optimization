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

function Set-DxUserGlobalFlags {
    param(
        [AllowNull()][string]$Current,
        [System.Collections.Specialized.OrderedDictionary]$Flags
    )
    $map = [ordered]@{}
    if ($Current) {
        foreach ($part in ($Current -split ';' | Where-Object { $_ -match '=' })) {
            $key, $value = $part.Split('=', 2)
            if ($key) { $map[$key] = $value }
        }
    }
    foreach ($key in $Flags.Keys) { $map[$key] = [string]$Flags[$key] }
    if ($map.Count -eq 0) { return '' }
    return (($map.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ';') + ';'
}

$snapshotDir = Join-Path $env:LOCALAPPDATA 'Win11-Gaming-Optimization'
$snapshotPath = Join-Path $snapshotDir 'last-apply.json'
$baseline = $null
if (Test-Path $snapshotPath) {
    try { $baseline = Get-Content -Path $snapshotPath -Raw | ConvertFrom-Json } catch { $baseline = $null }
}
if (-not $baseline) { $baseline = [pscustomobject]@{} }

function Keep-Baseline($name, $value) {
    if ($baseline.PSObject.Properties.Name -contains $name -and $null -ne $baseline.$name) {
        return $baseline.$name
    }
    return $value
}

$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal($identity)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Run Apply-GamingOptimization.ps1 from an elevated Administrator PowerShell prompt.'
}

Write-Host '1. Configuring Game Mode & Optimizations for Windowed Games...'
$gbPath = 'HKCU:\Software\Microsoft\GameBar'
$gameModeExisted = $false
$gameModeValue = $null
if (Test-Path $gbPath) {
    $gameModeProp = Get-ItemProperty -Path $gbPath -Name 'AutoGameModeEnabled' -ErrorAction SilentlyContinue
    if ($gameModeProp -and ($gameModeProp.PSObject.Properties.Name -contains 'AutoGameModeEnabled')) {
        $gameModeExisted = $true
        $gameModeValue = [int]$gameModeProp.AutoGameModeEnabled
    }
}
$gameModeBaseline = Keep-Baseline 'gameMode' ([pscustomobject]@{
    existed = $gameModeExisted
    value   = $gameModeValue
})
if (-not (Test-Path $gbPath)) { New-Item -Path $gbPath -Force | Out-Null }
Set-ItemProperty -Path $gbPath -Name 'AutoGameModeEnabled' -Value 1 -Type DWord

$dxPath = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
$dxExisted = $false
$dxValue = $null
if (Test-Path $dxPath) {
    $dxProp = Get-ItemProperty -Path $dxPath -Name 'DirectXUserGlobalSettings' -ErrorAction SilentlyContinue
    if ($dxProp -and ($dxProp.PSObject.Properties.Name -contains 'DirectXUserGlobalSettings')) {
        $dxExisted = $true
        $dxValue = [string]$dxProp.DirectXUserGlobalSettings
    }
}
$directXBaseline = Keep-Baseline 'directX' ([pscustomobject]@{
    existed = $dxExisted
    value   = $dxValue
})
if (-not (Test-Path $dxPath)) { New-Item -Path $dxPath -Force | Out-Null }
$newDx = Set-DxUserGlobalFlags -Current $dxValue -Flags ([ordered]@{
    AutoHDREnable           = '1'
    SwapEffectUpgradeEnable = '1'
})
Set-ItemProperty -Path $dxPath -Name 'DirectXUserGlobalSettings' -Value $newDx -Type String

Write-Host '2. Configuring AC Power Plan (USB Selective Suspend Off, PCIe ASPM Off)...'
& powercfg.exe /setacvalueindex SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0
& powercfg.exe /setacvalueindex SCHEME_CURRENT 501a4d13-42af-4429-9fd1-a8218c268e20 ee12f906-d277-404b-b6da-e5fa1a576df5 0
& powercfg.exe /setactive SCHEME_CURRENT

Write-Host '3. Disabling USB power-saving on USB controllers, hubs, GameSir, and SteelSeries devices...'
$usbTargets = @(Get-PnpDevice -Status OK -ErrorAction SilentlyContinue | Where-Object {
    $_.Class -eq 'USB' -or $_.InstanceId -match 'VID_3537|VID_1038'
})
$powerItems = @(Get-CimInstance -Namespace root\wmi -ClassName MSPower_DeviceEnable -ErrorAction SilentlyContinue)
$usbDisabled = New-Object System.Collections.Generic.List[string]
if ($baseline.PSObject.Properties.Name -contains 'usbDisabled' -and $baseline.usbDisabled) {
    foreach ($name in @($baseline.usbDisabled)) { [void]$usbDisabled.Add([string]$name) }
}
foreach ($dev in $usbTargets) {
    foreach ($item in ($powerItems | Where-Object { $_.InstanceName -like "$($dev.InstanceId)*" })) {
        if ($item.Enable -eq $true) {
            if (-not $usbDisabled.Contains([string]$item.InstanceName)) {
                [void]$usbDisabled.Add([string]$item.InstanceName)
            }
            Set-CimInstance -InputObject $item -Property @{ Enable = $false }
        }
    }
}

Write-Host '4. Enabling Hardware-Accelerated GPU Scheduling (HAGS)...'
$gpuPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers'
$hwSchExisted = $false
$hwSchValue = $null
if (Test-Path $gpuPath) {
    $hwSchProp = Get-ItemProperty -Path $gpuPath -Name 'HwSchMode' -ErrorAction SilentlyContinue
    if ($hwSchProp -and ($hwSchProp.PSObject.Properties.Name -contains 'HwSchMode')) {
        $hwSchExisted = $true
        $hwSchValue = [int]$hwSchProp.HwSchMode
    }
}
$hwSchBaseline = Keep-Baseline 'hwSchMode' ([pscustomobject]@{
    existed = $hwSchExisted
    value   = $hwSchValue
})
Set-ItemProperty -Path $gpuPath -Name 'HwSchMode' -Value 2 -Type DWord

$wifiBaseline = $null
if ($baseline.PSObject.Properties.Name -contains 'wifi') { $wifiBaseline = $baseline.wifi }
if (-not $SkipWifi) {
    Write-Host '5. Applying low-latency Intel/Killer Wi-Fi 6E settings...'
    $wifi = Get-NetAdapter -Name 'Wi-Fi' -ErrorAction SilentlyContinue
    if ($wifi) {
        if (-not $wifiBaseline) {
            $wifiProps = @(Get-NetAdapterAdvancedProperty -Name 'Wi-Fi' -ErrorAction SilentlyContinue)
            function Read-WifiValue($displayName) {
                $match = $wifiProps | Where-Object { $_.DisplayName -eq $displayName } | Select-Object -First 1
                if ($match) { return [string]$match.DisplayValue }
                return $null
            }
            $wifiBaseline = [pscustomobject]@{
                changed          = $true
                packetCoalescing = Read-WifiValue 'Packet Coalescing'
                mimoPowerSave    = Read-WifiValue 'MIMO Power Save Mode'
                preferredBand    = Read-WifiValue 'Preferred Band'
            }
        }
        Set-NetAdapterAdvancedProperty -Name 'Wi-Fi' -DisplayName 'Packet Coalescing' -DisplayValue 'Disabled' -NoRestart -ErrorAction SilentlyContinue
        Set-NetAdapterAdvancedProperty -Name 'Wi-Fi' -DisplayName 'MIMO Power Save Mode' -DisplayValue 'No SMPS' -NoRestart -ErrorAction SilentlyContinue
        Set-NetAdapterAdvancedProperty -Name 'Wi-Fi' -DisplayName 'Preferred Band' -DisplayValue '5. Prefer 5GHz + 6GHz band' -NoRestart -ErrorAction SilentlyContinue
        Restart-NetAdapter -Name 'Wi-Fi'
    }
} else {
    Write-Host '5. Skipping Wi-Fi tuning (-SkipWifi).'
}

$appearanceBaseline = $null
if ($baseline.PSObject.Properties.Name -contains 'appearance') { $appearanceBaseline = $baseline.appearance }
if (-not $SkipAppearance) {
    Write-Host '6. Restoring default Windows 11 window border behavior (keeping Dark Mode)...'
    $dwmPath = 'HKCU:\Software\Microsoft\Windows\DWM'
    $personalizePath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
    if (-not $appearanceBaseline) {
        function Read-Dword($path, $name) {
            if (-not (Test-Path $path)) { return [pscustomobject]@{ existed = $false; value = $null } }
            $prop = Get-ItemProperty -Path $path -Name $name -ErrorAction SilentlyContinue
            if ($prop -and ($prop.PSObject.Properties.Name -contains $name)) {
                return [pscustomobject]@{ existed = $true; value = [int]$prop.$name }
            }
            return [pscustomobject]@{ existed = $false; value = $null }
        }
        $appearanceBaseline = [pscustomobject]@{
            changed     = $true
            dwm         = Read-Dword $dwmPath 'ColorPrevalence'
            personalize = Read-Dword $personalizePath 'ColorPrevalence'
        }
    }
    if (-not (Test-Path $dwmPath)) { New-Item -Path $dwmPath -Force | Out-Null }
    if (-not (Test-Path $personalizePath)) { New-Item -Path $personalizePath -Force | Out-Null }
    Set-ItemProperty -Path $dwmPath -Name 'ColorPrevalence' -Value 0 -Type DWord
    Set-ItemProperty -Path $personalizePath -Name 'ColorPrevalence' -Value 0 -Type DWord
} else {
    Write-Host '6. Skipping appearance changes (-SkipAppearance).'
}

if (-not (Test-Path $snapshotDir)) { New-Item -ItemType Directory -Path $snapshotDir -Force | Out-Null }
$snapshot = [ordered]@{
    capturedAt  = (Get-Date).ToString('o')
    gameMode    = $gameModeBaseline
    directX     = $directXBaseline
    hwSchMode   = $hwSchBaseline
    usbDisabled = @($usbDisabled)
    wifi        = $wifiBaseline
    appearance  = $appearanceBaseline
}
$snapshot | ConvertTo-Json -Depth 6 | Set-Content -Path $snapshotPath -Encoding utf8
Write-Host "Saved previous values to $snapshotPath"

Write-Host 'Done. Reboot when convenient to ensure HAGS is active at kernel startup.'
