# Milestone 2+ Automated QA Verification & Visual Screenshot Suite
# Verifies: CharGen Silt/Morph fix, Redesigned 3D-Normal-Mapped Ships, Thin Walls & Corridors,
# Dynamic 2D+3D-FX Lighting, Red Alert Strobes, Stealth Lights-Off Flashlight & Dock-Only Gating!
$ErrorActionPreference = "Stop"

$RepoRoot = Split-Path -Parent $PSScriptRoot
Push-Location $RepoRoot

try {
    Write-Host "[1/10] Pytest JSON, Topology Airtightness, Asset & IP-Hygiene Validation..." -ForegroundColor Cyan
    python -m pytest -v tests\test_data_schemas.py
    if ($LASTEXITCODE -ne 0) { throw "pytest failed ($LASTEXITCODE)" }

    Write-Host "[2/10] Godot 4.7 Asset Import & Headless Parse Check..." -ForegroundColor Cyan
    & godot --headless --path godot_project --import
    & godot --headless --path godot_project --quit
    if ($LASTEXITCODE -ne 0) { throw "Godot headless failed ($LASTEXITCODE)" }

    Write-Host "[3/10] Capture CharGen Silt + Typ A + Morph Repro (Zero Double-Image & Crisp Hair!)..." -ForegroundColor Cyan
    & godot --path godot_project -- --qa-preset=silt_morph --qa-screenshot="qa/screenshots/m2_chargen_silt_morph.png" --qa-wait-frames=14 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "CharGen Silt Morph capture failed" }

    & godot --path godot_project -- --qa-preset=smuggler --qa-screenshot="qa/screenshots/m2_chargen_smuggler.png" --qa-wait-frames=14 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "CharGen Smuggler capture failed" }

    Write-Host "[4/10] Capture MV Kestrel-7 Interior (Thin Walls, Clear Corridors, Corridor Lamps, Docked)..." -ForegroundColor Cyan
    & godot --path godot_project -- --qa-scene="res://scenes/world/deck_and_flight.tscn" --qa-ship=mv_kestrel_7 --qa-zoom=1.62 --qa-livery=kestrel_polar --qa-screenshot="qa/screenshots/m2_kestrel_interior_lit.png" --qa-wait-frames=26 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "Kestrel Interior Lit capture failed" }

    Write-Host "[5/10] Capture MV Kestrel-7 RED ALERT Boarding Strobe Corridor Lights..." -ForegroundColor Cyan
    & godot --path godot_project -- --qa-scene="res://scenes/world/deck_and_flight.tscn" --qa-ship=mv_kestrel_7 --qa-zoom=1.62 --qa-red-alert --qa-screenshot="qa/screenshots/m2_kestrel_red_alert.png" --qa-wait-frames=28 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "Kestrel Red Alert capture failed" }

    Write-Host "[6/10] Capture MV Kestrel-7 Stealth LIGHTS_OFF + Moving Inspector Flashlight..." -ForegroundColor Cyan
    & godot --path godot_project -- --qa-scene="res://scenes/world/deck_and_flight.tscn" --qa-ship=mv_kestrel_7 --qa-zoom=1.62 --qa-start-inspection --qa-lights-off --qa-screenshot="qa/screenshots/m2_kestrel_lights_off.png" --qa-wait-frames=44 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "Kestrel Lights Off capture failed" }

    Write-Host "[7/10] Capture MV Kestrel-7 Sculpted 3D Hull Mid-Holo-Sweep & Space Flight (3D-FX Lighting)..." -ForegroundColor Cyan
    & godot --path godot_project -- --qa-scene="res://scenes/world/deck_and_flight.tscn" --qa-ship=mv_kestrel_7 --qa-zoom=1.10 --qa-livery=kestrel_polar --qa-screenshot="qa/screenshots/m2_kestrel_blender_sweep.png" --qa-wait-frames=24 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "Kestrel Sweep capture failed" }

    & godot --path godot_project -- --qa-scene="res://scenes/world/deck_and_flight.tscn" --qa-ship=mv_kestrel_7 --qa-zoom=0.62 --qa-livery=kestrel_polar --qa-undocked --qa-screenshot="qa/screenshots/m2_kestrel_blender_flight.png" --qa-wait-frames=24 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "Kestrel Flight capture failed" }

    Write-Host "[8/10] Capture FV Albatros-Mk.IV Heavy Freighter (Interior + Space Flight)..." -ForegroundColor Cyan
    & godot --path godot_project -- --qa-scene="res://scenes/world/deck_and_flight.tscn" --qa-ship=fv_albatross_heavy --qa-zoom=1.40 --qa-livery=frontier_gold --qa-build-demo --qa-screenshot="qa/screenshots/m2_albatross_interior.png" --qa-wait-frames=24 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "Albatross Interior capture failed" }

    & godot --path godot_project -- --qa-scene="res://scenes/world/deck_and_flight.tscn" --qa-ship=fv_albatross_heavy --qa-zoom=0.58 --qa-livery=frontier_gold --qa-build-demo --qa-screenshot="qa/screenshots/m2_albatross_flight.png" --qa-wait-frames=24 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "Albatross Flight capture failed" }

    Write-Host "[9/10] Capture SC Dart-9 Fast Stealth Recon Corvette (Holo-Sweep & Flight)..." -ForegroundColor Cyan
    & godot --path godot_project -- --qa-scene="res://scenes/world/deck_and_flight.tscn" --qa-ship=sc_dart_viper --qa-zoom=1.08 --qa-livery=orbital_stealth --qa-screenshot="qa/screenshots/m2_dart_sweep.png" --qa-wait-frames=24 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "Dart Sweep capture failed" }

    Write-Host "[10/10] Summary of Captured Screenshots:" -ForegroundColor Green
    Get-ChildItem qa\screenshots\m2_*.png | Select-Object Name, Length, LastWriteTime | Format-Table -AutoSize
}
finally {
    Pop-Location
}
