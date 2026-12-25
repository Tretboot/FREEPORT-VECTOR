# Minimal end-to-end toolchain smoke check for FREEPORT VECTOR
$ErrorActionPreference = "Stop"

$RepoRoot = Split-Path -Parent $PSScriptRoot
Push-Location $RepoRoot

try {
    Write-Host "[1/3] Godot 4.7 Headless Parse & Boot Check..." -ForegroundColor Cyan
    & godot --headless --path godot_project --quit
    if ($LASTEXITCODE -ne 0) { throw "Godot headless boot failed ($LASTEXITCODE)" }

    Write-Host "[2/3] Godot Ingame Screenshot Export Check..." -ForegroundColor Cyan
    & godot --path godot_project -- --qa-screenshot="qa/screenshots/smoke_godot_ingame.png" --qa-wait-frames=10 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "Godot screenshot export failed ($LASTEXITCODE)" }

    Write-Host "[3/3] Blender 5.3 CLI glTF Export Check..." -ForegroundColor Cyan
    & "G:\Tools\Blender\blender.exe" --background --factory-startup --python blender_assets\scripts\check_blender_pipeline.py
    if ($LASTEXITCODE -ne 0) { throw "Blender CLI check failed ($LASTEXITCODE)" }

    Write-Host "ALL TOOLCHAIN CHECKS PASSED." -ForegroundColor Green
}
finally {
    Pop-Location
}
