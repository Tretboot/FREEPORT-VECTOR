#!/usr/bin/env python3
"""Generates the printable FREEPORT VECTOR v0.1.2 Pilot's Manual PDF (`FREEPORT_VECTOR_Handbuch_v0.1.2.pdf`).

Pure-Pillow multi-page A4 high-DPI (150 DPI, 1240x1754) PDF renderer with Clean Neo-Anime
dark-navy/cyan/amber layout, crisp embedded v0.1.2 gameplay screenshots, keybind tables,
MU/TH/UR tactical guides, and Save/Load & Linux/NixOS launch notes!
Outputs cleanly to both `docs/` and `release/` so it bundles directly into the ZIP & TAR.GZ!
"""
from __future__ import annotations

from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
FONTS_DIR = ROOT / "godot_project" / "assets" / "fonts"
SHOTS_DIR = ROOT / "docs" / "screenshots"
OUT_DOCS = ROOT / "docs" / "FREEPORT_VECTOR_Handbuch_v0.1.2.pdf"
OUT_REL = ROOT / "release" / "FREEPORT_VECTOR_Handbuch_v0.1.2.pdf"

W, H = 1240, 1754
BG = (9, 19, 36)
PANEL = (14, 29, 52)
CYAN = (34, 227, 255)
AMBER = (242, 177, 52)
GREEN = (60, 232, 158)
TEXT = (228, 240, 250)
MUTED = (146, 176, 206)
BORDER = (38, 78, 120)


def load_font(name: str, size: int) -> ImageFont.FreeTypeFont:
    p = FONTS_DIR / name
    if p.exists():
        return ImageFont.truetype(str(p), size)
    return ImageFont.load_default()


def new_page(page_num: int, header_title: str) -> tuple[Image.Image, ImageDraw.ImageDraw]:
    im = Image.new("RGB", (W, H), BG)
    dr = ImageDraw.Draw(im)
    f_hdr = load_font("ChakraPetch-Bold.ttf", 22)
    f_sm = load_font("ShareTechMono-Regular.ttf", 18)
    dr.rectangle([48, 42, W - 48, 96], fill=PANEL, outline=CYAN, width=2)
    dr.text((70, 56), f"FREEPORT VECTOR v0.1.2  //  {header_title}", fill=CYAN, font=f_hdr)
    dr.text((W - 190, 60), f"SEITE {page_num} / 4", fill=AMBER, font=f_sm)
    dr.line([48, H - 64, W - 48, H - 64], fill=BORDER, width=2)
    dr.text((54, H - 50), "FREEPORT VECTOR — Offizielles Piloten- & Schmuggler-Handbuch (Tretboot)", fill=MUTED, font=f_sm)
    return im, dr


def draw_section(dr: ImageDraw.ImageDraw, x: int, y: int, w: int, h: int, title: str, lines: list[str], accent=CYAN) -> None:
    dr.rounded_rectangle([x, y, x + w, y + h], radius=10, fill=PANEL, outline=accent, width=2)
    f_t = load_font("ChakraPetch-Bold.ttf", 24)
    f_b = load_font("ShareTechMono-Regular.ttf", 19)
    dr.text((x + 20, y + 14), title, fill=accent, font=f_t)
    dr.line([x + 18, y + 50, x + w - 18, y + 50], fill=BORDER, width=1)
    cy = y + 64
    for ln in lines:
        col = AMBER if ln.startswith("•") else (GREEN if ln.startswith("TIPP:") else TEXT)
        dr.text((x + 20, cy), ln, fill=col, font=f_b)
        cy += 27


def paste_shot(im: Image.Image, dr: ImageDraw.ImageDraw, shot_name: str, x: int, y: int, w: int, h: int, caption: str) -> None:
    p = SHOTS_DIR / shot_name
    dr.rounded_rectangle([x - 4, y - 4, x + w + 4, y + h + 36], radius=8, fill=PANEL, outline=CYAN, width=2)
    if p.exists():
        s = Image.open(p).convert("RGB").resize((w, h), Image.Resampling.LANCZOS)
        im.paste(s, (x, y))
    f_c = load_font("ShareTechMono-Regular.ttf", 17)
    dr.text((x + 8, y + h + 8), caption, fill=AMBER, font=f_c)


def build_pdf() -> None:
    pages: list[Image.Image] = []

    # --- PAGE 1: COVER & QUICK START ---
    p1, d1 = new_page(1, "PILOTEN-HANDBUCH & SCHNELLSTART")
    f_big = load_font("Orbitron-Variable.ttf", 58)
    f_sub = load_font("ChakraPetch-Bold.ttf", 26)
    d1.text((64, 128), "FREEPORT VECTOR", fill=CYAN, font=f_big)
    d1.text((66, 204), "2D/2.5D Retro-Sci-Fi Smuggling Sim, Wusel-Crew & Space-Sandbox  (v0.1.2)", fill=AMBER, font=f_sub)
    paste_shot(p1, d1, "v012_01_boarding_bridge.png", 64, 260, W - 128, 610, "Abb. 1: Physische Schleusenbrücke, offene Decks, Crew-Posten & Teleporter-Raster")
    draw_section(d1, 64, 932, W - 128, 355, "1. KARRIERESTART & UNIVERSUM-SEED", [
        "• Charakter-Generator: Wähle Spezies (Mensch, Vrix-Mini-Tüftler, Koloss, Solari, Synth, Keth),",
        "  Körperform (Typ A/B/C/D), Frisur, Farben, Skills & optional einen eigenen UNIVERSUM-SEED!",
        "• Seed-Galaxie: 'KESTREL-CLASSIC' startet im bekannten Randsektor; jeder andere Seed erzeugt",
        "  ein komplett neues Universum mit eigenen Sternensystemen, Planeten, Stationen & Namen!",
        "• Startschiff: Du beginnst mit der kompakten SS Zaunkönig-1, Co-Pilotin Kira & 1.200 Cr.",
        "• Speichern & Laden: [F5] Schnellspeichern, [F9] Schnellladen, 3 Slots unter [F1] -> SPIELSTÄNDE.",
        "TIPP: Drücke jederzeit [H] im Spiel für das interaktive MU/TH/UR-CRT-Terminal mit Live-Grafiken!",
    ], CYAN)
    draw_section(d1, 64, 1312, W - 128, 350, "2. TASTATUR- & MAUS-KURZÜBERSICHT", [
        "• F11 / Alt+Enter : Echtes Exklusives Vollbild umschalten (blendet Windows-Taskleiste aus!)",
        "• Mausrad         : Stufenloser Zoom: Deck <-> Holo-Dach <-> Flug <-> Sonnensystem <-> Galaxie",
        "• LMB (Linksklick): Konsolen, Türen, Fracht ziehen, Crew wählen, NPC-Schiffe im Flug anfunken",
        "• RMB (Rechtsklick): Squad bewegen / im Flug & in der Sonnensystem-Karte Autopilot setzen!",
        "• WASD / Gamepad  : Captain bewegen (Innenraum & über Schleusenbrücke!) / Schub & RCS (Flug)",
        "• SPACE (Flug)    : Bordgeschütze abfeuern!  |  [O] Tür/Schleuse verriegeln oder öffnen",
        "• E: Dock/Landen/Abkoppeln | F: Entern/Retten | B: Ausbau | M: Karte | L: Story | H: Handbuch",
    ], GREEN)
    pages.append(p1)

    # --- PAGE 2: DOCKING, STEALTH, NEBULAE & SPACE COMBAT ---
    p2, d2 = new_page(2, "FLUG, ANDOCKEN, NEBEL-TARNUNG & RAUMKAMPF")
    draw_section(d2, 64, 124, W - 128, 360, "3. MANUELLES ANDOCKEN, TRANSPONDER & POSITIONSLICHTER", [
        "• Annäherung (< 1150m an Station/Wrack) -> [E] öffnet das Ports-of-Call-Andock-HUD:",
        "  BRG (Winkel <= 15 Grad), VCRS (Quergeschwindigkeit, [R] RCS-Bremse!), VREL (<= 24 m/s).",
        "• Im grünen Fangfenster greifen die Mag-Clamps weich zu; weiche Landung bringt Sauber-Dock-Bonus!",
        "• [T] ruft eine Schlepper-Drohne gegen Gebühr; [X] aktiviert sofortiges Express-Docking.",
        "• TRANSPONDER AN  : Flügelspitzen blinken ROT (Backbord) & GRÜN (Steuerbord) + Heck WEISS.",
        "• TRANSPONDER AUS : Alle Blinklichter AUS (Silent Running)! Ohne Schub = Cold-Coast (35% Signatur).",
        "TIPP: Im Dock [B] für Ausbau/Drag&Drop & [Werft/Crew] für Triebwerke, Lackierung & Schiffe!",
    ], AMBER)
    draw_section(d2, 64, 510, W - 128, 345, "4. VERFOLGUNGSJAGDEN, NEBEL-VERSTECK & LEBENDIGER SEKTOR", [
        "• Wenn Zoll oder Piraten dich jagen (! VERFOLGUNG !), hast du zwei clevere Auswege:",
        "  (1) Volle Kraft abhängen (> 2000m Distanz) ODER (2) Transponder AUS & ab in einen IONEN-NEBEL!",
        "• Im Nebel mit Transponder AUS fällt deine Signatur auf 12%: Verfolger gehen in '? SUCHE IM NEBEL'",
        "  und brechen nach ~7 Sekunden die Verfolgung ab (-1 Fahndungsstern — genau wie im Versteck!).",
        "• Polizei vs. Piraten: CPC-Patrouillen jagen aktiv Kobal-Raider quer durch den Sektor —",
        "  beobachte das Radar: ziehen Patrouillen weg, hast du freie Bahn für Schmuggel & Bergung!",
    ], CYAN)
    draw_section(d2, 64, 880, W - 128, 320, "5. RAUMKAMPF, ENERGIESCHILDE & TRÜMMER-BERGUNG", [
        "• [LEERTASTE] feuert deine Zwillings-Plasmakanonen — Mündungsblitze & Treffer werfen",
        "  dynamisches Licht auf die 3D-Normal- & Specular-Maps aller Schiffe im Gefecht!",
        "• Dein Energieschild absorbiert erste Treffer mit Schockwelle und regeneriert nach 4,5s Ruhe.",
        "• Point-Defense-Turrets ([B] am Außen-Hardpoint) bekämpfen nahe Feinde automatisch.",
        "• Zerstörte Feinde werfen Trümmerteile & leuchtende Bergungskisten (+260 bis +480 Cr) ab.",
    ], (255, 78, 114))
    paste_shot(p2, d2, "v012_05_nyx_spire.png", 64, 1226, 540, 310, "Abb. 2: Nyx-Nebel, Stealth-Schleier & NACHTWACHE-Spire")
    paste_shot(p2, d2, "v012_04_valkyr_foundry.png", 636, 1226, 540, 310, "Abb. 3: Valkyr-Gürtel & ARGUS-9 Erzschmelze")
    pages.append(p2)

    # --- PAGE 3: BOARDING, CREW, LEISURE & OUTFITTING ---
    p3, d3 = new_page(3, "PHYSISCHES ENTERN, CREW-POSTEN & SCHIFFS-AUSBAU")
    draw_section(d3, 64, 124, W - 128, 405, "6. PHYSISCHE SCHLEUSENBRÜCKE, TÜREN & BEAMEN (PROGRESSION)", [
        "• Klicke im Flug auf NPC-Schiffe (oder [F] in Nähe) für Funk-Dialoge: Hallo, Handeln,",
        "  'DAS IST EIN ÜBERFALL!', Hilfe anbieten ODER 'SCHLEUSENBRÜCKE KOPPELN'!",
        "• An Bord laufen: Geh mit [WASD] direkt durch die offene Luftschleuse über die beleuchtete",
        "  Brücke aufs fremde Deck ODER klicke auf die Brücke / einen Raum im Zielschiff!",
        "• Türen verriegeln: Mit [O] oder Rechtsklick auf jede Tür/Schleuse sperrst du Räume ab.",
        "• Schweißen & Notstrom: Eingestürzte Schotts (X) mit Schweißbrenner öffnen (Vrix +65% Tempo!),",
        "  tote Energieverteiler (⚡) speisen Notstrom über die Brücke ein & schalten das Wrack-Licht an!",
        "• Beamen (Progression): Erst nach Einbau des Teleporter-Pads ([B], 4.200 Cr) oder auf der",
        "  SV Korsar-Mk.II — und nur wenn die feindlichen Schilde auf 0% sabotiert wurden!",
        "• Sicher Abkoppeln: Jederzeit über [E], [ESC], Button unten oder weites Rauszoomen!",
    ], GREEN)
    draw_section(d3, 64, 554, W - 128, 365, "7. FTL-CREW-POSTEN, SKURRILE SPEZIES & FREIZEITRÄUME", [
        "• Stations-Posten (links im Squad-Panel klicken): BRÜCKE (+18% Speed), REAKTOR (+22% Schub),",
        "  SENSOR (+30% Reichweite), SCHLEUSE (Enter-Team) oder FREI (autonome Decks-Runden & Freizeit!).",
        "• Skurrile Crew-Spezies: Vrix-Mini-Tüftler (0.68x winzig, Schweiß-Genie), Koloss-Schwerlaster",
        "  (1.34x Riese, hohe Traglast & Kampfkraft) und Solari-Holo-Navigator (3 Augen, Top-Sensoren).",
        "• Bunte Freizeiträume ([B] Ausbau & vorinstalliert auf größeren Schiffen): Retro-Spielkonsole",
        "  (Arcade), türkise Thermal-Badewanne (+HP), Chillout-Lounge & RGB-Mini-Disco-Boden!",
        "• Farbcodierter Drag-&-Drop-Ausbau [B] + Freie Hüllen-Lackierung (auch in der 3D-Landung!).",
    ], AMBER)
    paste_shot(p3, d3, "v012_02_npc_hail.png", 64, 944, 540, 310, "Abb. 4: Interaktiver NPC-Funk mit animierter Mimik")
    paste_shot(p3, d3, "v012_06_starmap_lively.png", 636, 944, 540, 310, "Abb. 5: Belebte Sonnensystem-Karte mit RMB-Autopilot")
    draw_section(d3, 64, 1306, W - 128, 340, "8. 3D-PLANETENLANDUNGEN, GEHEIMSEKTOREN & CREW-STORIES", [
        "• Planeten-Anflug: Fliege nah an einen Planeten & drücke [E] für die 3D-Anflug-, Überflug- &",
        "  Landeszene deines eigenen Schiffs (inkl. eigener Lackierung, Schäden, Anbauten & Doppler-Sound!).",
        "• Raumhafen-Bars: Bestelle Drinks, um verborgene Geheimsektoren wie das gigantische alte",
        "  Flotten-Schlachtfeld 'DAS EISEN-GRAB' oder 'SCHATTEN-ANKER' auf deiner Galaxie-Karte zu öffnen!",
        "• Dynamische Crew-Schicksale: Jeder aus einem Wrack gerettete Überlebende bringt eine versteckte",
        "  Vorgeschichte mit — triffst du später Bruder, Schwester oder Ex-Kapitän, erwartet dich entweder",
        "  ein Wiedersehen mit geheimen Koordinaten ODER ein Verrats-Duell im All / an Bord!",
    ], CYAN)
    pages.append(p3)

    # --- PAGE 4: STORY CODEX, SOUNDTRACK & SYSTEM REQUIREMENTS ---
    p4, d4 = new_page(4, "STORY-CODEX, FREEPORT FM & TECHNIK-HINWEISE")
    paste_shot(p4, d4, "v012_03_story_codex.png", 64, 126, W - 128, 600, "Abb. 6: 5-Kapitel-Hauptstory 'Das Kestrel-Vektor-Protokoll', Fraktions-Ruf & Lore-Codex [L]")
    draw_section(d4, 64, 780, W - 128, 320, "9. FREEPORT FM — 37 TRACKS & NEUKOMPONIERTE ORIGINAL-THEMES", [
        "• 11 brandneu arrangierte Original-Amiga-ProTracker-Themes (Vector Horizon, Solaris Drift,",
        "  Outer Rim Run, Ion Nebula, Customs Sweep, Transponder Off, Breach Protocol, Shield Overload,",
        "  Kobal Ambush, Kestrel Lounge, Neon Bar Nights) + 26 autorisierte Amiga-Demoszene-Klassiker.",
        "• Ruhiger Musik-Director mit 26s-Hysterese + sanfter Unterwasser-LFO-Filter in Nebeln.",
        "• 6 wechselbare Triebwerke mit eigenen MOD-Sample-Loops & 3D-Doppler-Überflug-Sound.",
        "• Alle 37 Track-Credits spoilerfrei in den End-Credits (auch über [F1] jederzeit abrufbar).",
    ], GREEN)
    draw_section(d4, 64, 1126, W - 128, 390, "10. INSTALLATION, LINUX / NIXOS & FEHLERBEHEBUNG", [
        "• Windows (x86_64): ZIP entpacken und 'FREEPORT_VECTOR_v0.1.2_windows_x86_64.exe' starten.",
        "  Keine Runtime nötig. Spielstände liegen unter %APPDATA%\\Godot\\app_userdata\\FREEPORT VECTOR\\saves.",
        "• Linux (x86_64): 'tar -xzf FREEPORT_VECTOR_v0.1.2_linux_x86_64.tar.gz' -> './FREEPORT_VECTOR_...'",
        "  Erfordert Vulkan-fähige GPU-Treiber (Mesa/NVIDIA). Unter NixOS 'hardware.graphics.enable = true'",
        "  und 'programs.nix-ld.enable = true' aktivieren.",
        "• Grafik & Retro-FX: Standardmäßig gestochen scharfes HD ('CLEAN'). Im [F1]-Menü lassen sich",
        "  AMIGA 500, CRT 80S und PIXEL 90S mit optionalem UI-Schutz jederzeit zuschalten.",
        "• Checksummen: Prüfe Integrität via 'Get-FileHash <archiv> -Algorithm SHA256' oder 'sha256sum -c'.",
    ], AMBER)
    pages.append(p4)

    OUT_DOCS.parent.mkdir(parents=True, exist_ok=True)
    OUT_REL.parent.mkdir(parents=True, exist_ok=True)
    pages[0].save(OUT_DOCS, "PDF", resolution=150.0, save_all=True, append_images=pages[1:])
    pages[0].save(OUT_REL, "PDF", resolution=150.0, save_all=True, append_images=pages[1:])
    print(f"[ManualPDF] Generated {OUT_DOCS.name} ({OUT_DOCS.stat().st_size / 1024:.1f} KB, {len(pages)} pages)")


if __name__ == "__main__":
    build_pdf()
