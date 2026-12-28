#!/usr/bin/env python3
"""Generate godot_project/data/mod_credits.json for the FREEPORT VECTOR intro credits.

Reads ProTracker headers (module title, pattern names, message) of the 37 bundled
`.mod` files in `godot_project/assets/audio/mod/` and matches the internally
renamed demoscene files back to their original `mod/` collection names by exact
byte size, extracting "Artist - Title" where the original filename allows it.

Usage:  python tools/generate_mod_credits.py
"""

import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BUNDLED = os.path.join(ROOT, "godot_project", "assets", "audio", "mod")
LOCAL = os.path.join(ROOT, "mod")
OUT = os.path.join(ROOT, "godot_project", "data", "mod_credits.json")

# The 11 house-made originals (deterministic generator, see generate_fallback_mods.py)
ORIGINAL_FILES = {
    "freeport_sector_original.mod",
    "freeport_sector_drift.mod",
    "freeport_lane_wander.mod",
    "freeport_nebula_hum.mod",
    "freeport_patrol.mod",
    "freeport_customs_sweep.mod",
    "freeport_alert_original.mod",
    "freeport_red_alert_one.mod",
    "freeport_kobal_hunt.mod",
    "freeport_dock_lounge.mod",
    "freeport_fm_nights.mod",
}


def clean(raw: bytes) -> str:
    return raw.split(b"\x00", 1)[0].decode("latin-1", "ignore").strip()


def parse_header(path: str) -> dict:
    """ProTracker 3 header: title (0..19), 22 pattern names (24..111), message (382..1081)."""
    with open(path, "rb") as f:
        head = f.read(1082)
    if len(head) < 1082 or head[20:24] not in (b"M.K.", b"MTM2"):
        return {"title": "", "patterns": [], "message": ""}
    title = clean(head[0:20])
    patterns = [clean(head[24 + i * 4: 28 + i * 4]) for i in range(22)]
    patterns = [p for p in patterns if p]
    message = clean(head[382:1082])[:160]
    return {"title": title, "patterns": patterns, "message": message}


def main() -> int:
    # Index of the local (gitignored) collection by exact byte size.
    local_by_size = {}
    if os.path.isdir(LOCAL):
        for fn in os.listdir(LOCAL):
            if fn.lower().endswith(".mod"):
                p = os.path.join(LOCAL, fn)
                local_by_size.setdefault(os.path.getsize(p), []).append(fn)

    tracks = []
    unmatched = []
    for fn in sorted(os.listdir(BUNDLED)):
        if not fn.lower().endswith(".mod"):
            continue
        bpath = os.path.join(BUNDLED, fn)
        head = parse_header(bpath)
        artist, title, original = "", "", False

        if fn in ORIGINAL_FILES:
            original = True
            artist = "TRETBOOT"
            title = head["title"] or fn[:-4].replace("_", " ").title()
        else:
            size = os.path.getsize(bpath)
            candidates = local_by_size.get(size, [])
            src = candidates[0] if len(candidates) == 1 else None
            if src:
                stem = os.path.splitext(src)[0]
                if " - " in stem:
                    artist, name = stem.split(" - ", 1)
                    artist, name = artist.strip(), name.strip()
                    title = head["title"] or name
                else:
                    title = head["title"] or stem.strip()
            else:
                unmatched.append(fn)
                title = head["title"] or fn[:-4].replace("_", " ").title()

        tracks.append(
            {
                "file": fn,
                "artist": artist,
                "title": title,
                "original": original,
            }
        )

    out = {
        "generated": "2026-12-28",
        "source": "ProTracker-Header (Modultitel/Pattern-Names) + Original-Dateinamen aus mod/",
        "note": "Credits aus den MOD-Dateien extrahiert; 'original' = eigene FREEPORT-FM-Tracks. "
        "Rechtsinhaber koennen sich jederzeit beim Projekt melden.",
        "tracks": tracks,
    }
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8") as f:
        json.dump(out, f, ensure_ascii=False, indent=2)

    print(f"wrote {OUT} ({len(tracks)} tracks)")
    for t in tracks:
        a = t["artist"] or "-"
        print(f"  {t['file']:<32} {a:<30} {t['title']}")
    if unmatched:
        print(f"WARNING: {len(unmatched)} files matched no local source by size: {unmatched}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
