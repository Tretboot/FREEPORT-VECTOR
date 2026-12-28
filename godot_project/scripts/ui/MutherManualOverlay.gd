class_name MutherManualOverlay
extends Control
## In-Game Retro Green-Phosphor CRT Field Manual (`MU/TH/UR 6000`-inspired, v0.1.2)!
##
## Features crisp green-phosphor monospace terminal aesthetics (`#33FF88` on `#031209`),
## subtle scanline glass framing, blinking cursor, 7 interactive chapters, and LIVE
## animated vector wireframe diagrams explaining every core mechanic visually!

signal manual_closed()

const CRT_BG := Color("#031209")
const CRT_PANEL := Color("#061E10")
const CRT_GREEN := Color("#33FF88")
const CRT_DIM := Color("#1E884E")
const CRT_AMBER := Color("#FFB84D")
const CRT_RED := Color("#FF4D6A")

const CHAPTERS := [
	{
		"id": "zoom",
		"tab": "01 ZOOM & KURS",
		"title": "STUFENLOSER ZOOM & AUTOPILOT",
		"body": """MAUSRAD STEUERT 4 NAHTLOSE EBENEN:
  [1] INNENRAUM (2.8x - 1.38x)
      Dach offen — Crew steuern, Fracht ziehen, Konsolen klicken.
  [2] SEKTOR-FLUG (0.95x - 0.13x)
      Hülle geschlossen — WASD / Maus / Controller fliegen.
  [3] SONNENSYSTEM-KARTE (weiter rauszoomen oder [M])
      Stufenlos zoombar! RECHTSKLICK IRGENDWO setzt sofort
      den Autopilot-Kurs und dockt automatisch ab.
  [4] GALAXIE-KARTE (3x weiter rauszoomen)
      Hyperraumsprünge zwischen verbundenen Systemen &
      freigeschalteten Geheimsektoren (gestrichelte Gold-Linien).""",
	},
	{
		"id": "docking",
		"tab": "02 DOCK & STROBES",
		"title": "ANDOCKEN, TRANSPONDER & POSITIONSLICHTER",
		"body": """MANUELLES ANDOCKEN BEI STATIONEN (< 1150m -> [E]):
  • BRG  = Winkel zur Anflugachse (grün <= 15 Grad)
  • VCRS = Seitlicher Drift (mit [R] Zero-Overshoot-Bremse killen!)
  • VREL = Annäherungsgeschwindigkeit (grün <= 24 m/s)
  • [T]  = Schlepper-Drohne rufen  |  [X] = Express-Dock

TRANSPONDER & BLINKLICHTER:
  • TRANSPONDER AN  : Flügelspitzen blinken ROT (Backbord) &
                      GRÜN (Steuerbord) + Heck WEISS. Zoll lässt dich
                      in Ruhe passieren!
  • TRANSPONDER AUS : Alle Positionslichter AUS (Silent Running)!
                      Kein Schub = Cold-Coast (nur 35% Signatur).""",
	},
	{
		"id": "nebula",
		"tab": "03 NEBEL & FLUCHT",
		"title": "VERFOLGUNGSJAGDEN & NEBEL-TARNUNG",
		"body": """WENN DICH ZOLL ODER PIRATEN JAGEN (! VERFOLGUNG !):
  1. VOLLE KRAFT WEGFLIEGEN oder TRANSPONDER AUS schalten!
  2. TAUCHE IN EINEN LEUCHTENDEN IONEN-NEBEL EIN!
  3. Im Nebel mit Transponder AUS fällt deine Signatur auf 12%:
     Verfolger verlieren Sichtkontakt (? SUCHE IM NEBEL...) und
     brechen nach ~7 Sekunden die Jagd ab (-1 Fahndungsstern!).

LEBENDIGER SEKTOR-RADAR:
  • CPC-Patrouillen jagen aktiv Kobal-Piraten durch den Sektor!
  • Siehst du auf dem Radar ein Gefecht in eine Richtung abziehen,
    ist der gegenüberliegende Sektor kurzzeitig unbewacht —
    perfektes Zeitfenster für Schmuggel oder Bergung!""",
	},
	{
		"id": "boarding",
		"tab": "04 ENTERN & BEAM",
		"title": "SCHLEUSENBRÜCKE, TÜREN & TELEPORTER",
		"body": """PHYSISCHES ENTERN (WRACKS, NOTRUFE & NPC-SCHIFFE):
  • Klicke ein NPC-Schiff im Flug an (oder [F] in Nähe) ->
    Hallo / Handeln / Überfall / Hilfe / SCHLEUSENBRÜCKE KOPPELN!
  • LAUFEN: Geh mit [WASD] direkt durch die offene Luftschleuse
    über die Brücke ODER klicke auf die Brücke / das fremde Deck!
  • TÜREN VERRIEGELN: [O] nahe jeder Tür/Schleuse (oder Rechtsklick
    auf eine Tür) schließt/öffnet Schotts gegen Wachen & Zöllner.
  • SCHWEISSEN & NOTSTROM: Eingestürzte Schotts (X) mit Schweiß-
    brenner öffnen; tote Energieverteiler (⚡) speisen Notstrom ein!
  • ABKOPPELN: [E], [ESC], Button unten oder weit rauszoomen!
  • BEAMEN (PROGRESSION): Erst nach Kauf des Teleporter-Pads ([B],
    4.200 Cr) oder auf der SV Korsar-Mk.II — und nur bei 0% Schild!""",
	},
	{
		"id": "combat",
		"tab": "05 RAUMKAMPF",
		"title": "BORDWAFFEN, ENERGIESCHILDE & TRÜMMER",
		"body": """AKTIVER RAUMKAMPF IM SEKTOR-FLUG:
  • [LEERTASTE] (oder [SHIFT + LMB]): Zwillings-Plasmakanonen
    abfeuern! Mündungsblitze & Treffer werfen dynamisches Licht
    auf die Normal- & Specular-Maps aller Schiffe!
  • ENERGIESCHILDE: Dein Schild-Dom fängt erste Treffer mit
    sichtbarer Schockwelle ab und regeneriert nach 4,5s Pause.
  • POINT-DEFENSE-TURRET ([B] am Außen-Hardpoint): Feuert
    automatisch auf feindliche Schiffe in Reichweite.
  • TRÜMMER & BERGUNG: Zerstörte Feinde werfen glühende Wrack-
    platten & leuchtende Bergungskisten ab — zum Einsammeln
    einfach hindurchfliegen (+260 bis +480 Cr)!""",
	},
	{
		"id": "crew",
		"tab": "06 CREW & AUSBAU",
		"title": "CREW-POSTEN, FREIZEIT & DRAG-AND-DROP-BAU",
		"body": """FTL-SCHIFFSPOSTEN (IM LINKEN SQUAD-PANEL KLICKEN):
  • BRÜCKE   : +18% Max-Tempo    • REAKTOR : +22% Schub
  • SENSOR   : +30% Reichweite   • SCHLEUSE: Enter-Bereitschaft
  • FREI     : Crew patrouilliert, nutzt Spielkonsole, Thermal-
               Badewanne (+HP), Chillout-Lounge & Mini-Disco!

SPEZIES-VORTEILE:
  • Vrix (Mini-Tüftler, 0.68x): +65% Schweiß- & Reparaturtempo!
  • Koloss (Schwerlaster, 1.34x): Enorme Traglast & Enterkraft!
  • Solari (Holo-Navigator): Höhere Sensor- & Funk-Effizienz!

AUSBAU [B] & FREIE LACKIERUNG (IM RAUMDOCK):
  • Module per KLICK oder DRAG-&-DROP auf farbcodierte Slots
    ziehen! Freie Farbwahl im Werft-Menü erscheint auch in der
    3D-Planetenlandung!""",
	},
	{
		"id": "universe",
		"tab": "07 GALAXIE & SAVE",
		"title": "PROZEDURALES UNIVERSUM, STORY & SPEICHERN",
		"body": """JEDES NEUE SPIEL = EIGENES UNIVERSUM (GALAXIE-SEED):
  • Im Charakter-Generator wählst du 'KESTREL-CLASSIC' oder
    würfelst einen neuen Seed -> eigene Sternensysteme, Planeten,
    Stationen, Namen & verzweigte Sprungrouten!
  • GEHEIMSEKTOREN: Bestelle Drinks in Planeten-Bars & lausche
    Gerüchten, um verborgene Koordinaten freizuschalten — z. B.
    das riesige alte Flotten-Schlachtfeld 'DAS EISEN-GRAB'!
  • GERETTETE CREW-STORIES: Jeder Überlebende aus einem Wrack
    hat Verwandte oder Verräter in anderen Systemen — trefft ihr
    sie später, entscheidet sich Wiedersehen oder Duell!

SPEICHERN & LADEN:
  • [F5] SCHNELLSPEICHERN   • [F9] SCHNELLLADEN
  • [F1] -> SPIELSTÄNDE (3 Slots + Quicksave)  • [L] STORY/LORE""",
	},
]

var _chapter_idx: int = 0
var _anim_t: float = 0.0
var _tab_btns: Array[Button] = []
var _title_lbl: Label
var _body_lbl: Label
var _diagram_canvas: Control
var _scanline_overlay: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0, 0.03, 0.015, 0.88)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var frame := PanelContainer.new()
	frame.set_anchors_preset(Control.PRESET_CENTER)
	frame.offset_left = -540
	frame.offset_right = 540
	frame.offset_top = -315
	frame.offset_bottom = 315
	frame.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#031209", "#33FF88", 2, 10, 0.98, "#33FF88"))
	add_child(frame)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	frame.add_child(root)

	# Retro MU/TH/UR 6000 Header Bar
	var hdr := HBoxContainer.new()
	root.add_child(hdr)
	var htitle := UiThemeFactory.make_label("▓ MU/TH/UR 6000 // FREEPORT VECTOR PILOTEN-TERMINAL v0.1.2  [INTERFACE 2037]", 15, "#33FF88", true)
	htitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(htitle)

	var close_b := Button.new()
	close_b.text = "[ESC / H] TERMINAL BEENDEN"
	UiThemeFactory.style_button(close_b, true, "#33FF88")
	close_b.pressed.connect(close_manual)
	hdr.add_child(close_b)

	# Chapter Tabs Row
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 5)
	root.add_child(tabs)
	for i in range(CHAPTERS.size()):
		var b := Button.new()
		b.text = str(CHAPTERS[i]["tab"])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 10)
		var idx := i
		b.pressed.connect(func(): select_chapter(idx))
		tabs.add_child(b)
		_tab_btns.append(b)

	# Main Split: Left Green Phosphor Text | Right Live Animated Wireframe Diagram!
	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 12)
	root.add_child(mid)

	var txt_card := PanelContainer.new()
	txt_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#051A0E", "#1E884E", 1, 6, 0.96))
	mid.add_child(txt_card)

	var tvb := VBoxContainer.new()
	tvb.add_theme_constant_override("separation", 8)
	txt_card.add_child(tvb)
	_title_lbl = UiThemeFactory.make_label("", 15, "#33FF88", true)
	tvb.add_child(_title_lbl)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tvb.add_child(sc)
	_body_lbl = UiThemeFactory.make_label("", 12, "#8CFFB8")
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_body_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_body_lbl)

	var diag_card := PanelContainer.new()
	diag_card.custom_minimum_size = Vector2(400, 0)
	diag_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#020E07", "#33FF88", 1, 6, 0.98))
	mid.add_child(diag_card)
	_diagram_canvas = Control.new()
	_diagram_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_diagram_canvas.draw.connect(_draw_wireframe_diagram)
	diag_card.add_child(_diagram_canvas)

	# Subtle Green Phosphor CRT Scanlines Overlay
	_scanline_overlay = Control.new()
	_scanline_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scanline_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scanline_overlay.draw.connect(_draw_crt_scanlines)
	frame.add_child(_scanline_overlay)

	select_chapter(0)


func open_manual(chapter: int = -1) -> void:
	if chapter >= 0 and chapter < CHAPTERS.size():
		select_chapter(chapter)
	visible = true


func close_manual() -> void:
	visible = false
	manual_closed.emit()


func select_chapter(idx: int) -> void:
	_chapter_idx = clampi(idx, 0, CHAPTERS.size() - 1)
	var ch: Dictionary = CHAPTERS[_chapter_idx]
	_title_lbl.text = "> " + str(ch["title"]) + " _"
	_body_lbl.text = str(ch["body"])
	for i in range(_tab_btns.size()):
		UiThemeFactory.style_button(_tab_btns[i], i == _chapter_idx, "#33FF88" if i == _chapter_idx else "#1E884E")
	_diagram_canvas.queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_anim_t += delta
	_diagram_canvas.queue_redraw()


func _draw_crt_scanlines() -> void:
	var sz := _scanline_overlay.size
	var y := 0.0
	while y < sz.y:
		_scanline_overlay.draw_line(Vector2(0, y), Vector2(sz.x, y), Color(0.0, 0.0, 0.0, 0.18), 1.0)
		y += 3.0


func _draw_wireframe_diagram() -> void:
	var c := _diagram_canvas
	var sz := c.size
	var mid := sz * 0.5
	var mono := UiThemeFactory.get_mono_font()
	var cid := str(CHAPTERS[_chapter_idx]["id"])

	# Vector oscilloscope background grid
	var gcol := Color(0.10, 0.55, 0.30, 0.22)
	for gx in range(0, int(sz.x), 32):
		c.draw_line(Vector2(gx, 0), Vector2(gx, sz.y), gcol, 1.0)
	for gy in range(0, int(sz.y), 32):
		c.draw_line(Vector2(0, gy), Vector2(sz.x, gy), gcol, 1.0)
	c.draw_string(mono, Vector2(12, 22), "VEC-SCHEMATIC // CH-%02d" % (_chapter_idx + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, CRT_DIM)

	match cid:
		"zoom":
			var pulse := fmod(_anim_t * 0.45, 1.0)
			for i in range(4):
				var r := 36.0 + float(i) * 34.0
				var col := CRT_GREEN if int(pulse * 4.0) == i else CRT_DIM
				c.draw_arc(mid, r, 0.0, TAU, 36, col, 2.0 if int(pulse * 4.0) == i else 1.2)
			var labels := ["DECK", "FLUG", "SYSTEM", "GALAXIE"]
			for i in range(4):
				c.draw_string(mono, mid + Vector2(8, -28.0 - float(i) * 34.0), labels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, CRT_GREEN)
			# Animated RMB Autopilot vector
			var ap := mid + Vector2(95, 78)
			c.draw_dashed_line(mid, ap, CRT_AMBER, 1.8, 7.0)
			c.draw_arc(ap, 9.0 + sin(_anim_t * 5.0) * 3.0, 0.0, TAU, 16, CRT_AMBER, 1.8)
			c.draw_string(mono, ap + Vector2(-42, 22), "[RMB] AUTOPILOT", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, CRT_AMBER)

		"docking":
			var collar := Vector2(mid.x, 78.0)
			c.draw_rect(Rect2(collar.x - 90, 42, 180, 36), CRT_DIM, false, 2.0)
			c.draw_rect(Rect2(collar.x - 24, collar.y - 6, 48, 12), CRT_GREEN, false, 2.2)
			c.draw_dashed_line(collar, Vector2(mid.x, sz.y - 54), CRT_DIM, 1.6, 8.0)
			# Green Soft-Capture Window
			c.draw_rect(Rect2(mid.x - 32, collar.y + 18, 64, 52), Color(0.2, 1.0, 0.53, 0.14))
			c.draw_rect(Rect2(mid.x - 32, collar.y + 18, 64, 52), CRT_GREEN, false, 1.8)
			# Wireframe ship approaching + Red/Green wingtip strobes!
			var sy := lerpf(sz.y - 90.0, collar.y + 62.0, fmod(_anim_t * 0.32, 1.0))
			var sp := Vector2(mid.x, sy)
			var poly := PackedVector2Array([sp + Vector2(0, -26), sp + Vector2(28, 16), sp + Vector2(12, 24), sp + Vector2(-12, 24), sp + Vector2(-28, 16), sp + Vector2(0, -26)])
			c.draw_polyline(poly, CRT_GREEN, 2.0)
			var st_on := fmod(_anim_t, 1.2) < 0.35
			c.draw_circle(sp + Vector2(-28, 16), 5.0 if st_on else 2.5, CRT_RED)
			c.draw_circle(sp + Vector2(28, 16), 5.0 if st_on else 2.5, CRT_GREEN)
			c.draw_string(mono, Vector2(14, sz.y - 24), "BRG<=15° | VREL<=24 | STROBES=TRANSPONDER", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, CRT_GREEN)

		"nebula":
			# Swirling wireframe nebula rings + radar cone losing track!
			var neb_c := mid + Vector2(54, 10)
			for k in range(5):
				var nr := 38.0 + float(k) * 16.0
				c.draw_arc(neb_c + Vector2(sin(_anim_t + k) * 6, cos(_anim_t + k) * 5), nr, 0.0, TAU, 24, Color(0.2, 1.0, 0.55, 0.25 + 0.12 * (4 - k)), 1.4)
			# Player hidden inside nebula
			c.draw_polyline(PackedVector2Array([neb_c + Vector2(0, -10), neb_c + Vector2(12, 10), neb_c + Vector2(-12, 10), neb_c + Vector2(0, -10)]), CRT_GREEN, 2.0)
			c.draw_string(mono, neb_c + Vector2(-36, 30), "SIGNATUR: 12%", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, CRT_GREEN)
			# Searching Patrol Sweeping Cone
			var pat_p := Vector2(74, mid.y - 40)
			var sweep := sin(_anim_t * 1.4) * 0.65
			c.draw_circle(pat_p, 8.0, CRT_RED)
			c.draw_line(pat_p, pat_p + Vector2(115, 0).rotated(sweep - 0.32), CRT_RED, 1.5)
			c.draw_line(pat_p, pat_p + Vector2(115, 0).rotated(sweep + 0.32), CRT_RED, 1.5)
			c.draw_string(mono, pat_p + Vector2(-20, -18), "? SUCHE...", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, CRT_AMBER)

		"boarding":
			# Two coupled wireframes + elbow bridge + blinking beam target!
			var rA := Rect2(26, mid.y - 54, 128, 86)
			var rB := Rect2(sz.x - 160, mid.y - 38, 134, 96)
			c.draw_rect(rA, CRT_GREEN, false, 2.0)
			c.draw_rect(rB, CRT_AMBER, false, 2.0)
			c.draw_string(mono, rA.position + Vector2(8, 18), "DEIN SCHIFF", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, CRT_GREEN)
			c.draw_string(mono, rB.position + Vector2(8, 18), "ZIEL-DECK", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, CRT_AMBER)
			# Elbow Bridge
			var p0 := Vector2(rA.position.x + 88, rA.end.y)
			var p1 := Vector2(rA.position.x + 88, rA.end.y + 24)
			var p2 := Vector2(rB.position.x, rA.end.y + 24)
			c.draw_line(p0, p1, CRT_GREEN, 5.0)
			c.draw_line(p1, p2, CRT_GREEN, 5.0)
			var walker := p1.lerp(p2, fmod(_anim_t * 0.45, 1.0))
			c.draw_circle(walker, 5.5, Color("#FFFFFF"))
			# Jammed door X & Teleporter Ring
			var jpos := rB.position + Vector2(56, 52)
			c.draw_line(jpos + Vector2(-8, -8), jpos + Vector2(8, 8), CRT_RED, 2.2)
			c.draw_line(jpos + Vector2(8, -8), jpos + Vector2(-8, 8), CRT_RED, 2.2)
			var tpos := rB.position + Vector2(102, 54)
			c.draw_arc(tpos, 14.0 + sin(_anim_t * 6.0) * 3.0, 0.0, TAU, 18, Color("#22E3FF"), 1.8)
			c.draw_string(mono, Vector2(16, sz.y - 24), "SCHLEUSE [WASD/KLICK]  |  SCHOTT [O]  |  BEAM (0% SCHILD)", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, CRT_GREEN)

		"combat":
			var pA := Vector2(96, mid.y)
			var pB := Vector2(sz.x - 94, mid.y - 16)
			# Player Ship + Rippling Shield Dome
			c.draw_arc(pA, 42.0, 0.0, TAU, 28, Color("#22E3FF"), 1.8)
			c.draw_polyline(PackedVector2Array([pA + Vector2(22, 0), pA + Vector2(-16, -15), pA + Vector2(-16, 15), pA + Vector2(22, 0)]), CRT_GREEN, 2.0)
			# Enemy Ship + Laser Bolts + Debris
			c.draw_polyline(PackedVector2Array([pB + Vector2(-22, 0), pB + Vector2(16, -15), pB + Vector2(16, 15), pB + Vector2(-22, 0)]), CRT_RED, 2.0)
			var bx := lerpf(pA.x + 24.0, pB.x - 24.0, fmod(_anim_t * 1.3, 1.0))
			c.draw_line(Vector2(bx, pA.y - 7), Vector2(bx + 24, pA.y - 7), Color("#22E3FF"), 2.4)
			c.draw_line(Vector2(bx, pA.y + 7), Vector2(bx + 24, pA.y + 7), Color("#22E3FF"), 2.4)
			for di in range(5):
				var da := float(di) * 1.2 + _anim_t * 2.0
				var dp := pB + Vector2(cos(da) * 36.0, sin(da) * 28.0)
				c.draw_rect(Rect2(dp - Vector2(3, 3), Vector2(6, 6)), CRT_AMBER, false, 1.4)
			c.draw_string(mono, Vector2(16, sz.y - 24), "[SPACE] FEUERN  |  SCHILD-DOM  |  TRÜMMER BERGEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, CRT_GREEN)

		"crew":
			var nodes := [
				[Vector2(mid.x - 95, mid.y - 55), "BRÜCKE +18%"],
				[Vector2(mid.x + 65, mid.y - 55), "REAKTOR +22%"],
				[Vector2(mid.x - 95, mid.y + 45), "SENSOR +30%"],
				[Vector2(mid.x + 65, mid.y + 45), "ARCADE/DISCO"],
			]
			for nd in nodes:
				var np: Vector2 = nd[0]
				c.draw_rect(Rect2(np - Vector2(46, 20), Vector2(92, 40)), CRT_GREEN, false, 1.8)
				c.draw_string(mono, np + Vector2(-40, 4), str(nd[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, CRT_GREEN)
			c.draw_line(Vector2(mid.x - 49, mid.y - 55), Vector2(mid.x + 19, mid.y - 55), CRT_DIM, 1.5)
			c.draw_line(Vector2(mid.x - 95, mid.y - 35), Vector2(mid.x - 95, mid.y + 25), CRT_DIM, 1.5)
			c.draw_line(Vector2(mid.x + 65, mid.y - 35), Vector2(mid.x + 65, mid.y + 25), CRT_DIM, 1.5)
			c.draw_string(mono, Vector2(16, sz.y - 24), "VRIX (0.68x)  •  MENSCH (1.0x)  •  KOLOSS (1.34x)", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, CRT_AMBER)

		_:
			# Galaxy Poisson-Disc / Gabriel Graph + Secret Sector dashed line!
			var pts := [
				Vector2(76, 110), Vector2(170, 90), Vector2(265, 130),
				Vector2(115, 210), Vector2(215, 225), Vector2(315, 200),
			]
			for edge in [[0,1],[1,2],[0,3],[1,3],[1,4],[2,4],[4,5]]:
				c.draw_line(pts[edge[0]], pts[edge[1]], CRT_DIM, 1.6)
			var sec_p := Vector2(325, 86)
			c.draw_dashed_line(pts[2], sec_p, CRT_AMBER, 2.0, 6.0)
			for pt in pts:
				c.draw_circle(pt, 6.0, CRT_GREEN)
			c.draw_arc(sec_p, 11.0 + sin(_anim_t * 5.0) * 3.0, 0.0, TAU, 18, CRT_AMBER, 2.0)
			c.draw_string(mono, sec_p + Vector2(-78, -16), "✦ GEHEIMSEKTOR", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, CRT_AMBER)
			c.draw_string(mono, Vector2(16, sz.y - 24), "SEED-GALAXIE  |  [F5] SAVE  |  [F9] LOAD", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, CRT_GREEN)
