[CmdletBinding()]
param([string]$BrainRoot)

# Read-only resolver. A configured root must be valid: never fall back silently.
$ErrorActionPreference = 'Stop'
$candidate = $BrainRoot
if ([string]::IsNullOrWhiteSpace($candidate)) { $candidate = $env:BRAIN_ROOT }
if ([string]::IsNullOrWhiteSpace($candidate)) { $candidate = Split-Path -Parent $PSScriptRoot }
$resolved = Resolve-Path -LiteralPath $candidate -ErrorAction Stop
if ($resolved.Provider.Name -ne 'FileSystem') { throw 'Brain root must be a filesystem directory.' }
$rootPath = $resolved.ProviderPath.TrimEnd([char[]]'\/')
foreach ($marker in @('AGENTS.md', 'memory.md')) {
    if (-not (Test-Path -LiteralPath (Join-Path $rootPath $marker) -PathType Leaf)) {
        throw "Invalid Brain root: missing $marker."
    }
}
$rootPath
