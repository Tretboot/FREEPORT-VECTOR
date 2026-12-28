class_name TutorialOverlay
extends PanelContainer
## Sleek, non-intrusive interactive Flight & Docking Tutorial card (top-right).
## Walks new captains smoothly through:
##   1. Deck & Crew Steuerung (WASD / Konsole klicken)
##   2. Werft, Crew & Triebwerke im Raumdock erkunden
##   3. Abdocken [E] & Rauszoomen (Mausrad -> Holo-Dach!)
##   4. Sektor-Flug (WASD / RMB Kurs zum Notruf oder Wrack)
##   5. Präzisions-Andocken (beleuchteter Korridor -> grüne Fangzone)
##   6. Crew retten / anheuern oder neues Triebwerk testen!
## Can be collapsed or skipped anytime without ever blocking controls.

const STEPS := [
	{"id": "deck", "title": "1. Deck & Crew", "hint": "Bewege deinen Captain mit [WASD] oder klicke eine blau leuchtende Konsole / Kiste an."},
	{"id": "dockyard", "title": "2. Werft & Triebwerke", "hint": "Im Dock: Öffne oben [☰ SCHIFFSVERWALTUNG], höre MOD-Triebwerke Probe oder sieh dir Crew-Angebote an."},
	{"id": "undock", "title": "3. Abdocken & Holo-Dach", "hint": "Drücke [E] zum Abdocken (oder gib Schub) und zoome mit dem MAUSRAD raus — beobachte das Holo-Dach!"},
	{"id": "flight", "title": "4. Flug & Notruf/Wrack", "hint": "Steuere im All mit [WASD] oder setze per [RMB] einen Autopilot-Kurs zu einem gelben SOS-Notruf oder WRACK: DRIFT-04."},
	{"id": "docking", "title": "5. Beleuchtetes Andocken", "hint": "Fliege nah an eine Station/Wrack und drücke [E]: Folge den leuchtenden Anflug-Lichtern in die grüne Fangzone (oder [T] Schlepper)."},
	{"id": "crew", "title": "6. Crew aufbauen", "hint": "Rette Überlebende an Notrufen/Wracks oder heuere neue Crew-Spezialisten an einer Station an!"},
]

var completed: Dictionary = {}
var _collapsed: bool = false
var _body: VBoxContainer
var _step_lbls: Dictionary = {}
var _toggle_btn: Button
var _hint_lbl: Label
var _progress_lbl: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0A1526", "#22E3FF", 1, 6, 0.92, "#22E3FF"))

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 5)
	add_child(root)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	root.add_child(head)

	var t := Label.new()
	t.text = "◈ PILOTEN-BRIEFING (TUTORIAL)"
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_header_label(t, 12, "#22E3FF")
	head.add_child(t)

	_progress_lbl = Label.new()
	UiThemeFactory.style_mono_label(_progress_lbl, 11, "#F2B134")
	head.add_child(_progress_lbl)

	_toggle_btn = Button.new()
	_toggle_btn.text = "▾"
	_toggle_btn.custom_minimum_size = Vector2(24, 20)
	UiThemeFactory.style_button(_toggle_btn, false, "#22E3FF")
	_toggle_btn.pressed.connect(func():
		_collapsed = not _collapsed
		_body.visible = not _collapsed
		_toggle_btn.text = "▸" if _collapsed else "▾"
	)
	head.add_child(_toggle_btn)

	var skip_b := Button.new()
	skip_b.text = "✕"
	skip_b.tooltip_text = "Tutorial ausblenden"
	skip_b.custom_minimum_size = Vector2(24, 20)
	UiThemeFactory.style_button(skip_b, false, "#E63956")
	skip_b.pressed.connect(func():
		GameState.tutorial_dismissed = true
		visible = false
	)
	head.add_child(skip_b)

	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 3)
	root.add_child(_body)

	for st in STEPS:
		var sid := str(st["id"])
		var l := Label.new()
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UiThemeFactory.style_mono_label(l, 11, "#9BB7D4")
		_body.add_child(l)
		_step_lbls[sid] = l

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color(0.13, 0.89, 1.0, 0.35)
	_body.add_child(sep)

	_hint_lbl = Label.new()
	_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiThemeFactory.style_mono_label(_hint_lbl, 11, "#EAF2FA")
	_body.add_child(_hint_lbl)

	_refresh()


func complete_step(step_id: String) -> void:
	if completed.has(step_id):
		return
	completed[step_id] = true
	EventBus.tutorial_step_completed.emit(step_id)
	_refresh()


func _refresh() -> void:
	var done_cnt := completed.size()
	_progress_lbl.text = "%d/%d" % [done_cnt, STEPS.size()]
	var active_hint := "Alle Grundsysteme gemeistert! Arbeite dich hoch bis zur FV Albatros-Mk.IV!"
	var found_active := false
	for st in STEPS:
		var sid := str(st["id"])
		var is_done := completed.has(sid)
		var l: Label = _step_lbls[sid]
		if is_done:
			l.text = "✓  " + str(st["title"])
			l.add_theme_color_override("font_color", Color("#3CE89E"))
		elif not found_active:
			found_active = true
			l.text = "▸  " + str(st["title"])
			l.add_theme_color_override("font_color", Color("#F2B134"))
			active_hint = str(st["hint"])
		else:
			l.text = "○  " + str(st["title"])
			l.add_theme_color_override("font_color", Color("#6A85A3"))
	_hint_lbl.text = active_hint
	if done_cnt >= STEPS.size():
		_hint_lbl.add_theme_color_override("font_color", Color("#3CE89E"))
