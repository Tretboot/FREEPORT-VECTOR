# Build, test, and run FREEPORT VECTOR (Pure Blood 0.0.23) on Windows x64 (incl. pre-AVX CPUs).
param(
    [switch]$TestOnly,
    [switch]$BuildOnly,
    [string]$Screenshot = '',
    [string]$View = 'deck',
    [string[]]$ExtraArgs = @()
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

# Locate Blood 0.0.23 + MSVC/SDK environment (prefers staged target\win\env.ps1)
$winCandidates = @(
    'G:\AgentHome\copilot-worktrees\bloodshot\tretboot-intro-v2-sim\target\win',
    'G:\AgentHome\copilot-worktrees\bloodshot\neon4-sync-v012\target\win',
    'G:\AgentHome\bloodshot\target\win'
)
foreach ($wc in $winCandidates) {
    if (Test-Path "$wc\env.ps1") {
        . "$wc\env.ps1"
        break
    } elseif (Test-Path "$wc\bin\blood.exe") {
        $env:PATH = "$wc\bin;C:\Program Files\LLVM\bin;$env:PATH"
        if (-not $env:BLOOD_STD_STORE -and (Test-Path "$wc\std-store")) {
            $env:BLOOD_STD_STORE = "$wc\std-store"
        }
        break
    }
}

# Auto-detect x86-64-v3 via Clang (matches upstream bloodshot #1159)
if (-not $env:BLOOD_CPU) {
    $cc = if ($env:CC) { $env:CC } else { 'clang' }
    $macros = & $cc --no-default-config --target=x86_64-pc-windows-msvc -march=native -dM -E -x c NUL 2>$null
    $need = @('__AVX__','__AVX2__','__FMA__','__BMI__','__BMI2__','__F16C__','__LZCNT__','__MOVBE__')
    $okV3 = $true
    foreach ($f in $need) {
        if (-not ($macros -match "#define $f 1")) { $okV3 = $false; break }
    }
    if (-not $okV3) {
        $env:BLOOD_CPU = 'generic'
        Write-Host "[blood] Pre-x86-64-v3 CPU detected -> BLOOD_CPU=generic"
    }
}

if (-not (Test-Path "$root\pkg\ui\package.blood")) {
    & "$PSScriptRoot\setup-pkg.ps1"
}

Push-Location $root
try {
    Write-Host "[1/2] Running deterministic Pure-Blood tests..."
    & blood.exe test sim/sim_tests.blood app/ui_tests.blood
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    if ($TestOnly) { exit 0 }

    New-Item -ItemType Directory -Force "$root\target" | Out-Null
    Write-Host "[2/2] Building target\freeport_vector.exe (Pure Blood 0.0.23, D3D12)..."
    & blood.exe build fv_app.main -o target\freeport_vector.exe
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    if ($BuildOnly) { exit 0 }

    $runArgs = @()
    if ($Screenshot) {
        $runArgs += '--screenshot', $Screenshot, '--view', $View
    }
    if ($ExtraArgs) { $runArgs += $ExtraArgs }
    & "$root\target\freeport_vector.exe" @runArgs
    exit $LASTEXITCODE
} finally {
    Pop-Location
}
