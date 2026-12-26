# Milestone 2+ Automated QA Verification & Visual Screenshot Suite (3 Ships, Build Mode, CharGen v2)
$ErrorActionPreference = "Stop"

$RepoRoot = Split-Path -Parent $PSScriptRoot
Push-Location $RepoRoot

try {
    Write-Host "[1/8] Pytest JSON, Asset & IP-Hygiene Validation..." -ForegroundColor Cyan
    python -m pytest -v tests\test_data_schemas.py
    if ($LASTEXITCODE -ne 0) { throw "pytest failed ($LASTEXITCODE)" }

    Write-Host "[2/8] Godot 4.7 Asset Import & Headless Parse Check..." -ForegroundColor Cyan
    & godot --headless --path godot_project --import
    & godot --headless --path godot_project --quit
    if ($LASTEXITCODE -ne 0) { throw "Godot headless failed ($LASTEXITCODE)" }

    Write-Host "[3/8] Capture CharGen v2 (Nova + Classic Smuggler with Morph Sliders & Beard)..." -ForegroundColor Cyan
    & godot --path godot_project -- --qa-screenshot="qa/screenshots/m2_chargen_nova.png" --qa-wait-frames=14 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "CharGen Nova capture failed" }

    & godot --path godot_project -- --qa-preset=smuggler --qa-screenshot="qa/screenshots/m2_chargen_smuggler.png" --qa-wait-frames=14 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "CharGen Smuggler capture failed" }

    Write-Host "[4/8] Capture MV Kestrel-7 Upgraded Textured Walls + Build Mode & Attached Modules..." -ForegroundColor Cyan
    & godot --path godot_project -- --qa-scene="res://scenes/world/deck_and_flight.tscn" --qa-ship=mv_kestrel_7 --qa-zoom=1.75 --qa-livery=kestrel_polar --qa-build-demo --qa-screenshot="qa/screenshots/m2_kestrel_build_walls.png" --qa-wait-frames=24 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "Kestrel Build capture failed" }

    Write-Host "[5/8] Capture FV Albatros-Mk.IV Heavy Freighter (Interior & Exterior Flight Zoom)..." -ForegroundColor Cyan
    & godot --path godot_project -- --qa-scene="res://scenes/world/deck_and_flight.tscn" --qa-ship=fv_albatross_heavy --qa-zoom=1.45 --qa-livery=frontier_gold --qa-screenshot="qa/screenshots/m2_albatross_interior.png" --qa-wait-frames=24 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "Albatross Interior capture failed" }

    & godot --path godot_project -- --qa-scene="res://scenes/world/deck_and_flight.tscn" --qa-ship=fv_albatross_heavy --qa-zoom=0.55 --qa-livery=frontier_gold --qa-build-demo --qa-screenshot="qa/screenshots/m2_albatross_flight.png" --qa-wait-frames=22 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "Albatross Flight capture failed" }

    Write-Host "[6/8] Capture SC Dart-9 Fast Smuggler Scout (Holo-Sweep & Flight Zoom)..." -ForegroundColor Cyan
    & godot --path godot_project -- --qa-scene="res://scenes/world/deck_and_flight.tscn" --qa-ship=sc_dart_viper --qa-zoom=1.08 --qa-livery=orbital_stealth --qa-screenshot="qa/screenshots/m2_dart_sweep.png" --qa-wait-frames=22 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "Dart Sweep capture failed" }

    Write-Host "[7/8] Capture M2 Customs Inspection & Tactile Console Panel..." -ForegroundColor Cyan
    & godot --path godot_project -- --qa-scene="res://scenes/world/deck_and_flight.tscn" --qa-zoom=1.75 --qa-start-inspection --qa-screenshot="qa/screenshots/m2_inspection_live.png" --qa-wait-frames=45 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "Inspection Live capture failed" }

    & godot --path godot_project -- --qa-scene="res://scenes/world/deck_and_flight.tscn" --qa-zoom=1.75 --qa-start-inspection --qa-open-panel=cockpit_helm --qa-screenshot="qa/screenshots/m2_tactile_panel.png" --qa-wait-frames=20 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "Tactile Panel capture failed" }

    Write-Host "[8/8] Summary of Captured Screenshots:" -ForegroundColor Green
    Get-ChildItem qa\screenshots\m2_*.png | Select-Object Name, Length | Format-Table -AutoSize
}
finally {
    Pop-Location
}
