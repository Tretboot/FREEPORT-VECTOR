# Stages the pinned Blood 0.0.23 `pkg/` snapshot into `blood_project/pkg/` (gitignored).
# Reuses an existing local Bloodshot checkout if present so zero download is required.
param(
    [string]$BloodshotPkg = 'G:\AgentHome\bloodshot\pkg'
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$dst = Join-Path $root 'pkg'

if (-not (Test-Path $BloodshotPkg)) {
    $candidates = @(
        'G:\AgentHome\copilot-worktrees\bloodshot\tretboot-intro-v2-sim\pkg',
        'G:\AgentHome\copilot-worktrees\bloodshot\neon4-sync-v012\pkg'
    )
    foreach ($c in $candidates) {
        if (Test-Path $c) { $BloodshotPkg = $c; break }
    }
}

if (-not (Test-Path $BloodshotPkg)) {
    throw "Could not locate pinned Blood 0.0.23 pkg/ snapshot. Pass -BloodshotPkg <path>."
}

Write-Host "Staging pkg/ from $BloodshotPkg -> $dst ..."
robocopy $BloodshotPkg $dst /E /NFL /NDL /NJH /NJS /NC /NS /MT:8 | Out-Null
if ($LASTEXITCODE -ge 8) { throw "robocopy failed with exit code $LASTEXITCODE" }
Write-Host "OK: blood_project/pkg/ ready."
