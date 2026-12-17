![Win11 Gaming Optimization Banner](assets/banner.jpg)

# Win11-Gaming-Optimization

Windows 11 gaming, peripheral, audio, and UI configuration repository tailored specifically for this **Acer Predator PHN16S-71** laptop (`Intel Core Ultra 9 275HX`, `NVIDIA GeForce RTX 5070 Ti Laptop GPU`, `32 GB DDR5-6400`, `2560×1600 @ 240 Hz`), tuned for **Xbox PC App** and **Steam** with a **GameSir G7 Pro 8K** controller and **SteelSeries Arctis Nova Pro Wireless** headset.

## Why Use This Optimization?

| ![Zero USB Throttling](assets/usb-throttling.jpg) | ![Smoother Frametimes](assets/smoother-frametimes.jpg) | ![Low-Jitter Wi-Fi 6E](assets/low-jitter-wifi.jpg) |
| :---: | :---: | :---: |
| **Zero USB Throttling**<br>Disables AC USB selective suspend & device power-off for steady 8K polling and wireless DAC audio. | **Smoother Frametimes**<br>Enables HAGS, AC PCIe ASPM Off, Game Mode, and Windowed Flip-Model optimizations. | **Low-Jitter Wi-Fi 6E**<br>Disables Packet Coalescing & SMPS power saving while prioritizing 5 GHz / 6 GHz bands. |

---

## System Specifications

| Component | Specification |
| :--- | :--- |
| **System Model** | Acer Predator PHN16S-71 |
| **Motherboard / BIOS** | `ARL FTYPE_ARX` (`V1.28`) / INSYDE Corp. `V1.28` (2026-07-19) |
| **Operating System** | Windows 11 Home (`26H2`, Build `26300.10253`) |
| **CPU** | Intel Core Ultra 9 275HX (24 Cores / 24 Threads, 2.70 GHz base) |
| **Discrete GPU** | NVIDIA GeForce RTX 5070 Ti Laptop GPU (`12,227 MiB` / 12 GB VRAM, Driver `621.47` / `32.0.16.2147`) |
| **Integrated GPU** | Intel(R) Graphics (Driver `32.0.101.6629`) |
| **Memory (RAM)** | 32 GB DDR5-6400 (`2 × 16 GB SK Hynix HMCG78AHBVA327N @ 6400 MT/s`) |
| **Storage (C: — Acer)** | NVMe `HFS001TEJ9X125N` (`953.9 GB`) |
| **Storage (D: — Games)** | NVMe `Fanxiang S690Q 1TB` (`931.5 GB`) |
| **Display** | Integrated Samsung Panel (`DISPLAY\SDC41AB`), `2560 × 1600 @ 240 Hz` |
| **Wi-Fi Adapter** | Killer(R) Wi-Fi 6E AX1675i 160MHz (`211NGW`) |
| **Ethernet Adapter** | Killer E3100G 2.5 Gigabit Ethernet Controller |
| **Headset / Audio** | SteelSeries Arctis Nova Pro Wireless (`USB\VID_1038&PID_12E0`, SteelSeries GG `125.0.0` / Sonar) |
| **Controller** | GameSir G7 Pro 8K (`USB\VID_3537&PID_0927`, GameSir Connect `1.17.7`) |
| **Primary Platforms** | Xbox PC App (`GamingServices`) & Steam (`2.10.91.91`) |

---

## Applied Configuration Summary

### 1. Power & USB Stability (AC Only — Battery Defaults Preserved)
- **Active Power Plan:** `Acer` (`a63bb93e-669d-4e04-b96c-059df9dd9ade`, managed with PredatorSense)
- **USB Selective Suspend (AC):** `Disabled` (`0x00000000`) *(DC remains Enabled `0x00000001`)*
- **PCI Express Link State Power Management / ASPM (AC):** `Off` (`0x00000000`) *(previously Maximum power savings; DC remains `0x00000002`)*
- **USB Device Power-Off (`MSPower_DeviceEnable = False`):** Disabled *"Allow the computer to turn off this device to save power"* on:
  - Intel USB 3.20 eXtensible Host Controllers (`PCI\VEN_8086&DEV_7F6E`, `PCI\VEN_8086&DEV_7EC0`)
  - USB Root Hubs (`USB 3.0`)
  - GameSir G7 Pro (`USB\VID_3537&PID_0927`)
  - SteelSeries Arctis Nova Pro Wireless (`USB\VID_1038&PID_12E0`)

### 2. Windows Graphics & Gaming Settings
- **Hardware-Accelerated GPU Scheduling (HAGS):** Enabled (`HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers\HwSchMode = 2`)
- **Game Mode:** Enabled (`HKCU:\Software\Microsoft\GameBar\AutoGameModeEnabled = 1`)
- **Optimizations for Windowed Games + AutoHDR:** Enabled (`HKCU:\Software\Microsoft\DirectX\UserGpuPreferences\DirectXUserGlobalSettings = "AutoHDREnable=1;SwapEffectUpgradeEnable=1;"`)

### 3. Low-Latency Wi-Fi (`Killer(R) Wi-Fi 6E AX1675i`)
- **Packet Coalescing:** `Disabled`
- **MIMO Power Save Mode:** `No SMPS`
- **Preferred Band:** `5. Prefer 5GHz + 6GHz band` (prevents fallback to 2.4 GHz `802.11n` after adapter resets; verified on `5 GHz 802.11ax` @ `649 Mbps`)

### 4. Windows Appearance (Default Window Borders)
- **Window Border / Title Bar Accent Color:** `HKCU:\Software\Microsoft\Windows\DWM\ColorPrevalence = 0` (removes custom purple outline around windows for standard Windows 11 borders)
- **Start & Taskbar Accent Color:** `HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize\ColorPrevalence = 0`
- **Dark Mode:** Preserved (`AppsUseLightTheme = 0`, `SystemUsesLightTheme = 0`)
- **Rara Audio Cleanup:** Removed Rara Audio, bundled VB-Audio virtual cable/Hi-Fi/VoiceMeeter drivers (`oem268.inf`, `oem283.inf`, `oem284.inf`), and EqualizerAPO leftovers; restored `Audiosrv` and `RtkAudioUniversalService` with SteelSeries Sonar defaults intact.

---

## Repository Contents

- [`Apply-Optimization.bat`](Apply-Optimization.bat) — 1-click launcher (auto-prompts for UAC Admin and runs `Apply-GamingOptimization.ps1`).
- [`Revert-Optimization.bat`](Revert-Optimization.bat) — 1-click launcher (auto-prompts for UAC Admin and runs `Revert-GamingOptimization.ps1`).
- [`Verify-Config.bat`](Verify-Config.bat) — 1-click read-only launcher to inspect your current settings without modifying anything.
- [`scripts/Apply-GamingOptimization.ps1`](scripts/Apply-GamingOptimization.ps1) — Core PowerShell script (supports optional `-SkipWifi` and `-SkipAppearance` flags).
- [`scripts/Revert-GamingOptimization.ps1`](scripts/Revert-GamingOptimization.ps1) — Reverts the changes back to prior defaults.
- [`scripts/Verify-SystemConfig.ps1`](scripts/Verify-SystemConfig.ps1) — Read-only verification script for power, GPU, Wi-Fi, audio, and DWM border settings.

## Patch notes

- Apply turns on AutoHDR and optimizations for windowed games, including when those flags were already present and set to off.
- Apply saves the previous Game Mode, DirectX, HAGS, USB, Wi-Fi, and accent-color values in `%LOCALAPPDATA%\Win11-Gaming-Optimization\last-apply.json`. Revert restores that snapshot. Wi-Fi or window borders you skipped stay skipped, and USB devices that were already set not to power off are not turned back on.
- If you applied an older copy of this script, run Apply once after updating so the next Revert has a snapshot of this PC.

## Quick Install (Recommended)

1. Download the latest `.zip` from **[Releases](../../releases)**.
2. Right-click the `.zip` → **Extract All...**
3. Double-click **`Apply-Optimization.bat`** and click **Yes** on the UAC prompt.
4. Reboot when convenient so **HAGS** is active at kernel startup.

## PowerShell CLI Usage

```powershell
# Inspect current configuration (no admin required)
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Verify-SystemConfig.ps1

# Re-apply optimizations (run from an elevated PowerShell prompt)
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Apply-GamingOptimization.ps1

# Optional flags: keep your current Wi-Fi or window border accent settings
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Apply-GamingOptimization.ps1 -SkipWifi -SkipAppearance

# Revert optimizations (run from an elevated PowerShell prompt).
# Apply records the previous Game Mode, DirectX, HAGS, USB, Wi-Fi, and accent
# values in %LOCALAPPDATA%\Win11-Gaming-Optimization\last-apply.json.
# Revert restores that snapshot, so -SkipWifi / -SkipAppearance stays skipped
# and USB devices that were already powered off are not turned back on.
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Revert-GamingOptimization.ps1
```
