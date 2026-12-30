# Remove Hidden Devices

Maintainer notes for coding agents and the maintainer. Contributors start with [CONTRIBUTING.md](https://github.com/vadyaravadim/.github/blob/main/CONTRIBUTING.md); `rigpolice`, named below, is the maintainer's private website repository.

A single self-contained PowerShell script (`remove-hidden-devices.ps1`) that enumerates non-present
devices - the ghost entries left behind by unplugged USB sticks, headsets, dongles and old GPUs - and
removes them from Device Manager. Part of a family of six single-script Windows tuning tools that share
this layout: one `.ps1`, `Run.bat`, `PSScriptAnalyzerSettings.psd1`, and two thin workflows, `ci.yml` and
`release.yml`, that call the family's shared pipeline in `vadyaravadim/latency-toolbox-ci`.

**This tool has no undo file, and that is not an oversight.** Removing a ghost device only drops a
registration for hardware that is not present; plugging the device back in makes Windows re-enumerate it.
Do not add a `.reg` snapshot mechanism here by analogy with the sibling tools - there is no prior state
worth restoring.

**Removal is picked in an `Out-GridView`, and Windows Server Core is not supported for removal (owner
decision, 2026-11-11).** A ghost entry can hold settings worth keeping (a monitor's EDID override or color
profile), so all-or-nothing was a trap. On Server Core the cmdlet resolves but cannot open its window
(`Microsoft.PowerShell.GraphicalHost`): the old `Get-Command` check passed there, the `Y/N` fallback for the
whole list never ran, and the run died in the `trap`. The script now stops before the grid when
`HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Server\ServerLevels` exists without `Server-Gui-Shell` = 1
(hyphenated, as Microsoft's "Determining Whether Server Core Is Running" spells it); `-Status` still lists the
ghosts there.

**Presence is re-checked per device right before `pnputil`, not only at the scan.** The grid can stay open for
minutes while a monitor comes back on or a USB device is replugged into the same port (same instance ID), and
`pnputil /remove-device` removes a present device too: it stops working and loses its settings. A device that
is present again is skipped and counted apart from failures.

**The script never restarts the computer.** It used to offer `Restart-Computer -Force`, which closes apps
without saving. `pnputil /remove-device` returns 3010 when Windows needs a restart to finish removing a
device; that is the only case in which the script asks for one. Exit codes 0 and 3010 both count as
removed. **`-Status` skips elevation on purpose** - it only lists, and a UAC prompt for a read-only check is
what makes people stop checking.

**Removal needs Windows 10 2004 (build 19041): `pnputil /remove-device` does not exist before it.** The
script reads the build from `Win32_OperatingSystem` - not `[Environment]::OSVersion`, so a test can fake an
old build - and stops before the grid when it is lower; `-Status` still lists the ghosts there.

**A piped run saves the script into the user profile with no BOM.** `[Text.UTF8Encoding]::new($false)` is
load-bearing: a BOM in the saved copy breaks running that copy through `irm | iex` later, because the
parser chokes on the leading U+FEFF. This shipped as a bug once already.

## Version numbers went backwards once

The tags read `v1.1.0` (2026-07-18) -> `v1.0.1` (2026-07-19) -> `v1.1.1` (2026-07-20): 1.0.1 is a DESCENDANT
of 1.1.0. Releases are therefore ordered by release date, not by version. Do not "fix" the
ordering into semver order - it would misstate what actually shipped when. A new version has to be higher than
every released one, not only than the newest tag; the release job stops on a lower one.

## The CI gates

The gates and the release job live in `.github/workflows/pipeline.yml` of `vadyaravadim/latency-toolbox-ci`,
not here: `ci.yml` runs it on every pull request and push to `main`, `release.yml` on a `v*` tag. Change a gate there.

**`main` moves only through a pull request, squashed or rebased, whose `ci` passed.** Its ruleset requires
`ci / psanalyzer`, `ci / ascii`, `ci / pester (5.1)` and `ci / pester (runner)` from GitHub Actions, the code
owner's approval, resolved conversations and a linear history. Any direct push is rejected, the maintainer's
included. The maintainer cannot approve their own pull request and bypasses the ruleset in it: push the branch,
open a pull request, wait for `ci`, then `gh pr merge --squash --admin`. That bypass skips red checks too, so look at
them first. The branch must be up to date with `main` (strict checks) and stays on GitHub after the merge. A commit
made on `main` locally goes to a branch first (`git push origin main:<branch>`), then through a pull request. A
pin bump that renames one of these checks needs the new name in the ruleset before the pull request merges. The
preview leg is not required: it only warns.

- **The ASCII gate - every tracked `.ps1` must be pure ASCII with no BOM.** Both halves are load-bearing: a
  BOM makes `irm | iex` choke on a leading U+FEFF, and non-ASCII in a BOM-less file turns into mojibake when
  Windows PowerShell 5.1 runs it with `-File`. Write `\uXXXX` regex escapes rather than literals; em-dashes
  and typographic quotes are the usual way this reds. Only `.ps1` files are checked - Markdown is free.
- **The lint gate - PSScriptAnalyzer over the whole repo, Error + Warning, any finding fails.** Suppressions
  live in `PSScriptAnalyzerSettings.psd1` with the reason written next to each rule; add a justified
  exclusion there instead of an inline suppression attribute. The file is the family's: lint fails unless it
  is byte-identical to the one in `vadyaravadim/latency-toolbox-ci` at the pinned commit, so change it there
  and copy it into all six repos. Lint also fails unless `ci.yml` and `release.yml` pin `latency-toolbox-ci`
  to the full SHA of the commit the run uses. It also checks syntax and .NET types against Windows
  PowerShell 5.1 (`PSUseCompatibleSyntax`/`PSUseCompatibleTypes`). The type check knows APIs only up to .NET
  Core 3.1, so a newer one such as `[Convert]::ToHexString` passes lint and only a test running under 5.1
  would catch it. `PSUseCompatibleCommands` stays off: it flagged every Pester 5 parameter against the
  Pester 3.4 built into 5.1.
- **The Pester gate runs every tracked `*.Tests.ps1` under Windows PowerShell 5.1 and the runner's `pwsh`,
  and both legs block the release.** `tests/remove-hidden-devices.Tests.ps1` runs the `irm | iex` rerun
  against a stub script, and its whole-script tests run a copy in `TestDrive` with every device and grid
  command mocked and `pnputil` stubbed on `PATH`, only when elevated, after proving the mocks reach a script
  started with `&`; keep new tests that way, contributors run them on their own PCs. Test code stays 5.1-safe:
  `Run.bat` and the elevated relaunch always run 5.1.
- **The `live` leg only warns, and `.github/live.ps1` is what it runs here.** On every pull request and push to `main` the
  pipeline runs that file on the real `windows-2022`, `windows-2025` and `windows-11-arm` images, under Windows PowerShell 5.1
  and the runner's `pwsh`, with the script run by the same PowerShell. It runs the script with `-Status` and compares the list
  with what `Get-PnpDevice` says on that machine: every non-present device has one `-> ` line with its name, its class and the
  software-device note where its instance ID calls for one, the `Found N hidden device(s)` count matches, the banner is printed
  once with the version of the `.VERSION` line, and the run exits 0 without an `ERROR:` line. It also checks that no device
  disappeared and that no file appeared in the script folder or in the folder the pipeline hands over. It never proves the grid,
  the presence re-check, a `pnputil /remove-device`, the Server Core and build stops or the `irm | iex` rerun, and it does not
  require a hidden device to be present. It is `continue-on-error`, in no ruleset and not in the release's `needs:`.

## Release - the tag is the version

Pushing a `vX.Y.Z` tag to a commit of `main` releases that version (`git tag vX.Y.Z <sha>`, then
`git push origin vX.Y.Z`): the pipeline gates that commit, stamps the version into `.VERSION`, hashes the script,
attests build provenance, publishes to the PowerShell Gallery and, last, creates the GitHub Release. The release
stops before anything is written when a gate fails, the commit is not on `main`, the tag is not `vX.Y.Z`, or the
version is lower than the highest `v*` tag. Nothing ships from a push to `main`.

- **Release notes are generated by GitHub from the merged pull requests; the release fails when the generated
  body holds no PR link.** Changes land through pull requests with user-facing English titles - the title
  becomes the release-notes line: what changed on the user's machine and why it matters. The pull request's label
  picks the category (`enhancement`, `bug`, `documentation`, `dependencies`; none means Other).
- **The `irm | iex` URL is `releases/latest/download/remove-hidden-devices.ps1` - in the README AND in the
  script's bootstrap download, never `raw.githubusercontent.com/.../main`.** That is what keeps the
  sentence above true for the one-liner, and makes the saved copy byte-identical to the attested asset.
- **`ci.yml` and `release.yml` pin `pipeline.yml` of `vadyaravadim/latency-toolbox-ci` to the same full
  commit SHA, with its version tag as a comment.** There the release job `needs:` the lint, ASCII and Pester
  jobs of the same run, on the same commit: the push-triggered `ci` runs on `main` do not block a release,
  and a PSGallery version cannot be re-published. A pipeline change reaches this repo only when the pin
  moves: Dependabot proposes the bump monthly, a hand bump changes both lines together (lint fails while
  they differ), and reverting the whole bump - including a `PSScriptAnalyzerSettings.psd1` copy it brought -
  undoes it.
- **The provenance is signed by `pipeline.yml` of `vadyaravadim/latency-toolbox-ci`, not by this repo.**
  `gh attestation verify` needs
  `--signer-workflow vadyaravadim/latency-toolbox-ci/.github/workflows/pipeline.yml` (SECURITY.md); 1.0.1 and
  1.1.1 to 1.2.0 were signed by this repo's own `release.yml`, 1.1.0 carries no provenance. Never rename or
  delete `latency-toolbox-ci`: GitHub does not redirect a renamed reusable workflow, so every caller breaks.
- **`NUGET_API_KEY` is a secret of the `release` environment, which only `v*` tags can use; the repository has no
  secret of that name.** `release.yml` passes it by name and the shared pipeline's release job runs in that
  environment, so no workflow on a branch can read the key. Rotate it with `gh secret set NUGET_API_KEY
  --env release`.
- **Only the maintainer can create a `v*` tag, nobody can move or delete one (tag rulesets), and releases are
  immutable (repo setting).** A broken release is fixed by releasing a new patch version, never by re-tagging.
- **Tag only a commit of `main` whose `ci` is green, and check the number twice.** A tag whose release fails on the
  code burns that version, and a tag with a too high number blocks every lower version after it.
- **Finish a failed release with "Re-run failed jobs" on that run, not a new run.** The re-run builds the
  same commit with the same pinned pipeline: the Gallery step (`.github/Publish-GalleryScript.ps1` of
  `vadyaravadim/latency-toolbox-ci`) skips a version already there with identical bytes and fails on
  different bytes. A run cancelled during the GitHub Release step can leave a draft - delete it before
  re-running. Release the next version instead only when that run is older than 30 days and can no longer
  be re-run. A failure inside the pipeline itself needs a fixed `latency-toolbox-ci` version, a bump here and
  the tag of the next version: the tagged commit keeps the old pin.

Do NOT bump `.VERSION` in the `.ps1` by hand - it is a placeholder the workflow overwrites, and a
hand-edited value that disagrees with the tag would only mislead whoever reads the committed file.
**The placeholder is `0.0.0` and must stay exactly that**: the banner reads its own `.VERSION` line and
prints `dev build` for `0.0.0`, the stamped tag otherwise. It used to be `1.0.0` - never a tag here, but a
plausible release number, so a clone of `main` could pass for a released build.

## README claims

**The README claims only what a published measurement shows** (the companion article, `bench/results`).
An effect nobody measured, on frame times, DPC latency, stutter or input lag, is attributed to the guides
that recommend the tweak or marked as not measured, never stated as fact, and the star ask names no
effect. Frame time and ISR/DPC time are not input lag. The method lives in rigpolice's
`bench-methodology.md`, section "Conclusions".

## The RigPolice pages that mirror this script

- **The hub card.** `src/lib/latency-toolbox.ts` in the rigpolice repo holds this script's card on
  https://rigpolice.com/system/latency-toolbox/: what it does, what was measured with it, and whether it
  writes an undo file. A release that changes any of those updates the card in the same pass; nothing
  there reads this repo, so the card drifts silently otherwise.
