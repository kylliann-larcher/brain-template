[CmdletBinding()]
param([string]$BrainRoot)

# One immutable reference per session; never copy a transcript or invent a summary.
$ErrorActionPreference = 'Stop'
$stage = 'read input'
try {
    $reader = New-Object IO.StreamReader([Console]::OpenStandardInput(), (New-Object Text.UTF8Encoding($false, $true)), $true)
    try { $raw = $reader.ReadToEnd() } finally { $reader.Dispose() }
    if ([string]::IsNullOrWhiteSpace($raw)) { throw 'Missing input.' }
    $stage = 'parse hook JSON'
    $data = $raw | ConvertFrom-Json -ErrorAction Stop
    $stage = 'validate hook input'
    if ($null -eq $data -or $data -isnot [pscustomobject]) { throw 'Expected a JSON object.' }
    if ($data.session_id -isnot [string] -or [string]::IsNullOrWhiteSpace($data.session_id) -or $data.session_id.Length -gt 256 -or $data.session_id -match '[\x00-\x1f\x7f]') { throw 'Invalid session_id.' }
    if ($data.transcript_path -isnot [string] -or [string]::IsNullOrWhiteSpace($data.transcript_path) -or $data.transcript_path.Length -gt 32768 -or $data.transcript_path -match '[\x00-\x1f\x7f]') { throw 'Invalid transcript_path.' }
    if ($null -ne $data.hook_event_name -and $data.hook_event_name -ne 'SessionEnd') { throw 'Unexpected hook event.' }
    $stage = 'resolve Brain root'
    $defaultRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
    $rootPath = & (Join-Path $defaultRoot 'scripts\resolve-brain.ps1') -BrainRoot $BrainRoot
    $stage = 'prepare session reference'
    $safeId = $data.session_id -replace '[^A-Za-z0-9_-]', '_'
    if ($safeId.Length -gt 48) { $safeId = $safeId.Substring(0, 48) }
    $sha = [Security.Cryptography.SHA256]::Create()
    try { $digest = [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($data.session_id))).Replace('-', '').Substring(0, 16).ToLowerInvariant() } finally { $sha.Dispose() }
    $zone = [TimeZoneInfo]::Local
    $stamp = [TimeZoneInfo]::ConvertTimeFromUtc([DateTime]::UtcNow, $zone).ToString('yyyy-MM-dd HH:mm')
    $reference = [ordered]@{ session_id = $data.session_id; agent = 'claude'; recorded_at = $stamp; timezone = $zone.Id; transcript_path = $data.transcript_path }
    $content = "# Pending session reference`r`n`r`n" + ($reference | ConvertTo-Json -Depth 3) + "`r`n"
    $queue = Join-Path $rootPath 'notes\pending'
    $stage = 'write session reference'
    if (-not (Test-Path -LiteralPath $queue -PathType Container)) { [IO.Directory]::CreateDirectory($queue) | Out-Null }
    $file = Join-Path $queue ($safeId + '-' + $digest + '.md')
    $bytes = (New-Object Text.UTF8Encoding($false)).GetBytes($content)
    for ($attempt = 0; $attempt -lt 20; $attempt++) {
        try {
            $stream = [IO.File]::Open($file, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None)
            try { $stream.Write($bytes, 0, $bytes.Length); $stream.Flush() } finally { $stream.Dispose() }
            exit 0
        } catch [IO.IOException] {
            # Another SessionEnd may have created this file since our first check.
            # FileShare.None prevents accepting a partially written reference.
            if ([IO.File]::Exists($file)) {
                try {
                    $existing = [IO.File]::ReadAllText($file, [Text.Encoding]::UTF8)
                    $jsonStart = $existing.IndexOf('{')
                    if ($jsonStart -lt 0) { throw 'Existing session reference is invalid.' }
                    $stored = $existing.Substring($jsonStart) | ConvertFrom-Json -ErrorAction Stop
                    if ($stored.session_id -cne $data.session_id -or $stored.transcript_path -cne $data.transcript_path -or $stored.agent -ne 'claude') { throw 'Existing session reference is invalid.' }
                    exit 0
                } catch [IO.IOException] { }
            }
            if ($attempt -eq 19) { throw 'Session reference remained unavailable after bounded retry.' }
            Start-Sleep -Milliseconds 50
        }
    }
} catch {
    # Never echo raw input or transcript contents into diagnostics.
    [Console]::Error.WriteLine("Brain SessionEnd failed during: $stage.")
    exit 1
}
