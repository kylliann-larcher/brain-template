[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [string]$BrainRoot,
    [string]$UserProfile = $env:USERPROFILE,
    [switch]$Json
)

# Existing directories and broken/foreign links are reported, never replaced.
$ErrorActionPreference = 'Stop'
$checks = New-Object 'System.Collections.Generic.List[object]'
function Add-Check([string]$Level, [string]$Code, [string]$Path, [string]$Message) {
    $checks.Add([pscustomobject]@{ Level = $Level; Code = $Code; Path = $Path; Message = $Message })
}
function Get-Entry([string]$Path) {
    $parent = Split-Path -Parent $Path
    if (Test-Path -LiteralPath $parent -PathType Container) {
        # Listing the parent also finds dangling junctions, unlike Test-Path.
        Get-ChildItem -LiteralPath $parent -Force | Where-Object { $_.Name -eq (Split-Path -Leaf $Path) } | Select-Object -First 1
    }
}
$rootPath = $null
try {
    $rootPath = & (Join-Path $PSScriptRoot 'resolve-brain.ps1') -BrainRoot $BrainRoot
    if ([string]::IsNullOrWhiteSpace($UserProfile)) { throw 'A user profile path is required.' }
    $profilePath = [IO.Path]::GetFullPath($UserProfile)
    $source = Join-Path $rootPath '.agents\skills'
    if (-not (Test-Path -LiteralPath $source -PathType Container)) { throw 'Brain skills directory is missing.' }
    $skills = @(Get-ChildItem -LiteralPath $source -Directory | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'SKILL.md') -PathType Leaf })
    if ($skills.Count -eq 0) { Add-Check Warning NoSkills $source 'No skills to install.' }
    foreach ($relativeTarget in @('.agents\skills', '.claude\skills')) {
        $target = Join-Path $profilePath $relativeTarget
        foreach ($skill in $skills) {
            $link = Join-Path $target $skill.Name
            try {
                $entry = Get-Entry $link
                if ($null -ne $entry) {
                    if ($entry.LinkType -in @('Junction', 'SymbolicLink')) {
                        $actualTargets = @($entry.Target | ForEach-Object {
                            $p = $_
                            if (-not [IO.Path]::IsPathRooted($p)) { $p = Join-Path $target $p }
                            [IO.Path]::GetFullPath($p).TrimEnd([char[]]'\/')
                        })
                        if ($actualTargets.Count -eq 0 -or @($actualTargets | Where-Object { -not (Test-Path -LiteralPath $_ -PathType Container) }).Count -gt 0) {
                            Add-Check Error BrokenLink $link 'Broken link; repair explicitly after review.'
                        } else {
                            if ($actualTargets -contains $skill.FullName.TrimEnd([char[]]'\/')) {
                                Add-Check Ok AlreadyLinked $link 'Already linked to this Brain.'
                            } else { Add-Check Error Conflict $link 'Existing link points elsewhere; left unchanged.' }
                        }
                    } else { Add-Check Error Conflict $link 'Existing file or directory; left unchanged.' }
                    continue
                }
                if ($WhatIfPreference) {
                    Add-Check Warning Planned $link 'WhatIf: junction would be created; no change made.'
                    continue
                }
                if ($PSCmdlet.ShouldProcess($link, 'Create junction to Brain skill')) {
                    if (-not (Test-Path -LiteralPath $target -PathType Container)) { New-Item -ItemType Directory -Path $target -Force | Out-Null }
                    New-Item -ItemType Junction -Path $link -Target $skill.FullName | Out-Null
                    Add-Check Ok Linked $link 'Junction created.'
                } else { Add-Check Warning Planned $link 'No change made (WhatIf or declined ShouldProcess).' }
            } catch { Add-Check Error InstallFailed $link $_.Exception.Message }
        }
    }
} catch { Add-Check Error Configuration $rootPath $_.Exception.Message }
$report = [pscustomobject]@{
    BrainRoot = $rootPath
    Errors = @($checks | Where-Object Level -eq 'Error').Count
    Warnings = @($checks | Where-Object Level -eq 'Warning').Count
    Checks = @($checks.ToArray())
}
if ($Json) { $report | ConvertTo-Json -Depth 6 } else { $report.Checks }
if ($report.Errors -gt 0) { exit 1 }
