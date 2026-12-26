# Milestone 1 Automated QA Verification & Visual Screenshot Suite
$ErrorActionPreference = "Stop"

$RepoRoot = Split-Path -Parent $PSScriptRoot
Push-Location $RepoRoot

try {
    Write-Host "[1/5] Pytest JSON & Cross-Reference Validation..." -ForegroundColor Cyan
    python -m pytest -q tests\test_data_schemas.py
    if ($LASTEXITCODE -ne 0) { throw "pytest failed ($LASTEXITCODE)" }

    Write-Host "[2/5] Godot 4.7 Class-Cache Import & Headless Parse Check..." -ForegroundColor Cyan
    & godot --headless --path godot_project --import
    & godot --headless --path godot_project --quit
    if ($LASTEXITCODE -ne 0) { throw "Godot headless failed ($LASTEXITCODE)" }

    Write-Host "[3/5] Capture M1 CharGen Screen..." -ForegroundColor Cyan
    & godot --path godot_project -- --qa-screenshot="qa/screenshots/m1_chargen.png" --qa-wait-frames=12 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "CharGen capture failed" }

    Write-Host "[4/5] Capture M1 Deck Interior (Polar Livery, Zelda-3/4 Walls, Squad HUD)..." -ForegroundColor Cyan
    & godot --path godot_project -- --qa-scene="res://scenes/world/deck_and_flight.tscn" --qa-zoom=1.85 --qa-livery=kestrel_polar --qa-screenshot="qa/screenshots/m1_deck_interior.png" --qa-wait-frames=25 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "Deck Interior capture failed" }

    Write-Host "[5/5] Capture M1 Roof-Closed Flight Zoom (Frontier Gold + Sensor Bubble) & Damage/Mishap..." -ForegroundColor Cyan
    & godot --path godot_project -- --qa-scene="res://scenes/world/deck_and_flight.tscn" --qa-zoom=0.55 --qa-livery=frontier_gold --qa-screenshot="qa/screenshots/m1_roof_flight_zoom.png" --qa-wait-frames=18 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "Flight Zoom capture failed" }

    & godot --path godot_project -- --qa-scene="res://scenes/world/deck_and_flight.tscn" --qa-zoom=1.85 --qa-livery=dockyard_red --qa-trigger-damage --qa-screenshot="qa/screenshots/m1_damage_and_mishap.png" --qa-wait-frames=45 --qa-quit
    if ($LASTEXITCODE -ne 0) { throw "Damage/Mishap capture failed" }

    Write-Host "ALL MILESTONE 1 QA CHECKS & SCREENSHOTS PASSED." -ForegroundColor Green
    Get-ChildItem qa\screenshots\m1_*.png | Select-Object Name, Length | Format-Table -AutoSize
}
finally {
    Pop-Location
}
