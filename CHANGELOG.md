# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

Each released section below IS the GitHub Release body for that version: `release.yml` releases the newest
section, copies it verbatim into the release, and fails before anything is tagged or published if the
section is empty or its compare link at the bottom is missing.

Sections are in release order, newest first. Note that 1.0.1 was tagged *after* 1.1.0: the version number
went backwards once early on, so release order and version order disagree in this repository's history.

## [Unreleased]

### Added

- Software devices are now marked in the list and in the grid (`Software device: Windows might not bring it back`).
  Many have no plug to reconnect, so removing one by mistake could be hard to undo. You can still pick them.

### Fixed

- SECURITY.md said the script picks devices by their `Unknown` status. Since 1.2.0 it lists devices that Windows
  reports as not present, and you pick which to remove.

## [1.3.0] - 2026-11-12

### Added

- Each release also carries `remove-hidden-devices.ps1.sigstore.json`, the script's signed build provenance,
  as a file next to it.
- The README's Quick Start says how to check a downloaded script before running it, and SECURITY.md now starts
  with `gh release verify-asset`, which works for every immutable release whichever workflow built it.
- The README FAQ says how to remove the script and the files it leaves behind.
- `Get-Help .\remove-hidden-devices.ps1 -Examples` shows how to run the script and each of its switches.

### Changed

- Windows Server Core is no longer supported for removal. The one Y/N question the README promised there never
  appeared - the run stopped with a raw error. The script now says up front that removing needs a Windows
  edition with a desktop; `-Status` still lists the ghost devices.
- Releases are tagged only after every check has passed on the commit they are built from, and the
  PowerShell Gallery package always holds the same file as the GitHub release.
- Before a release is published, the script is now checked against the syntax and .NET types of Windows
  PowerShell 5.1, the version `Run.bat` and the elevated relaunch run it under.
- Checking that a downloaded script was built from this repository takes a new `gh attestation verify` command
  from this release on: releases are now built by the release workflow all six RigPolice scripts share.
  SECURITY.md has both commands.
- On the PowerShell Gallery the script page links this changelog as its release notes, shows the license's
  copyright line, and lists the script for both Windows PowerShell and PowerShell 7.

### Fixed

- On Windows 10 builds before 2004 (LTSC 2019, Server 2019) the script let you pick devices, then failed on
  every one because `pnputil /remove-device` does not exist there, and blamed pnputil. It now says before the
  grid that removing needs Windows 10 2004 (build 19041) or later; `-Status` still lists the ghosts.
- SECURITY.md linked a README section that no longer exists; it now links "Do I need to restart?".
- A device connected again while the list was open, such as a monitor switched back on or a USB device
  plugged back into the same port, was removed anyway, along with its settings (an EDID override, a color
  profile, a COM port number), and stopped working until you replugged it. The script now checks each picked
  device right before removing it and skips the ones that are connected.

## [1.2.0] - 2026-10-03

### Added

- The README says how to run the cleanup again after more ghost devices pile up, with the exact command
  for each install method (PowerShell Gallery, ZIP or clone, one-liner).
- `-Status` lists the hidden devices and removes nothing. It needs no admin rights, so checking how many
  ghosts piled up no longer costs a UAC prompt and a Y/N question you have to decline.
- The device list shows each device's class (`USB`, `Net`, `Monitor`, ...), so you can spot a network
  adapter or a monitor entry before you remove it. A device without a name shows its instance ID instead
  of an empty line.

### Changed

- You now pick which hidden devices to remove, in a grid (`Ctrl+A` for all), instead of answering one
  `Y/N` for the whole list. The list can include things worth keeping: a monitor you plug into another
  port shows up as a ghost too, and its entry holds settings such as an EDID override or a color profile,
  which removal deletes for good. Without a desktop (Server Core) there is no grid, and the single `Y/N`
  remains.
- A successful run now ends with one line linking to this repo and asking for a star, so people who got
  the one-liner from an article or a chatbot know where the tool lives. It is printed only after devices
  were removed.
- The run no longer offers to restart the computer. Answering `y` restarted it with
  `Restart-Computer -Force` after a 10-second countdown, which closes apps without saving your work. The
  script now asks for a restart only when `pnputil` reports that Windows needs one to finish.
- Hidden devices are picked by Windows' own "not present" flag instead of the `Unknown` status. On a normal
  system both select the same devices; the flag is the one that actually means "not connected".

### Fixed

- The README's first install method, the PowerShell Gallery, failed in the Windows PowerShell 5.1 that
  comes with Windows: `Install-Script` stopped with "Administrator rights are required", and the installed
  script was then blocked by the default execution policy. The one-liner, which works in any PowerShell,
  is now listed first, and the Gallery route is marked as PowerShell 7.
- After the `irm | iex` one-liner, the PowerShell window you ran it from was left treating every error as
  fatal, so a later command or another script in that window could stop on an error it would normally
  shrug off. The one-liner no longer changes that setting in your window.
- Run from a folder with `[` or `]` in its path, the script stopped at once with "A parameter cannot be
  found that matches parameter name 'Raw'". It now runs from any folder.
- The run printed "REMOVE HIDDEN DEVICES COMPLETED" even when `pnputil` failed to remove devices. It now
  checks each result and ends with "Removed X of N device(s)".
- An error ended the run with exit code 0, and starting `Run.bat` from an administrator console asked you
  to press a key twice at the end.

## [1.1.2] - 2026-09-23

### Added

- The banner shows the script version (`REMOVE HIDDEN DEVICES v1.1.2`), so you can tell at a glance whether
  the copy you are running is the current release - and a bug report that includes the output says which
  version it is about. A copy cloned or zipped from `main` rather than taken from a release says
  `dev build`.

### Changed

- The `irm ... | iex` one-liner, and the copy it saves into your user profile, now download the latest
  tagged release instead of whatever sits on `main`. Until now the one-liner ran - as Administrator - a
  file that had not been through the release checks and had no checksum or provenance behind it. It is
  now byte-for-byte the release asset, so `SHA256SUMS.txt` and `gh attestation verify` cover it too. The
  old command keeps working; swap the URL for the one in the README when convenient.
- A release is no longer published unless `lint` and `ascii-check` pass on the tagged commit.
- An argument passed to the script or to `Run.bat` (`Run.bat -Foo`) now fails with an error instead of
  being silently ignored - the script takes no switches. `Run.bat` used to drop anything typed after its
  name.

## [1.1.1] - 2026-07-20

### Fixed

- The copy a piped `irm ... | iex` run saves into your user profile was written with a UTF-8 BOM, which
  then broke running that saved copy through `irm | iex` again - the parser chokes on the leading byte
  order mark. It is now written without one.

## [1.0.1] - 2026-07-19

### Added

- The tool runs from a one-line `irm ... | iex` command: it saves itself into your user profile and reruns
  from there, which is what gives the run a real file to elevate. An existing copy that differs is kept as
  `.bak` rather than overwritten.
- Published to the PowerShell Gallery: `Install-Script remove-hidden-devices`.
- Every tagged release ships a `SHA256SUMS.txt` alongside the script plus a signed build-provenance
  attestation, so you can verify the file you downloaded is the one the workflow built from this source.

### Fixed

- The script carried a UTF-8 BOM and non-ASCII characters in its output. Both broke real launch paths: the
  BOM made `irm | iex` choke on the leading byte order mark, and the non-ASCII characters turned into
  mojibake when Windows PowerShell 5.1 ran the file with `-File`. The file is pure ASCII with no BOM
  now - reversing the BOM 1.1.0 had added to fix a different parse failure - and a CI check keeps it that
  way.
- A failed elevation now prints the actual reason and keeps the window open. Elevation can fail for reasons
  other than a refused UAC prompt - a disabled UAC service, for one - and the old message assumed a
  refusal.

## [1.1.0] - 2026-07-18

### Added

- First release. Enumerates the devices whose driver is still registered but that are not currently
  present - the ghost entries left behind by unplugged USB sticks, headsets, dongles and old GPUs - and
  removes them, so Device Manager shows only hardware that is actually connected.
- Self-elevates through UAC: start it from an ordinary session and confirm the prompt, so there is
  no need to open an admin console yourself first. Zero external dependencies.
- `Run.bat` makes it a double-click, the same launcher pattern the rest of the series uses.

### Changed

- The README was rewritten in the format the rest of the series uses: Quick Start, The Problem:
  Ghost Devices, How It Works, Verify, Full Cleanup (Driver Store Explorer), FAQ, and Related.

### Fixed

- The script failed to parse under Windows PowerShell 5.1, which is the version that ships with
  Windows, the one `Run.bat` and a plain `powershell.exe` both use, and therefore the one most
  people were running it with. The file was saved as UTF-8 with no BOM, so 5.1 read it as ANSI and
  the multi-byte check mark and arrow characters in its output broke string parsing - one of their
  bytes, `0x93`, was taken for a smart quote. The file is saved as UTF-8 with a BOM now.

[Unreleased]: https://github.com/vadyaravadim/remove-hidden-devices/compare/v1.3.0...HEAD
[1.3.0]: https://github.com/vadyaravadim/remove-hidden-devices/compare/v1.2.0...v1.3.0
[1.2.0]: https://github.com/vadyaravadim/remove-hidden-devices/compare/v1.1.2...v1.2.0
[1.1.2]: https://github.com/vadyaravadim/remove-hidden-devices/compare/v1.1.1...v1.1.2
[1.1.1]: https://github.com/vadyaravadim/remove-hidden-devices/compare/v1.0.1...v1.1.1
[1.0.1]: https://github.com/vadyaravadim/remove-hidden-devices/compare/v1.1.0...v1.0.1
[1.1.0]: https://github.com/vadyaravadim/remove-hidden-devices/releases/tag/v1.1.0
