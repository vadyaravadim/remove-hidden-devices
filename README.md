<div align="center">

# Remove Hidden Devices

**Remove ghost devices from Windows Device Manager. You pick which ones go.**

An open-source PowerShell script for the grayed-out entries that unplugged USB sticks, headsets and dongles leave in Device Manager. Windows calls them hidden devices.
Nothing to install. You see the full list first. Run it with `-Status` to list them and remove nothing. Removal works on Windows 11 and Windows 10 version 2004 or later.

[![ci](https://img.shields.io/github/actions/workflow/status/vadyaravadim/remove-hidden-devices/ci.yml?label=ci&logo=powershell)](https://github.com/vadyaravadim/remove-hidden-devices/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Windows 10/11](https://img.shields.io/badge/Windows-10%20%7C%2011-0078D4?logo=windows)](https://www.microsoft.com/windows)
[![PowerShell](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE?logo=powershell&logoColor=white)](https://docs.microsoft.com/en-us/powershell/)
[![Latest release](https://img.shields.io/github/v/release/vadyaravadim/remove-hidden-devices)](https://github.com/vadyaravadim/remove-hidden-devices/releases)
[![PowerShell Gallery](https://img.shields.io/powershellgallery/v/remove-hidden-devices?logo=powershell&label=PS%20Gallery)](https://www.powershellgallery.com/packages/remove-hidden-devices)
[![GitHub Stars](https://img.shields.io/github/stars/vadyaravadim/remove-hidden-devices?style=social)](https://github.com/vadyaravadim/remove-hidden-devices/stargazers)

**Part of the [RigPolice Latency Toolbox](https://rigpolice.com/system/latency-toolbox/?utm_source=github&utm_medium=readme&utm_campaign=remove-hidden-devices) — check every button and the scroll wheel with the free [Mouse Test](https://rigpolice.com/mouse/tests/mouse-test/?utm_source=github&utm_medium=readme&utm_campaign=remove-hidden-devices)**

If it works for you, a ⭐ helps others find it.

</div>

---

## Quick Start

**Easiest — one line, in any PowerShell** (it self-elevates):

```powershell
irm https://github.com/vadyaravadim/remove-hidden-devices/releases/latest/download/remove-hidden-devices.ps1 | iex
```

The script saves itself to `%USERPROFILE%\remove-hidden-devices.ps1` and reruns from there; an existing copy at that path that differs is kept as `.bak`.

**From the PowerShell Gallery**, in PowerShell 7 (`pwsh`):

```powershell
Install-Script remove-hidden-devices
remove-hidden-devices                # then run it by name (open a NEW PowerShell window first, so the Scripts folder is on PATH)
```

The script self-elevates. Update later with `Update-Script remove-hidden-devices`. Not in the Windows PowerShell 5.1 that comes with Windows: there `Install-Script` wants an admin console and the default execution policy blocks the installed script — use the one-liner instead.

**Or clone:**

```powershell
git clone https://github.com/vadyaravadim/remove-hidden-devices.git
cd remove-hidden-devices
.\Run.bat
```

**Or download the ZIP** (no commands to type): click **Code ▸ Download ZIP** at the top of this page, unzip, then double-click **`Run.bat`**.

Whichever method you use: click **Yes** on the UAC prompt (the script requests admin rights on its own), then pick the devices to remove in the grid (`Ctrl+A` for all) and click **OK**.

### Running it again

To clean up again after more ghost devices pile up, run it the way you installed it:

| Installed via | Command |
|---------------|---------|
| PowerShell Gallery (PowerShell 7) | `remove-hidden-devices` |
| ZIP or clone | `.\Run.bat` from the script's folder |
| One-liner | `powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\remove-hidden-devices.ps1"` |

**Just looking?** Add `-Status` to any of these commands: it lists the hidden devices and removes nothing, so it needs no admin rights.

Calling `.\remove-hidden-devices.ps1` directly only works if your execution policy allows scripts — Windows blocks them by default, which is what `Run.bat` and `-ExecutionPolicy Bypass` get around.

**Check it before it runs:** download `remove-hidden-devices.ps1` from the [latest release](https://github.com/vadyaravadim/remove-hidden-devices/releases/latest), verify it as [SECURITY.md](SECURITY.md#verifying-a-release) shows, then run that file with `powershell -ExecutionPolicy Bypass -File .\remove-hidden-devices.ps1`.

## What It Does

1. **Scans** for all devices that are no longer present — the ghost devices Device Manager only shows under *View ▸ Show hidden devices*
2. **Shows the full list** with each device's class, then a grid to pick which ones to remove — `Ctrl+A` for all, **Cancel** touches nothing. On Windows Server Core it lists the ghost devices but does not remove them: the picker needs a desktop
3. **Removes** the devices you picked via the built-in `pnputil /remove-device` and reports how many were removed
4. **Asks for a restart only if Windows needs one** to finish — `pnputil` reports that per device

```
===================================
  REMOVE HIDDEN DEVICES vX.Y.Z
===================================

Scanning for hidden devices...

Found 3 hidden device(s):

   -> Generic USB Hub  [USB]
   -> HID-compliant mouse  [Mouse]
   -> USB Composite Device  [USB]

(grid: pick the devices to remove, then OK)
Removing 3 device(s)...
```

## The Problem: Ghost Devices

Unplug a USB stick, phone, headset or docking station, and its registry entry usually stays behind as a hidden "ghost" device. Virtual adapters from VM software can leave one too. Plug in enough hardware over the years and the list gets long.

**What it fixes:** a Device Manager full of grayed-out duplicates (`USB Composite Device`, `Unknown Device`, …). Nothing more. We have not measured any effect on speed or latency, so we claim none.

## Requirements

| | |
|---|---|
| **Windows** | 10 version 2004 (build 19041) or later, 11. Older builds and Windows Server Core list ghost devices but cannot remove them |
| **PowerShell** | Windows PowerShell 5.1+ (ships with Windows 10/11) |
| **Rights** | Administrator (the script self-elevates via UAC) |

## How It Works

The script uses two documented, built-in tools — no third-party binaries:

- [`Get-PnpDevice`](https://learn.microsoft.com/en-us/powershell/module/pnpdevice/get-pnpdevice) lists all Plug and Play devices; devices that are no longer present report `Present = False` — the same ghost entries Device Manager grays out under *Show hidden devices*
- [`pnputil /remove-device <InstanceId>`](https://learn.microsoft.com/en-us/windows-hardware/drivers/devtest/pnputil-command-syntax) removes each device node you picked

## Verify

Open **Device Manager** → **View ▸ Show hidden devices**: the entries you removed are gone. Or run the script with `-Status`: it lists what is left, or reports `No hidden devices found.`

## Full Cleanup: Leftover Drivers

Removing the devices does not remove their driver packages from the DriverStore. For a complete cleanup:

1. Run this script to remove the ghost devices
2. Use [**Driver Store Explorer**](https://github.com/lostindark/DriverStoreExplorer) to delete the orphaned driver packages they left behind

## FAQ

### What are hidden (ghost) devices?

Registry entries for devices that were on this PC at some point but are not present now. Device Manager hides them by default; *View ▸ Show hidden devices* reveals them as grayed-out entries. An entry can still hold that device's settings, so remove it only if you are done with that device.

### Is it safe to remove them?

Yes, for hardware you no longer use. The script only targets devices Windows reports as not present. Hardware that is connected and working is not in the list, and a device that is connected again while the list is open is skipped. Still, **pick only what you want gone**: removal is permanent, there is no undo file. A monitor you plug into another port, or switch off, shows up as a ghost too, and its entry holds per-monitor settings such as an EDID override or a color profile.

Leave software devices alone unless you know what they are. Windows might not reinstall them automatically. Versions after 1.3.0 mark them in the list and in the grid's `Note` column. In 1.2.0 and 1.3.0, look for an `InstanceId` that starts with `HTREE\ROOT\`, `ROOT\`, `SWD\` or `SW\`.

### What happens if I remove a device I still use sometimes?

Windows detects it as new hardware and sets it up again the next time you plug it in. You may need to redo per-device settings (e.g. a manually assigned COM port number). Software devices are the exception: they might not come back on their own.

### Do I need to restart?

Only if the script tells you to. If Windows needs a restart to finish removing a device, `pnputil` reports it and the script tells you to restart. It never restarts the computer on its own.

### How is this different from clicking through Device Manager manually?

Device Manager makes you right-click ▸ Uninstall each ghost entry one by one. This script removes the ones you pick in one pass.

### How is this different from Device Cleanup Tool?

[Device Cleanup Tool](https://www.uwe-sieber.de/misc_tools_e.html) by Uwe Sieber is a freeware program that does the same job with more options. Choose it if you want software devices left out by default. Its command-line version can also remove only devices unused for, say, a year, and it creates a restore point unless you turn that off. Choose this script if you want a short script you can read before you run it, with removal done by Windows' own `pnputil`.

### Can it remove old COM ports?

Yes. In the grid, pick the entries with class `Ports`. Windows 10 version 1903 and later also frees the COM number when a port is uninstalled, [according to Uwe Sieber](https://www.uwe-sieber.de/misc_tools_e.html). We have not tested that part with this script.

### How do I remove the script itself?

There are no undo files to keep. With the one-liner, delete `%USERPROFILE%\remove-hidden-devices.ps1` and a `remove-hidden-devices.ps1.bak` if there is one; with the ZIP or a clone, the folder; from the PowerShell Gallery, run `Uninstall-Script remove-hidden-devices`. The script installs nothing else.

## Related

- [CPU Parking Disabler](https://github.com/vadyaravadim/cpu-parking-disabler) — disable CPU core parking on Windows 10/11, with the parked-core count shown before and after
- [MSI Mode Utility](https://github.com/vadyaravadim/msi-mode-utility) — enable MSI mode (Message Signaled Interrupts) for GPU, USB, network & audio devices
- [Interrupt Affinity Utility](https://github.com/vadyaravadim/interrupt-affinity-utility) — pin GPU, network, USB & audio interrupts to specific CPU cores (P/E-core aware)
- [Timer Resolution Utility](https://github.com/vadyaravadim/timer-resolution-utility) — set 0.5 ms timer resolution, disable dynamic tick, un-force HPET — with a built-in Sleep(1) benchmark
- [GameDVR & FSO Disabler](https://github.com/vadyaravadim/gamedvr-fso-disabler) — disable Game DVR / Xbox Game Bar capture and Fullscreen Optimizations on Windows 10/11

Also from the author: [RigPolice Probe](https://github.com/vadyaravadim/rigpolice-probe) (beta) reads your BIOS settings and sensors from Windows and compares two snapshots. It is checked on one MSI board so far, so reports from other boards help.

Same idea across the series: one transparent PowerShell script, no binaries, you see exactly what changes.

## Disclaimer

Device removal is permanent — there is no undo file. Review the device list carefully before clicking OK. Reconnecting the hardware makes Windows set it up again, without the settings its old entry held. Software devices might not come back on their own. Use at your own risk.

## License

[MIT](LICENSE) — use at your own risk.

---

<div align="center">

If this helped, consider giving it a ⭐

[Report Issues](https://github.com/vadyaravadim/remove-hidden-devices/issues)

</div>
