# Milestone 2 Automated QA Verification & Visual Screenshot Suite
$ErrorActionPreference = "Stop"

$RepoRoot = Split-Path -Parent $PSScriptRoot
Push-Location $RepoRoot

try {
    Write-Host "[1/7] Pytest JSON, Asset & IP-Hygiene Validation..." -ForegroundColor Cyan
    python -m pytest -v tests\test_data_schemas.py
    if ($LASTEXITCODE -ne 0) { throw "pytest failed ($LASTEXITCODE)" }

    Write-Host "[2/7] Godot 4.7 Asset Import & Headless Parse Check..." -ForegroundColor Cyan
    & godot --headless --path godot_project --import
    & godot --headless --path godot_project --quit
    if ($LASTEXITCODE -ne 0) { throw "Godot headless failed ($LASTEXITCODE)" }

    Write-Host "[3/7] Capture M2 CharGen (Capt. Nova Style C + Modular Paperdoll Demo)..." -ForegroundColor Cyan
    & godot --path godot_project -- --qa-screenshot="qa/screenshots/m2_chargen_nova.png" --qa-wait-frames=14 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "CharGen Nova capture failed" }

    & godot --path godot_project -- --qa-preset=modular_demo --qa-screenshot="qa/screenshots/m2_chargen_modular.png" --qa-wait-frames=14 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "CharGen Modular capture failed" }

    Write-Host "[4/7] Capture M2 Deck Interior (Real Tileset, Wusel Sprites & Decluttered HUD)..." -ForegroundColor Cyan
    & godot --path godot_project -- --qa-scene="res://scenes/world/deck_and_flight.tscn" --qa-zoom=1.85 --qa-livery=kestrel_polar --qa-screenshot="qa/screenshots/m2_deck_interior.png" --qa-wait-frames=28 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "Deck Interior capture failed" }

    Write-Host "[5/7] Capture M2 Holo-Sweep Transition (Style A Cyan Scanline Roof Sweep)..." -ForegroundColor Cyan
    & godot --path godot_project -- --qa-scene="res://scenes/world/deck_and_flight.tscn" --qa-zoom=1.10 --qa-livery=kestrel_polar --qa-screenshot="qa/screenshots/m2_roof_sweep.png" --qa-wait-frames=22 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "Roof Sweep capture failed" }

    Write-Host "[6/7] Capture M2 Roof-Closed Flight Zoom (Armored Hull + Real Sector Ships)..." -ForegroundColor Cyan
    & godot --path godot_project -- --qa-scene="res://scenes/world/deck_and_flight.tscn" --qa-zoom=0.55 --qa-livery=frontier_gold --qa-screenshot="qa/screenshots/m2_roof_flight_zoom.png" --qa-wait-frames=22 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "Flight Zoom capture failed" }

    Write-Host "[7/7] Capture M2 Customs Inspection & Tactile Console Panel..." -ForegroundColor Cyan
    & godot --path godot_project -- --qa-scene="res://scenes/world/deck_and_flight.tscn" --qa-zoom=1.75 --qa-start-inspection --qa-screenshot="qa/screenshots/m2_inspection_live.png" --qa-wait-frames=45 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "Inspection Live capture failed" }

    & godot --path godot_project -- --qa-scene="res://scenes/world/deck_and_flight.tscn" --qa-zoom=1.75 --qa-start-inspection --qa-open-panel=cockpit_helm --qa-screenshot="qa/screenshots/m2_tactile_panel.png" --qa-wait-frames=22 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "Tactile Panel capture failed" }

    Write-Host "ALL MILESTONE 2 QA CHECKS & SCREENSHOTS PASSED." -ForegroundColor Green
    Get-ChildItem qa\screenshots\m2_*.png | Select-Object Name, Length | Format-Table -AutoSize
}
finally {
    Pop-Location
}
