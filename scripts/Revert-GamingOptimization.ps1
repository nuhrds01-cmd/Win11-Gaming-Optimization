<#
.SYNOPSIS
    Reverts the gaming, power, Wi-Fi, GPU, and DWM border settings applied by
    Apply-GamingOptimization.ps1 back to the values saved at apply time.
.NOTES
    Run from an elevated (Administrator) PowerShell session.
    Wi-Fi, USB device power, Game Mode, and accent color are restored only when
    apply recorded them. A revert with no snapshot still undoes the power plan,
    HAGS override, and DirectX AutoHDR / windowed-game flags.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

function Remove-DxUserGlobalFlags {
    param(
        [AllowNull()][string]$Current,
        [string[]]$Names
    )
    if (-not $Current) { return '' }
    $map = [ordered]@{}
    foreach ($part in ($Current -split ';' | Where-Object { $_ -match '=' })) {
        $key, $value = $part.Split('=', 2)
        if ($key -and ($Names -notcontains $key)) { $map[$key] = $value }
    }
    if ($map.Count -eq 0) { return '' }
    return (($map.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ';') + ';'
}

function Restore-DwordProperty {
    param(
        [string]$Path,
        [string]$Name,
        $Recorded
    )
    if (-not $Recorded) { return }
    if (-not $Recorded.existed) {
        if (Test-Path $Path) {
            Remove-ItemProperty -Path $Path -Name $Name -ErrorAction SilentlyContinue
        }
        return
    }
    if (-not (Test-Path $Path)) { New-Item -Path $Path -Force | Out-Null }
    Set-ItemProperty -Path $Path -Name $Name -Value ([int]$Recorded.value) -Type DWord
}

$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal($identity)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Run Revert-GamingOptimization.ps1 from an elevated Administrator PowerShell prompt.'
}

$snapshotPath = Join-Path $env:LOCALAPPDATA 'Win11-Gaming-Optimization\last-apply.json'
$snap = $null
if (Test-Path $snapshotPath) {
    try { $snap = Get-Content -Path $snapshotPath -Raw | ConvertFrom-Json } catch { $snap = $null }
}

Write-Host '1. Reverting AC USB Selective Suspend and PCIe ASPM to prior Acer defaults...'
& powercfg.exe /setacvalueindex SCHEME_CURRENT 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 1
& powercfg.exe /setacvalueindex SCHEME_CURRENT 501a4d13-42af-4429-9fd1-a8218c268e20 ee12f906-d277-404b-b6da-e5fa1a576df5 2
& powercfg.exe /setactive SCHEME_CURRENT

Write-Host '2. Restoring USB device power-off settings that apply changed...'
if ($snap -and $snap.usbDisabled) {
    $targets = @($snap.usbDisabled)
    $powerItems = @(Get-CimInstance -Namespace root\wmi -ClassName MSPower_DeviceEnable -ErrorAction SilentlyContinue)
    foreach ($item in $powerItems) {
        if ($targets -contains [string]$item.InstanceName) {
            Set-CimInstance -InputObject $item -Property @{ Enable = $true }
        }
    }
} else {
    Write-Host '   No USB snapshot. Leaving device power-off settings unchanged so unrelated devices stay as they are.'
}

Write-Host '3. Restoring HAGS, Game Mode, and DirectX user settings...'
if ($snap -and $snap.hwSchMode) {
    Restore-DwordProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -Name 'HwSchMode' -Recorded $snap.hwSchMode
} else {
    Remove-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -Name 'HwSchMode' -ErrorAction SilentlyContinue
}

if ($snap -and $snap.gameMode) {
    Restore-DwordProperty -Path 'HKCU:\Software\Microsoft\GameBar' -Name 'AutoGameModeEnabled' -Recorded $snap.gameMode
} else {
    Write-Host '   No Game Mode snapshot. Leaving AutoGameModeEnabled unchanged.'
}

$dxPath = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
if ($snap -and $snap.directX) {
    if (-not $snap.directX.existed) {
        if (Test-Path $dxPath) {
            Remove-ItemProperty -Path $dxPath -Name 'DirectXUserGlobalSettings' -ErrorAction SilentlyContinue
        }
    } else {
        if (-not (Test-Path $dxPath)) { New-Item -Path $dxPath -Force | Out-Null }
        $restored = $snap.directX.value
        if ($null -eq $restored) { $restored = '' }
        Set-ItemProperty -Path $dxPath -Name 'DirectXUserGlobalSettings' -Value ([string]$restored) -Type String
    }
} elseif (Test-Path $dxPath) {
    $currDx = (Get-ItemProperty -Path $dxPath -Name 'DirectXUserGlobalSettings' -ErrorAction SilentlyContinue).DirectXUserGlobalSettings
    if ($currDx) {
        $revertedDx = Remove-DxUserGlobalFlags -Current $currDx -Names @('AutoHDREnable', 'SwapEffectUpgradeEnable')
        Set-ItemProperty -Path $dxPath -Name 'DirectXUserGlobalSettings' -Value $revertedDx -Type String
    }
}

Write-Host '4. Restoring Killer Wi-Fi 6E advanced properties...'
if ($snap -and $snap.wifi -and $snap.wifi.changed) {
    $wifi = Get-NetAdapter -Name 'Wi-Fi' -ErrorAction SilentlyContinue
    if ($wifi) {
        function Restore-Wifi([string]$displayName, $value) {
            if ($null -eq $value -or $value -eq '') { return }
            Set-NetAdapterAdvancedProperty -Name 'Wi-Fi' -DisplayName $displayName -DisplayValue ([string]$value) -NoRestart -ErrorAction SilentlyContinue
        }
        Restore-Wifi 'Packet Coalescing' $snap.wifi.packetCoalescing
        Restore-Wifi 'MIMO Power Save Mode' $snap.wifi.mimoPowerSave
        Restore-Wifi 'Preferred Band' $snap.wifi.preferredBand
        Restart-NetAdapter -Name 'Wi-Fi'
    }
} else {
    Write-Host '   No Wi-Fi snapshot (apply used -SkipWifi, or none was saved). Leaving adapter settings unchanged.'
}

Write-Host '5. Restoring window border and accent color...'
if ($snap -and $snap.appearance -and $snap.appearance.changed) {
    Restore-DwordProperty -Path 'HKCU:\Software\Microsoft\Windows\DWM' -Name 'ColorPrevalence' -Recorded $snap.appearance.dwm
    Restore-DwordProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -Name 'ColorPrevalence' -Recorded $snap.appearance.personalize
} else {
    Write-Host '   No appearance snapshot (apply used -SkipAppearance, or none was saved). Leaving accent color unchanged.'
}

if (Test-Path $snapshotPath) { Remove-Item -Path $snapshotPath -Force }
Write-Host 'Revert complete.'
