# Security Policy

## Reporting a Vulnerability

Please report security issues **privately** via
[GitHub Security Advisories](https://github.com/vadyaravadim/remove-hidden-devices/security/advisories/new)
— not through a public issue.

Expect a first response within 7 days. If a fix is warranted, it ships as a new
tagged release and the advisory is published once the fix is available.

## Supported Versions

Only the latest release receives fixes. Older tags are left as-is — update to the
newest version before reporting.

## Scope

This script runs **with administrator rights** and removes the device entries you
pick, out of those Windows reports as not present, via `pnputil /remove-device`.
That is its intended purpose, not a vulnerability.

In scope:

- The self-elevation path (`irm | iex` saving to `%USERPROFILE%` and re-running
  from there) — e.g. a way to make it execute attacker-controlled content
- The saved-copy / `.bak` handling — e.g. a path that overwrites an unrelated file
- The device selection — e.g. a way to make it remove a device that is present
  and working, or one it did not list before the confirmation
- The release pipeline — checksums, provenance, or the PowerShell Gallery package
  not matching the tagged source

Out of scope:

- Requiring admin rights, or the UAC prompt
- Removal being permanent with no undo file — documented in the
  [Disclaimer](README.md#disclaimer); reconnecting the hardware makes Windows
  reinstall it, per the
  [FAQ](README.md#what-happens-if-i-remove-a-device-i-still-use-sometimes)
- Needing a restart for the removal to fully apply — documented in the
  [FAQ](README.md#do-i-need-to-restart)
- Driver packages left in the DriverStore — documented in
  [Full Cleanup](README.md#full-cleanup-leftover-drivers)

## Verifying a Release

Each release publishes `SHA256SUMS.txt` and Sigstore build provenance. Verify a
download before running it. The `gh` checks below need the
[GitHub CLI](https://cli.github.com/), signed in to a GitHub account (`gh auth login`).

Releases from v1.1.2 on are immutable: when one is published, GitHub itself attests
its tag, its commit and every file attached to it. This check works for every one of
them, whichever workflow built the file. Without a tag it checks against the latest
release; to check an older one, put its tag (`vX.Y.Z`) before the file name:

```powershell
gh release verify-asset .\remove-hidden-devices.ps1 -R vadyaravadim/remove-hidden-devices
```

Without the GitHub CLI or a GitHub account, compare the file's hash against the one in
the corresponding [release](https://github.com/vadyaravadim/remove-hidden-devices/releases):

```powershell
Get-FileHash .\remove-hidden-devices.ps1 -Algorithm SHA256
```

The hash only proves the file matches the release page. The provenance proves the
file was built from the tagged commit of this repository. Releases after v1.2.0 are
built by the release workflow shared by the six RigPolice Latency Toolbox scripts,
[`vadyaravadim/latency-toolbox-ci`](https://github.com/vadyaravadim/latency-toolbox-ci) - check it
with the [GitHub CLI](https://cli.github.com/):

```powershell
gh attestation verify .\remove-hidden-devices.ps1 -R vadyaravadim/remove-hidden-devices --signer-workflow vadyaravadim/latency-toolbox-ci/.github/workflows/pipeline.yml
```

Without `--signer-workflow` the command rejects these releases: by default it only
accepts a signature from this repository's own workflows.

Releases v1.0.1 and v1.1.1 to v1.2.0 were built by this repository's own `release.yml`
(v1.1.0 carries no provenance). Verify those with:

```powershell
gh attestation verify .\remove-hidden-devices.ps1 -R vadyaravadim/remove-hidden-devices
```
