[CmdletBinding()]
param(
    [string]$BrainRoot,
    [string]$UserProfile = $env:USERPROFILE,
    [switch]$Json,
    [switch]$Brief
)

# Read-only checks. Scope is deliberately limited to active entry points:
# root Markdown, project about.md, SKILL.md, todos and ideas.
# Never recurse through archives, conversations, secrets or .ai review files.
$ErrorActionPreference = 'Stop'
$checks = New-Object 'System.Collections.Generic.List[object]'
function Add-Check([string]$Level, [string]$Code, [string]$Path, [string]$Message) {
    $checks.Add([pscustomobject]@{ Level = $Level; Code = $Code; Path = $Path; Message = $Message })
}
function Get-Entry([string]$Path) {
    $parent = Split-Path -Parent $Path
    if (Test-Path -LiteralPath $parent -PathType Container) {
        Get-ChildItem -LiteralPath $parent -Force | Where-Object { $_.Name -eq (Split-Path -Leaf $Path) } | Select-Object -First 1
    }
}
function Test-LocalReference([string]$Reference, [string]$Document, [string]$Root, [switch]$MarkdownLink) {
    $ref = $Reference.Trim().Trim([char[]]'<>')
    $ref = $ref -replace ':\d+(?:-\d+)?$', ''
    $ref = $ref -replace '#.*$', ''
    if (-not $ref -or $ref -match 'AAAA-MM-JJ' -or $ref.Replace('\', '/') -ieq 'notes/.pending-dreams.md' -or $ref -match '^[a-zA-Z][a-zA-Z0-9+.-]+://' -or $ref -match '^(mailto:|data:|~)' -or $ref -match '[*?<>|]' -or $ref -match '(^|[/\\])(\.secrets|archive|conversations)([/\\]|$)') { return }
    # Bare labels and extensionless commands are not asserted to be file paths.
    if (-not $MarkdownLink -and $ref -notmatch '(?i)\.(md|ps1|json|py|mjs|js|ts|tsx|txt|csv|pdf|png|jpg|jpeg|webp|mp4|docx|xlsx|pptx)$') { return }
    try {
        $ref = [Uri]::UnescapeDataString($ref)
        if ([IO.Path]::IsPathRooted($ref)) { $candidates = @($ref) }
        else { $candidates = @((Join-Path (Split-Path -Parent $Document) $ref), (Join-Path $Root $ref)) }
        $found = $false
        foreach ($candidate in $candidates) {
            $normalized = [IO.Path]::GetFullPath($candidate)
            # Also protect against a relative traversal into an excluded tree.
            if ($normalized -match '(^|[/\\])(\.secrets|archive|conversations)([/\\]|$)') { continue }
            if (Test-Path -LiteralPath $normalized) { $found = $true; break }
        }
        if (-not $found) { Add-Check Warning MissingReference $Document ("Local reference not found: " + $Reference) }
    } catch { Add-Check Warning InvalidReference $Document ("Could not check local reference: " + $Reference) }
}
function Invoke-GitProbe([string]$Executable, [string]$Root, [string[]]$Arguments) {
    $oldPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        $output = @(& $Executable -C $Root @Arguments 2>&1)
        $nativeExit = $LASTEXITCODE
    } finally { $ErrorActionPreference = $oldPreference }
    [pscustomobject]@{ ExitCode = $nativeExit; Output = @($output | ForEach-Object { $_.ToString() }) }
}

$rootPath = $null
try {
    $rootPath = & (Join-Path $PSScriptRoot 'resolve-brain.ps1') -BrainRoot $BrainRoot
    Add-Check Ok Root $rootPath 'Brain markers found; no files will be changed.'
    if ([string]::IsNullOrWhiteSpace($UserProfile)) { throw 'A user profile path is required.' }
    $profilePath = [IO.Path]::GetFullPath($UserProfile)
    $skillRoot = Join-Path $rootPath '.agents\skills'
    $documents = New-Object 'System.Collections.Generic.List[string]'
    foreach ($file in Get-ChildItem -LiteralPath $rootPath -File -Filter '*.md') { $documents.Add($file.FullName) }
    foreach ($relative in @('notes\todos.md', 'notes\ideas.md')) {
        $path = Join-Path $rootPath $relative
        if (Test-Path -LiteralPath $path -PathType Leaf) { $documents.Add($path) }
    }
    if (Test-Path -LiteralPath $skillRoot -PathType Container) {
        $skills = @(Get-ChildItem -LiteralPath $skillRoot -Directory)
        foreach ($skill in $skills) {
            $skillFile = Join-Path $skill.FullName 'SKILL.md'
            if (-not (Test-Path -LiteralPath $skillFile -PathType Leaf)) {
                Add-Check Error MissingSkillFile $skillFile 'Skill directory has no SKILL.md.'
                continue
            }
            $documents.Add($skillFile)
            $lines = @(Get-Content -LiteralPath $skillFile -Encoding UTF8)
            $text = $lines -join "`n"
            $header = [regex]::Match($text, '(?s)\A---\r?\n(.*?)\r?\n---(?:\r?\n|$)')
            if (-not $header.Success -or $header.Groups[1].Value -notmatch '(?m)^name:[ \t]*\S.*' -or $header.Groups[1].Value -notmatch '(?m)^description:[ \t]*\S.*') {
                Add-Check Error SkillHeader $skillFile 'Expected front matter with non-empty name and description.'
            } else { Add-Check Ok SkillHeader $skillFile 'Required front matter fields found (not a full YAML parser).' }
            if ($lines.Count -gt 150) { Add-Check Warning SkillLength $skillFile ("Skill exceeds 150 lines: " + $lines.Count) }
            else { Add-Check Ok SkillLength $skillFile ("Skill lines: " + $lines.Count) }
            foreach ($relativeTarget in @('.agents\skills', '.claude\skills')) {
                $link = Join-Path (Join-Path $profilePath $relativeTarget) $skill.Name
                $entry = Get-Entry $link
                if ($null -eq $entry) { Add-Check Warning MissingLink $link 'No global link; local skill discovery may still work.'; continue }
                if ($entry.LinkType -notin @('Junction', 'SymbolicLink')) { Add-Check Error LinkConflict $link 'Existing entry is not a link to this Brain.'; continue }
                $targets = @($entry.Target | ForEach-Object {
                    $p = $_
                    if (-not [IO.Path]::IsPathRooted($p)) { $p = Join-Path (Split-Path -Parent $link) $p }
                    [IO.Path]::GetFullPath($p).TrimEnd([char[]]'\/')
                })
                if ($targets.Count -eq 0 -or @($targets | Where-Object { -not (Test-Path -LiteralPath $_ -PathType Container) }).Count -gt 0) { Add-Check Error BrokenLink $link 'Link target is unavailable.'; continue }
                if ($targets -contains $skill.FullName.TrimEnd([char[]]'\/')) { Add-Check Ok SkillLink $link 'Link points to this Brain.' }
                else { Add-Check Error LinkConflict $link 'Link points to a different directory.' }
            }
        }
    } else { Add-Check Error MissingSkills $skillRoot 'Brain skills directory is missing.' }
    $projectsRoot = Join-Path $rootPath 'projects'
    if (Test-Path -LiteralPath $projectsRoot -PathType Container) {
        foreach ($project in Get-ChildItem -LiteralPath $projectsRoot -Directory | Where-Object { $_.Name -ne '_template' }) {
            $about = Join-Path $project.FullName 'about.md'
            if (-not (Test-Path -LiteralPath $about -PathType Leaf)) { Add-Check Warning ProjectAbout $about 'Project entry point is missing.'; continue }
            $documents.Add($about)
            $text = Get-Content -LiteralPath $about -Encoding UTF8 -Raw
            if ($text -match '(?im)^-\s+Statut\s*:\s*(actif|en cours)\b') {
                $fields = [ordered]@{
                    'Last verification' = '(?im)^-\s+Derni\u00e8re v\u00e9rification(?: documentaire)?[ \t]*:[ \t]*\S'
                    'Reference source' = '(?im)^-\s+Source de r\u00e9f\u00e9rence[ \t]*:[ \t]*\S'
                    'Next action' = '(?im)^-\s+Prochaine action[ \t]*:[ \t]*\S'
                    'Owner' = '(?im)^-\s+Responsable(?: de cette action)?[ \t]*:[ \t]*\S'
                    'Completion criterion' = '(?im)^-\s+Termin\u00e9 quand[ \t]*:[ \t]*\S'
                }
                foreach ($field in $fields.Keys) {
                    if ($text -notmatch $fields[$field]) { Add-Check Warning ProjectMetadata $about ("Active project missing metadata: " + $field) }
                }
            }
        }
    }
    foreach ($document in @($documents.ToArray() | Select-Object -Unique)) {
        $text = Get-Content -LiteralPath $document -Encoding UTF8 -Raw
        $links = New-Object 'System.Collections.Generic.HashSet[string]'
        $inlinePaths = New-Object 'System.Collections.Generic.HashSet[string]'
        foreach ($match in [regex]::Matches($text, '\[[^\]]*\]\((?<path><[^>]+>|[^)\s]+)(?:\s+"[^"]*")?\)')) { [void]$links.Add($match.Groups['path'].Value) }
        foreach ($match in [regex]::Matches($text, '`(?<path>[^`\r\n]+)`')) {
            if ($match.Groups['path'].Value -match '[/\\]') { [void]$inlinePaths.Add($match.Groups['path'].Value) }
        }
        foreach ($reference in $links) { Test-LocalReference $reference $document $rootPath -MarkdownLink }
        foreach ($reference in $inlinePaths) { if (-not $links.Contains($reference)) { Test-LocalReference $reference $document $rootPath } }
    }
    $git = Get-Command git -ErrorAction SilentlyContinue
    if ($null -eq $git) { Add-Check Warning GitUnavailable $rootPath 'Git executable not found; commit could not be checked.' }
    else {
        try {
            if (-not (Test-Path -LiteralPath (Join-Path $rootPath '.git'))) {
                Add-Check Error GitNoRepository $rootPath 'Brain has no local .git entry; no Brain repository could be checked.'
            } else {
                $repository = Invoke-GitProbe $git.Source $rootPath @('rev-parse', '--show-toplevel')
                if ($repository.ExitCode -ne 0) {
                    Add-Check Warning GitInspectionFailed $rootPath ("Cannot inspect Git repository (exit " + $repository.ExitCode + '); commit presence is unknown. Check local access and ownership.')
                } elseif ([IO.Path]::GetFullPath(($repository.Output -join '').Trim()).TrimEnd([char[]]'\/') -ine $rootPath) {
                    Add-Check Warning GitInspectionFailed $rootPath 'Git resolved a different repository root; Brain commit presence is unknown.'
                } else {
                    $head = Invoke-GitProbe $git.Source $rootPath @('rev-parse', '--verify', '--quiet', 'HEAD')
                    if ($head.ExitCode -eq 0) { Add-Check Ok GitCommit $rootPath ("Local commit exists: " + ($head.Output -join '')) }
                    elseif ($head.ExitCode -eq 1) { Add-Check Error GitNoCommit $rootPath 'Repository is accessible but HEAD does not identify a valid local commit.' }
                    else { Add-Check Warning GitInspectionFailed $rootPath ("Cannot inspect Git HEAD (exit " + $head.ExitCode + '); commit presence is unknown.') }
                }
            }
        } catch { Add-Check Warning GitInspectionFailed $rootPath 'Git inspection could not be completed; commit presence is unknown.' }
    }
    # Upkeep: things a session was supposed to tidy up. Local data only, no network.
    $pendingDir = Join-Path $rootPath 'notes\pending'
    if (Test-Path -LiteralPath $pendingDir -PathType Container) {
        $pendingCount = @(Get-ChildItem -LiteralPath $pendingDir -File -Filter '*.md').Count
        if ($pendingCount -gt 0) { Add-Check Warning PendingSessions $pendingDir ("$pendingCount session(s) en attente dans notes/pending : lancer dream.") }
    }
    $planPath = Join-Path $rootPath '.ai\PLAN.md'
    if (Test-Path -LiteralPath $planPath -PathType Leaf) {
        $planText = Get-Content -LiteralPath $planPath -Encoding UTF8 -Raw
        $task = [regex]::Match([string]$planText, '(?ms)^## T.che en cours[ \t]*\r?\n(?<body>.*)\z').Groups['body'].Value.Trim()
        if ($task -and $task -notmatch '\AAucune d.l.gation en cours\.?\z') { Add-Check Warning PlanNotEmpty $planPath 'Plan de delegation non vide : tache Codex en cours, ou plan a vider.' }
    }
    if ($null -ne $git -and (Test-Path -LiteralPath (Join-Path $rootPath '.git'))) {
        $remotes = Invoke-GitProbe $git.Source $rootPath @('remote')
        if ($remotes.ExitCode -eq 0 -and $remotes.Output.Count -gt 0) {
            $ahead = Invoke-GitProbe $git.Source $rootPath @('rev-list', '--count', 'HEAD', '--not', '--remotes')
            if ($ahead.ExitCode -eq 0 -and [int]($ahead.Output -join '') -gt 0) { Add-Check Warning UnpushedCommits $rootPath (($ahead.Output -join '') + ' commit(s) local(aux) non envoye(s) sur GitHub (etat connu localement).') }
        }
    }
    Add-Check Ok Scope $rootPath 'Checked entry-point Markdown only; excluded .secrets, archive, conversations and .ai reviews. No account or remote repository queried.'
} catch { Add-Check Error CheckFailed $rootPath $_.Exception.Message }
$report = [pscustomobject]@{
    BrainRoot = $rootPath
    Errors = @($checks | Where-Object Level -eq 'Error').Count
    Warnings = @($checks | Where-Object Level -eq 'Warning').Count
    Checks = @($checks.ToArray())
}
if ($Brief) {
    # Session-start view: upkeep reminders and errors only. Always exits 0.
    $notable = @($checks | Where-Object { $_.Level -eq 'Error' -or $_.Code -in @('PendingSessions', 'PlanNotEmpty', 'UnpushedCommits') })
    if ($notable.Count -gt 0) {
        'Entretien du Brain (a signaler en une ligne) :'
        $notable | ForEach-Object { '- ' + $_.Message }
    }
    exit 0
}
if ($Json) { $report | ConvertTo-Json -Depth 6 } else { $report.Checks }
if ($report.Errors -gt 0) { exit 1 }
