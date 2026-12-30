param(
    [Parameter(Mandatory)][string]$Script,
    [Parameter(Mandatory)][string]$Root,
    [Parameter(Mandatory)][string]$Ps
)

$ErrorActionPreference = 'Stop'
$Script = (Resolve-Path -LiteralPath $Script).Path
$folder = Split-Path -Parent $Script
$problems = [System.Collections.Generic.List[string]]::new()
$label = 'start'
$softwareIdPattern = '^(HTREE\\ROOT|ROOT|SWD|SW)\\'

function Write-Note([string[]]$Lines) { foreach ($l in $Lines) { Write-Host $l } }
function Add-Problem([string]$Text) { $problems.Add("$label - $Text"); Write-Host "PROBLEM: $Text" }
function Get-Ghosts {
    foreach ($d in @(Get-PnpDevice | Where-Object { -not $_.Present })) {
        $name = if ($d.FriendlyName) { $d.FriendlyName } else { $d.InstanceId }
        [pscustomobject]@{ Name = $name; Class = "$($d.Class)"; Software = $d.InstanceId -match $softwareIdPattern }
    }
}
function Get-DeviceIds { @(Get-PnpDevice | ForEach-Object { "$($_.InstanceId)" } | Sort-Object -Unique) }
function Get-RootFiles { @(Get-ChildItem -LiteralPath $Root | ForEach-Object Name | Sort-Object) }
function Get-FolderFiles { @(Get-ChildItem -LiteralPath $folder -File | ForEach-Object Name | Sort-Object) }

function Invoke-Script([string[]]$Switches) {
    $ErrorActionPreference = 'Continue'
    $out = & $Ps -NoProfile -ExecutionPolicy Bypass -File $Script @Switches 2>&1 | ForEach-Object { "$_" -replace '\x1b\[[0-9;]*m', '' }
    $code = $LASTEXITCODE
    Write-Note "> remove-hidden-devices.ps1 $($Switches -join ' ')"
    $out | ForEach-Object { Write-Host "  $_" }
    if ($code -ne 0) { Add-Problem "exit code $code" }
    if (@($out | Where-Object { $_ -match '^ERROR:' }).Count) { Add-Problem 'the run printed an ERROR: line' }
    return ,@($out)
}

function Get-Listed([string[]]$Out) {
    foreach ($line in $Out) {
        if ($line -notmatch '^   -> (.+)$') { continue }
        $text = $Matches[1]
        $software = $text -match '  \(Software device[^)]*\)$'
        $text = $text -replace '  \(Software device[^)]*\)$', ''
        $class = ''
        if ($text -match '  \[([^\]]*)\]$') { $class = $Matches[1]; $text = $text -replace '  \[[^\]]*\]$', '' }
        "$text|$class|$software"
    }
}

$nt = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
$psv = (& $Ps -NoProfile -Command '$PSVersionTable.PSVersion.ToString()')
Write-Note "$($nt.ProductName) $($nt.DisplayVersion), build $($nt.CurrentBuild).$($nt.UBR), $env:PROCESSOR_ARCHITECTURE"
Write-Note "PowerShell $($PSVersionTable.PSVersion) runs the check, $psv runs the script"
Write-Note "Elevated: $(([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))"

$idsBefore = @(Get-DeviceIds)
$rootBefore = @(Get-RootFiles)
$folderBefore = @(Get-FolderFiles)
$ghosts = @(Get-Ghosts)
Write-Note "Hidden devices on this machine: $($ghosts.Count)"
foreach ($g in $ghosts) { Write-Note "  $($g.Name) | $($g.Class) | software device: $($g.Software)" }

$label = '-Status'
$out = Invoke-Script @('-Status')
$label = 'after the run'

$idsAfter = @(Get-DeviceIds)
foreach ($id in $idsBefore) {
    if ($idsAfter -notcontains $id) { Add-Problem "device $id is gone from Get-PnpDevice after a run that lists only" }
}
if (@(Compare-Object $rootBefore @(Get-RootFiles)).Count) { Add-Problem 'a file appeared in or disappeared from the root folder' }
if (@(Compare-Object $folderBefore @(Get-FolderFiles)).Count) { Add-Problem 'a file appeared in or disappeared from the script folder' }

$label = '-Status'
$version = [regex]::Match((Get-Content -LiteralPath $Script -Raw), '(?m)^\.VERSION\s+(\S+)').Groups[1].Value
$expected = if ($version -eq '0.0.0') { 'dev build' } else { "v$version" }
$banner = @($out | Where-Object { $_ -match '^\s*REMOVE HIDDEN DEVICES' })
if ($banner.Count -ne 1) { Add-Problem "the banner is printed $($banner.Count) times, not once" }
elseif ($banner[0] -cne "  REMOVE HIDDEN DEVICES $expected") { Add-Problem "the banner reads '$($banner[0].Trim())', the .VERSION line says $version" }

$found = @($out | Where-Object { $_ -match '^Found (\d+) hidden device\(s\):$' })
$none = @($out | Where-Object { $_ -eq 'No hidden devices found.' })
$listed = @(Get-Listed $out)
$expectedRows = @($ghosts | ForEach-Object { "$($_.Name)|$($_.Class)|$($_.Software)" })
Write-Note "rows: $($listed.Count), hidden devices: $($ghosts.Count)"
if ($ghosts.Count) {
    if ($none.Count) { Add-Problem 'the run found no hidden device where Get-PnpDevice lists them' }
    if ($found.Count -ne 1) { Add-Problem "the 'Found N hidden device(s)' line is printed $($found.Count) times, not once" }
    elseif ([int]([regex]::Match($found[0], '^Found (\d+) ').Groups[1].Value) -ne $ghosts.Count) { Add-Problem "the run says '$($found[0])', Get-PnpDevice lists $($ghosts.Count) hidden devices" }
    foreach ($diff in @(Compare-Object $expectedRows $listed -CaseSensitive)) {
        $side = if ($diff.SideIndicator -eq '<=') { 'is not listed' } else { 'is listed and belongs to no hidden device' }
        Add-Problem "'$($diff.InputObject)' $side"
    }
} else {
    if ($none.Count -ne 1) { Add-Problem "'No hidden devices found.' is printed $($none.Count) times, not once, for a machine without a hidden device" }
    if ($found.Count -or $listed.Count) { Add-Problem 'the run lists hidden devices where Get-PnpDevice finds none' }
}

Write-Note ''
Write-Note "Problems: $($problems.Count)"
$problems | ForEach-Object { Write-Host "  $_" }
exit ([int]($problems.Count -gt 0))
