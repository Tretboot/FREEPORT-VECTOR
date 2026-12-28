class_name StarMapOverlay
extends Control
## Graduated Multi-Scale Star Map (v0.1.2):
##   - MODE_SOLAR  (Zoom-out Level 1): Smooth CONTINUOUS zoom (`2.0x` close orbital detail
##     down to `0.55x` wide outer-rim overview!) + 3-step Zoom-Gate before switching to Galaxy
##     so you NEVER accidentally jump straight into Galaxy Map!
##   - RIGHT-CLICK AUTOPILOT: Right-click ANY contact OR ANY open space coordinate on the Solar
##     Map to immediately plot/update your Ship's Autopilot course with live ETA & vector line!
##   - MODE_GALAXY (Zoom-out Level 2): Interstellar Hyperspace Star Chart across all 4 Star
##     Systems (`data/star_systems.json`) with Jump Lanes, Fuel Costs, Faction Control,
##     Story Chapter Markers, Active Quest Badges & animated Hyperspace Warp Cutscene!

signal autopilot_requested(world_pos: Vector2, label: String)
signal hyperspace_jump_requested(target_system_id: String, fuel_cost: int)
signal planet_landing_requested(loc_id: String)
signal map_closed(return_zoom: float)

const MODE_SOLAR := "SOLAR"
const MODE_GALAXY := "GALAXY"

var mode: String = MODE_SOLAR
var current_system_id: String = "kestrel_rand"
var system_contacts: Array = []
var system_nebulae: Array = []
var distress_events: Array = []
var ship_world_pos: Vector2 = Vector2.ZERO
var ship_world_rot: float = 0.0
var ship_autopilot_active: bool = false
var ship_autopilot_target: Vector2 = Vector2.ZERO

# Graduated continuous Solar Map zoom (prevents snapping directly into Galaxy Map!)
var _solar_zoom: float = 1.15
var _solar_target_zoom: float = 1.15
var _zoom_out_gate: int = 0
var _zoom_in_gate: int = 0

var _selected_id: String = ""
var _selected_kind: String = ""   # "contact" | "distress" | "system"
var _map_canvas: Control
var _tab_solar_btn: Button
var _tab_galaxy_btn: Button
var _title_lbl: Label
var _sub_lbl: Label
var _info_title_lbl: Label
var _info_body_lbl: Label
var _action_primary_btn: Button
var _action_secondary_btn: Button
var _anim_t: float = 0.0
var _open_anim: float = 1.0
var _bg_stars: Array = []
var _planet_tex_cache: Dictionary = {}

# Hyperspace Warp Cutscene state
var _warp_active: bool = false
var _warp_t: float = 0.0
var _warp_target_id: String = ""
var _warp_target_name: String = ""
var _warp_fuel_cost: int = 0
var _warp_emitted: bool = false
var _warp_overlay: Control
var _warp_stars: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()
	_init_warp_stars()


func _init_warp_stars() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 884422
	_warp_stars.clear()
	for _i in range(130):
		_warp_stars.append({
			"ang": rng.randf_range(0.0, TAU),
			"dist": rng.randf_range(0.04, 0.95),
			"spd": rng.randf_range(0.75, 1.9),
			"col": [Color("#FFFFFF"), Color("#22E3FF"), Color("#A8EEFF"), Color("#F2B134")][rng.randi_range(0, 3)],
		})
	_bg_stars.clear()
	for _j in range(240):
		_bg_stars.append({
			"nx": rng.randf_range(0.0, 1.0),
			"ny": rng.randf_range(0.0, 1.0),
			"r": rng.randf_range(0.8, 2.3),
			"ph": rng.randf_range(0.0, TAU),
			"col": [Color("#CFE6FF"), Color("#7CC4FF"), Color("#FFE4B0"), Color("#E6C8FF")][rng.randi_range(0, 3)],
		})
	for pk in ["planet_vespera_iv", "planet_ferrum_prime", "planet_sable_ix", "planet_aurelia_iii"]:
		var pt := PortraitRenderer.load_tex("res://assets/sprites/sector/%s.png" % pk)
		if pt != null:
			_planet_tex_cache[pk] = pt


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.015, 0.032, 0.072, 1.0)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	_map_canvas = Control.new()
	_map_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_map_canvas.draw.connect(_draw_map_canvas)
	_map_canvas.gui_input.connect(_on_canvas_gui_input)
	add_child(_map_canvas)

	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 18
	top.offset_top = 14
	top.offset_right = -18
	top.offset_bottom = 68
	top.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#091426", "#22E3FF", 1, 6, 0.94, "#22E3FF"))
	add_child(top)

	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 12)
	top.add_child(th)

	var tbox := VBoxContainer.new()
	tbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(tbox)
	_title_lbl = UiThemeFactory.make_label("SONNENSYSTEM-KARTE", 16, "#22E3FF", true)
	_sub_lbl = UiThemeFactory.make_label("Rechtsklick = Autopilot-Kurs setzen  |  Mausrad = Stufenlos Zoomen (Flug ↔ System ↔ Galaxie)", 11, "#8CA7C4")
	tbox.add_child(_title_lbl)
	tbox.add_child(_sub_lbl)

	_tab_solar_btn = Button.new()
	_tab_solar_btn.text = "SONNENSYSTEM"
	_tab_solar_btn.custom_minimum_size = Vector2(146, 36)
	_tab_solar_btn.pressed.connect(func(): set_mode(MODE_SOLAR))
	th.add_child(_tab_solar_btn)

	_tab_galaxy_btn = Button.new()
	_tab_galaxy_btn.text = "GALAXIE / HYPERRAUM"
	_tab_galaxy_btn.custom_minimum_size = Vector2(182, 36)
	_tab_galaxy_btn.pressed.connect(func(): set_mode(MODE_GALAXY))
	th.add_child(_tab_galaxy_btn)

	var close_btn := Button.new()
	close_btn.text = "ZURÜCK ZUM SCHIFF [M]"
	close_btn.custom_minimum_size = Vector2(182, 36)
	UiThemeFactory.style_button(close_btn, false, "#F2B134")
	close_btn.pressed.connect(func(): close_map(0.24))
	th.add_child(close_btn)

	var info := PanelContainer.new()
	info.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	info.offset_left = -388
	info.offset_top = 84
	info.offset_right = -18
	info.offset_bottom = 528
	info.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#091426", "#2C4B72", 1, 7, 0.94, "#22E3FF"))
	add_child(info)

	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 10)
	info.add_child(iv)

	_info_title_lbl = UiThemeFactory.make_label("ZIEL AUSWÄHLEN", 15, "#22E3FF", true)
	_info_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	iv.add_child(_info_title_lbl)

	_info_body_lbl = UiThemeFactory.make_label("Linksklick = Infos  •  Rechtsklick = Autopilot direkt dorthin!", 12, "#DCE6F0")
	_info_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_info_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	iv.add_child(_info_body_lbl)

	_action_primary_btn = Button.new()
	_action_primary_btn.text = "KURS SETZEN"
	_action_primary_btn.custom_minimum_size = Vector2(0, 40)
	_action_primary_btn.visible = false
	UiThemeFactory.style_button(_action_primary_btn, true, "#22E3FF")
	_action_primary_btn.pressed.connect(_on_primary_action)
	iv.add_child(_action_primary_btn)

	_action_secondary_btn = Button.new()
	_action_secondary_btn.text = "LANDEN"
	_action_secondary_btn.custom_minimum_size = Vector2(0, 36)
	_action_secondary_btn.visible = false
	UiThemeFactory.style_button(_action_secondary_btn, true, "#3CE89E")
	_action_secondary_btn.pressed.connect(_on_secondary_action)
	iv.add_child(_action_secondary_btn)

	_warp_overlay = Control.new()
	_warp_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_warp_overlay.visible = false
	_warp_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_warp_overlay.draw.connect(_draw_warp_cutscene)
	add_child(_warp_overlay)


func open_map(p_mode: String, p_sys_id: String, p_contacts: Array, p_distress: Array, p_ship_pos: Vector2, p_ship_rot: float, p_ap_active: bool, p_ap_target: Vector2, p_nebulae: Array = []) -> void:
	current_system_id = p_sys_id
	system_contacts = p_contacts
	system_nebulae = p_nebulae
	distress_events = p_distress
	ship_world_pos = p_ship_pos
	ship_world_rot = p_ship_rot
	ship_autopilot_active = p_ap_active
	ship_autopilot_target = p_ap_target
	_open_anim = 0.0
	_solar_zoom = 1.45 if p_mode == MODE_SOLAR else 0.72
	_solar_target_zoom = 1.15
	_zoom_out_gate = 0
	_zoom_in_gate = 0
	visible = true
	set_mode(p_mode)


func sync_live_state(p_ship_pos: Vector2, p_ship_rot: float, p_ap_active: bool, p_ap_target: Vector2) -> void:
	ship_world_pos = p_ship_pos
	ship_world_rot = p_ship_rot
	ship_autopilot_active = p_ap_active
	ship_autopilot_target = p_ap_target


func set_mode(p_mode: String) -> void:
	mode = MODE_GALAXY if p_mode == MODE_GALAXY else MODE_SOLAR
	_zoom_out_gate = 0
	_zoom_in_gate = 0
	UiThemeFactory.style_button(_tab_solar_btn, mode == MODE_SOLAR, "#22E3FF")
	UiThemeFactory.style_button(_tab_galaxy_btn, mode == MODE_GALAXY, "#F2B134")
	var sys := GameState.get_system_by_id(current_system_id)
	var sname := str(sys.get("name", current_system_id.to_upper()))
	if mode == MODE_SOLAR:
		_title_lbl.text = "SONNENSYSTEM-KARTE  //  %s" % sname
		_sub_lbl.text = "Rechtsklick = Autopilot setzen!  •  Linksklick = Details  •  Mausrad = Stufenlos Zoomen (Flug ↔ System ↔ Galaxie)"
		_selected_id = ""
		_selected_kind = ""
		_refresh_default_solar_info(sys)
	else:
		var hidden_rem := GameState.get_galaxy_systems().size() - GameState.get_visible_galaxy_systems().size()
		_title_lbl.text = "GALAXIE-STERNENKARTE  //  SEED: %s" % GameState.galaxy_seed
		_sub_lbl.text = "Klicke ein verbundenes System für Hyperraumsprung  •  Geheimsektoren unentdeckt: %d (über Bar-Gerüchte!)" % maxi(0, hidden_rem)
		_selected_id = current_system_id
		_selected_kind = "system"
		_refresh_galaxy_info(current_system_id)
	_map_canvas.queue_redraw()


func close_map(return_zoom: float = 0.22) -> void:
	if _warp_active:
		return
	visible = false
	map_closed.emit(return_zoom)


func _process(delta: float) -> void:
	if not visible:
		return
	_anim_t += delta
	if _open_anim < 1.0:
		_open_anim = minf(1.0, _open_anim + delta * 4.2)
	_solar_zoom = lerpf(_solar_zoom, _solar_target_zoom, clampf(delta * 9.0, 0.0, 1.0))
	if _warp_active:
		_warp_t += delta
		if _warp_t >= 1.35 and not _warp_emitted:
			_warp_emitted = true
			hyperspace_jump_requested.emit(_warp_target_id, _warp_fuel_cost)
		if _warp_t >= 2.25:
			_warp_active = false
			_warp_overlay.visible = false
			visible = false
			map_closed.emit(0.28)
			return
		_warp_overlay.queue_redraw()
		return
	_map_canvas.queue_redraw()


func _on_canvas_gui_input(event: InputEvent) -> void:
	if _warp_active:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_out_gate = 0
			if mode == MODE_GALAXY:
				_zoom_in_gate += 1
				if _zoom_in_gate >= 2:
					_solar_target_zoom = 0.68
					set_mode(MODE_SOLAR)
			else:
				if _solar_target_zoom < 1.95:
					_solar_target_zoom = minf(2.0, _solar_target_zoom * 1.20)
					_zoom_in_gate = 0
				else:
					_zoom_in_gate += 1
					if _zoom_in_gate >= 2:
						close_map(0.16)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_in_gate = 0
			if mode == MODE_SOLAR:
				if _solar_target_zoom > 0.62:
					_solar_target_zoom = maxf(0.58, _solar_target_zoom / 1.20)
					_zoom_out_gate = 0
				else:
					# Deliberate 3-tick Zoom-Gate so user NEVER snaps accidentally straight to Galaxy!
					_zoom_out_gate += 1
					if _zoom_out_gate >= 3:
						set_mode(MODE_GALAXY)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_handle_map_click(event.position)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_handle_map_right_click(event.position)
			accept_event()


func _solar_scale_and_center() -> Dictionary:
	var vp := _map_canvas.size
	var map_center := Vector2((vp.x - 390.0) * 0.5, vp.y * 0.5 + 24.0)
	var zoom_ease := lerpf(1.18, 1.0, 1.0 - pow(1.0 - _open_anim, 3.0))
	var scale_f := (minf(vp.x - 450.0, vp.y - 155.0) / 17200.0) * _solar_zoom * zoom_ease
	return {"center": map_center, "scale": maxf(0.005, scale_f)}


func _solar_world_to_screen(wpos: Vector2) -> Vector2:
	var sc := _solar_scale_and_center()
	return (sc["center"] as Vector2) + wpos * float(sc["scale"])


func _solar_screen_to_world(spos: Vector2) -> Vector2:
	var sc := _solar_scale_and_center()
	return (spos - (sc["center"] as Vector2)) / float(sc["scale"])


func _galaxy_norm_to_screen(norm_pos: Vector2) -> Vector2:
	var vp := _map_canvas.size
	var map_w := maxf(400.0, vp.x - 440.0)
	var map_h := maxf(320.0, vp.y - 170.0)
	return Vector2(46.0 + norm_pos.x * map_w, 100.0 + norm_pos.y * map_h)


## Right-Click Autopilot directly on the Solar System Map!
func _handle_map_right_click(pos: Vector2) -> void:
	if mode != MODE_SOLAR:
		return
	var target_world := _solar_screen_to_world(pos)
	var target_label := "SEKTOR-KOORDINATE (%.0f, %.0f)" % [target_world.x, target_world.y]

	# Snap cleanly if right-clicking near any planet, station, wreck, NPC ship or distress signal!
	for ct in system_contacts:
		var sp := _solar_world_to_screen(ct["pos"])
		var hit_r := 38.0 if str(ct.get("type", "")) == "planet" else 28.0
		if sp.distance_to(pos) <= hit_r:
			target_world = ct["pos"]
			target_label = str(ct.get("name", "ZIEL"))
			_selected_id = str(ct.get("location_id", target_label))
			_selected_kind = "contact"
			_refresh_contact_info(ct)
			break
	for ev in distress_events:
		var esp := _solar_world_to_screen(ev["pos"])
		if esp.distance_to(pos) <= 26.0:
			target_world = ev["pos"]
			target_label = str(ev.get("name", "SOS-NOTRUF"))
			_selected_id = str(ev.get("id", ""))
			_selected_kind = "distress"
			_refresh_distress_info(ev)
			break

	ship_autopilot_active = true
	ship_autopilot_target = target_world
	autopilot_requested.emit(target_world, target_label)
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "radar_ping", 1.18, -7.0)
	_info_title_lbl.text = "✈ AUTOPILOT AKTIV: " + target_label
	_map_canvas.queue_redraw()


func _handle_map_click(pos: Vector2) -> void:
	if mode == MODE_SOLAR:
		for ct in system_contacts:
			var sp := _solar_world_to_screen(ct["pos"])
			var hit_r := 36.0 if str(ct.get("type", "")) == "planet" else 24.0
			if sp.distance_to(pos) <= hit_r:
				_selected_id = str(ct.get("location_id", ct.get("name", "")))
				_selected_kind = "contact"
				_refresh_contact_info(ct)
				_map_canvas.queue_redraw()
				return
		for ev in distress_events:
			var sp2 := _solar_world_to_screen(ev["pos"])
			if sp2.distance_to(pos) <= 24.0:
				_selected_id = str(ev.get("id", ""))
				_selected_kind = "distress"
				_refresh_distress_info(ev)
				_map_canvas.queue_redraw()
				return
	else:
		for sys in GameState.get_visible_galaxy_systems():
			var gp_arr: Array = sys.get("galaxy_pos", [0.5, 0.5])
			var sp3 := _galaxy_norm_to_screen(Vector2(float(gp_arr[0]), float(gp_arr[1])))
			if sp3.distance_to(pos) <= 44.0:
				_selected_id = str(sys.get("id", ""))
				_selected_kind = "system"
				_refresh_galaxy_info(_selected_id)
				_map_canvas.queue_redraw()
				return


func _refresh_default_solar_info(sys: Dictionary) -> void:
	_info_title_lbl.text = "%s — %s" % [str(sys.get("name", "")), str(sys.get("subtitle", ""))]
	var npc_cnt := 0
	for ct in system_contacts:
		if str(ct.get("type", "")) in ["npc_ship", "patrol"]:
			npc_cnt += 1
	var lines: Array[String] = [
		"Stern: %s" % str(sys.get("star_name", "?")),
		"Kontrolle: %s  |  Aktive Schiffe: %d" % [str(sys.get("faction_control", "?")), npc_cnt],
		"",
		str(sys.get("description", "")),
		"",
		"Aktive Aufträge: %d  |  Credits: %d Cr" % [GameState.active_quests.size(), GameState.credits],
		"",
		"TIPP: Rechtsklick IRGENDWO auf der Karte setzt direkt deinen Autopilot-Kurs! Mausrad zoomt stufenlos durch das gesamte System.",
	]
	_info_body_lbl.text = "\n".join(lines)
	_action_primary_btn.visible = true
	_action_primary_btn.text = "WEITER RAUSZOOMEN → GALAXIE-KARTE"
	UiThemeFactory.style_button(_action_primary_btn, true, "#F2B134")
	_action_secondary_btn.visible = false


func _refresh_contact_info(ct: Dictionary) -> void:
	var cname := str(ct.get("name", "?"))
	var dist := ship_world_pos.distance_to(ct["pos"])
	var ctype := str(ct.get("type", "station"))
	var loc_id := str(ct.get("location_id", ""))
	_info_title_lbl.text = cname
	var desc := "Sektor-Kontakt. Rechtsklick setzt direkt den Autopilot!"
	var bar_line := ""
	var sys := GameState.get_system_by_id(current_system_id)
	var p_bar: Dictionary = sys.get("planet_bar", {})
	if not loc_id.is_empty():
		var loc := DataRegistry.get_by_id("locations", loc_id)
		if loc.is_empty():
			for sl in sys.get("locations", []):
				if str(sl.get("id", "")) == loc_id:
					loc = sl
					break
		desc = str(loc.get("description", desc))
		if bool(loc.get("landable", false)):
			bar_line = "\nRaumhafen: %s\nBar / Treffpunkt: %s" % [str(loc.get("starport_name", "?")), str(loc.get("bar_name", str(p_bar.get("bar_name", "Raumhafen-Bar"))))]
	elif ctype == "npc_ship":
		desc = "Aktives Raumschiff im Sektor! Fliege nahe heran & klicke es an (oder drücke [F]/[H]) für Funk-Dialog, Handel, Überfall oder physisches Entern!"

	var q_hint := _quest_hint_for_location(loc_id)
	_info_body_lbl.text = "Typ: %s\nDistanz: %.0f m%s\n\n%s%s" % [ctype.to_upper(), dist, bar_line, desc, q_hint]
	_action_primary_btn.visible = true
	_action_primary_btn.text = "AUTOPILOT-KURS SETZEN [ODER RMB]"
	UiThemeFactory.style_button(_action_primary_btn, true, "#22E3FF")
	if ctype == "planet":
		_action_secondary_btn.visible = true
		_action_secondary_btn.text = "ANFLUG & AUF PLANET LANDEN"
		UiThemeFactory.style_button(_action_secondary_btn, true, "#3CE89E")
	else:
		_action_secondary_btn.visible = false


func _refresh_distress_info(ev: Dictionary) -> void:
	var dist := ship_world_pos.distance_to(ev["pos"])
	_info_title_lbl.text = str(ev.get("name", "SOS-NOTRUF"))
	var status := "BEREITS GERETTET" if bool(ev.get("rescued", false)) else "AKTIVER NOTRUF (Belohnung: %d Cr + Physische Bergung!)" % int(ev.get("reward_credits", 850))
	_info_body_lbl.text = "Distanz: %.0f m\nStatus: %s\n\nFliege nahe heran und drücke [F] um die Schleusenbrücke zu koppeln & an Bord zu gehen!" % [dist, status]
	_action_primary_btn.visible = true
	_action_primary_btn.text = "AUTOPILOT ZUM NOTRUF"
	UiThemeFactory.style_button(_action_primary_btn, true, "#F2B134")
	_action_secondary_btn.visible = false


func _refresh_galaxy_info(sys_id: String) -> void:
	var sys := GameState.get_system_by_id(sys_id)
	if sys.is_empty():
		return
	var cur := GameState.get_system_by_id(current_system_id)
	var links: Array = cur.get("jump_links", [])
	var is_here := (sys_id == current_system_id)
	var reachable := (sys_id in links)
	var cost := int(sys.get("fuel_cost_credits", 150))
	var p_bar: Dictionary = sys.get("planet_bar", {})
	var q_list: Array = sys.get("quests", [])
	var q_active := _quest_hint_for_system(sys_id)

	_info_title_lbl.text = "%s%s" % [str(sys.get("name", "")), "  [AKTUELL]" if is_here else ""]
	_info_body_lbl.text = "%s\nKontrolle: %s  |  Gefahr: %d%%\nStern: %s\nLandbarer Planet: %s (%s)\nLokale Aufträge: %d  |  Sprung-Treibstoff: %d Cr\n\n%s%s" % [
		str(sys.get("subtitle", "")),
		str(sys.get("faction_control", "")),
		int(round(float(sys.get("danger_level", 0.3)) * 100.0)),
		str(sys.get("star_name", "")),
		str(p_bar.get("planet_name", "-")),
		str(p_bar.get("bar_name", "-")),
		q_list.size(),
		cost,
		str(sys.get("description", "")),
		q_active,
	]
	if is_here:
		_action_primary_btn.visible = true
		_action_primary_btn.text = "IN SONNENSYSTEM-KARTE ZOOMEN"
		UiThemeFactory.style_button(_action_primary_btn, true, "#22E3FF")
		_action_secondary_btn.visible = false
	elif reachable:
		_action_primary_btn.visible = true
		_action_primary_btn.text = "⚡ HYPERRAUM-SPRUNG (-%d Cr)" % cost
		var can_pay := GameState.credits >= cost
		_action_primary_btn.disabled = not can_pay
		UiThemeFactory.style_button(_action_primary_btn, can_pay, "#3CE89E" if can_pay else "#E63956")
		_action_secondary_btn.visible = false
	else:
		_action_primary_btn.visible = true
		_action_primary_btn.text = "KEINE DIREKTE SPRUNGROUTE (ERST ZWISCHEN-SYSTEM)"
		_action_primary_btn.disabled = true
		UiThemeFactory.style_button(_action_primary_btn, false, "#8CA7C4")
		_action_secondary_btn.visible = false


func _quest_hint_for_location(loc_id: String) -> String:
	for q in GameState.active_quests:
		if str(q.get("target_location", "")) == loc_id:
			return "\n\n★ AKTIVES AUFTRAGSZIEL: %s (+%d Cr)" % [str(q.get("title", "")), int(q.get("reward_credits", 0))]
	return ""


func _quest_hint_for_system(sys_id: String) -> String:
	var hits: Array[String] = []
	for q in GameState.active_quests:
		if str(q.get("target_system", "")) == sys_id:
			hits.append("★ %s (+%d Cr)" % [str(q.get("title", "")), int(q.get("reward_credits", 0))])
	var st_ch := DataRegistry.get_by_id("story_lore", "chapter_%d" % GameState.story_stage)
	if str(st_ch.get("system_id", "")) == sys_id:
		hits.append("◈ HAUPTSTORY: %s" % str(st_ch.get("title", "")))
	if hits.is_empty():
		return ""
	return "\n\nAKTIVE ZIELE HIER:\n" + "\n".join(hits)


func _on_primary_action() -> void:
	if mode == MODE_SOLAR:
		if _selected_kind == "contact":
			for ct in system_contacts:
				if str(ct.get("location_id", ct.get("name", ""))) == _selected_id:
					autopilot_requested.emit(ct["pos"], str(ct.get("name", "")))
					close_map(0.28)
					return
		elif _selected_kind == "distress":
			for ev in distress_events:
				if str(ev.get("id", "")) == _selected_id:
					autopilot_requested.emit(ev["pos"], str(ev.get("name", "")))
					close_map(0.28)
					return
		else:
			set_mode(MODE_GALAXY)
	else:
		if _selected_id == current_system_id:
			set_mode(MODE_SOLAR)
			return
		var sys := GameState.get_system_by_id(_selected_id)
		if sys.is_empty():
			return
		var cost := int(sys.get("fuel_cost_credits", 150))
		if GameState.credits < cost:
			return
		_start_warp_cutscene(_selected_id, str(sys.get("name", _selected_id)), cost)


func _on_secondary_action() -> void:
	if mode == MODE_SOLAR and _selected_kind == "contact":
		planet_landing_requested.emit(_selected_id)
		visible = false


func _start_warp_cutscene(target_id: String, target_name: String, fuel_cost: int) -> void:
	_warp_active = true
	_warp_t = 0.0
	_warp_target_id = target_id
	_warp_target_name = target_name
	_warp_fuel_cost = fuel_cost
	_warp_emitted = false
	_warp_overlay.visible = true
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_motif"):
		am.call("play_motif", "synth_lead", [0, 4, 7, 12], 0.11, -8.0)


func _draw_map_canvas() -> void:
	var vp := _map_canvas.size
	var mono := UiThemeFactory.get_mono_font()
	var title_f := UiThemeFactory.get_display_font()

	var sys := GameState.get_system_by_id(current_system_id)
	var accent := Color(str(sys.get("accent_color", "#22E3FF")))
	_map_canvas.draw_circle(Vector2(vp.x * 0.25, vp.y * 0.35), vp.y * 0.48, Color(accent.r, accent.g, accent.b, 0.12))
	_map_canvas.draw_circle(Vector2(vp.x * 0.62, vp.y * 0.68), vp.y * 0.44, Color(0.24, 0.08, 0.28, 0.16))
	for st in _bg_stars:
		var tw := 0.55 + 0.45 * sin(_anim_t * 2.0 + float(st["ph"]))
		var col: Color = st["col"]
		col.a = 0.28 + 0.58 * tw
		_map_canvas.draw_circle(Vector2(float(st["nx"]) * vp.x, float(st["ny"]) * vp.y), float(st["r"]), col)

	var grid_col := Color(0.11, 0.22, 0.36, 0.26)
	var step := 64.0
	var gx := 0.0
	while gx < vp.x:
		_map_canvas.draw_line(Vector2(gx, 0), Vector2(gx, vp.y), grid_col, 1.0)
		gx += step
	var gy := 0.0
	while gy < vp.y:
		_map_canvas.draw_line(Vector2(0, gy), Vector2(vp.x, gy), grid_col, 1.0)
		gy += step

	if mode == MODE_SOLAR:
		var star_col := Color(str(sys.get("star_color", "#FFD880")))
		var center := _solar_world_to_screen(Vector2.ZERO)

		# Expanded Solar System Orbit Rings (up to 9200m!)
		for r_m in [1800.0, 3800.0, 6200.0, 8800.0]:
			var r_px := (_solar_world_to_screen(Vector2(r_m, 0)) - center).length()
			_map_canvas.draw_arc(center, r_px, 0.0, TAU, 96, Color(0.16, 0.42, 0.62, 0.26), 1.3)

		for neb in system_nebulae:
			var np := _solar_world_to_screen(neb["pos"])
			var nr := (_solar_world_to_screen(neb["pos"] + Vector2(float(neb["radius"]), 0)) - np).length()
			var ncol := Color(str(neb.get("color", "#22E3FF")))
			_map_canvas.draw_circle(np, nr, Color(ncol.r, ncol.g, ncol.b, 0.14))
			_map_canvas.draw_arc(np, nr, 0.0, TAU, 36, Color(ncol.r, ncol.g, ncol.b, 0.36), 1.4)
			_map_canvas.draw_string(mono, np + Vector2(-nr * 0.45, nr + 12), str(neb.get("name", "NEBEL")), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(ncol.r, ncol.g, ncol.b, 0.85))

		# Central System Star glow
		var sun_p := _solar_world_to_screen(Vector2(0, -7200))
		_map_canvas.draw_circle(sun_p, 54.0, Color(star_col.r, star_col.g, star_col.b, 0.14))
		_map_canvas.draw_circle(sun_p, 28.0, Color(star_col.r, star_col.g, star_col.b, 0.38))
		_map_canvas.draw_circle(sun_p, 15.0, star_col)
		_map_canvas.draw_string(mono, sun_p + Vector2(24, 5), str(sys.get("star_name", "STERN")), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, star_col)

		# Active Autopilot Vector + Animated Course Pulse + Distance!
		var ship_sp := _solar_world_to_screen(ship_world_pos)
		if ship_autopilot_active:
			var ap_sp := _solar_world_to_screen(ship_autopilot_target)
			var ap_dist := ship_world_pos.distance_to(ship_autopilot_target)
			_map_canvas.draw_line(ship_sp, ap_sp, Color(0.13, 0.89, 1.0, 0.82), 2.4)
			var pulse_p := ship_sp.lerp(ap_sp, fmod(_anim_t * 0.65, 1.0))
			_map_canvas.draw_circle(pulse_p, 4.5, Color("#A8F8FF"))
			_map_canvas.draw_arc(ap_sp, 11.0 + sin(_anim_t * 5.0) * 2.5, 0.0, TAU, 24, Color("#22E3FF"), 2.0)
			_map_canvas.draw_string(mono, ap_sp + Vector2(16, 4), "AUTOPILOT (%.0fm)" % ap_dist, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#22E3FF"))

		# Contacts (Planets, Stations, Wrecks, Moving NPCs & Patrols!)
		for ct in system_contacts:
			var ctype := str(ct.get("type", ""))
			var sp := _solar_world_to_screen(ct["pos"])
			var col := Color(str(ct.get("color", "#22E3FF")))
			if ctype == "patrol":
				_map_canvas.draw_circle(sp, 4.2, col)
				continue
			var loc_id := str(ct.get("location_id", ct.get("name", "")))
			var is_sel := (_selected_kind == "contact" and _selected_id == loc_id)
			var r_icon := 28.0 if ctype == "planet" else (14.0 if ctype in ["station", "casino"] else (8.0 if ctype == "npc_ship" else 11.0))

			if ctype == "planet":
				var ptex: Texture2D = _planet_tex_cache.get(str(ct.get("tex_key", "")))
				if ptex != null:
					_map_canvas.draw_texture_rect(ptex, Rect2(sp - Vector2(r_icon * 1.25, r_icon * 1.25), Vector2(r_icon * 2.5, r_icon * 2.5)), false)
				else:
					_map_canvas.draw_circle(sp, r_icon, col.darkened(0.32))
					_map_canvas.draw_arc(sp, r_icon, 0.0, TAU, 36, col, 2.2)
				_map_canvas.draw_string(mono, sp + Vector2(r_icon + 12, 14), "[LANDUNG / BAR]", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#3CE89E"))
			elif ctype in ["station", "casino"]:
				_map_canvas.draw_rect(Rect2(sp - Vector2(r_icon, r_icon) * 0.75, Vector2(r_icon, r_icon) * 1.5), col.darkened(0.45))
				_map_canvas.draw_rect(Rect2(sp - Vector2(r_icon, r_icon) * 0.75, Vector2(r_icon, r_icon) * 1.5), col, false, 2.0)
			elif ctype == "npc_ship":
				var n_fwd := Vector2.RIGHT.rotated(float(ct.get("angle", 0.0)))
				var n_r := n_fwd.rotated(PI * 0.5)
				var npoly := PackedVector2Array([sp + n_fwd * 9.0, sp - n_fwd * 6.0 + n_r * 5.0, sp - n_fwd * 6.0 - n_r * 5.0])
				_map_canvas.draw_colored_polygon(npoly, col)
			else:
				var tri := PackedVector2Array([sp + Vector2(0, -10), sp + Vector2(9, 8), sp + Vector2(-9, 8)])
				_map_canvas.draw_colored_polygon(tri, col)

			if is_sel:
				_map_canvas.draw_arc(sp, r_icon + 12.0 + sin(_anim_t * 5.0) * 3.0, 0.0, TAU, 32, Color("#FFFFFF"), 2.0)

			for q in GameState.active_quests:
				if str(q.get("target_location", "")) == loc_id:
					_map_canvas.draw_string(mono, sp + Vector2(r_icon + 10, -14), "★ AUFTRAG", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#F2B134"))
					break
			_map_canvas.draw_string(mono, sp + Vector2(r_icon + 10, 0), str(ct.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 11 if ctype == "npc_ship" else 12, col)

		# Distress SOS Beacons
		var sos_p := 0.5 + 0.5 * sin(_anim_t * 6.0)
		for ev in distress_events:
			var esp := _solar_world_to_screen(ev["pos"])
			var rescued := bool(ev.get("rescued", false))
			var ecol := Color("#3CE89E") if rescued else Color("#F2B134")
			if not rescued:
				_map_canvas.draw_arc(esp, 10.0 + sos_p * 12.0, 0.0, TAU, 24, Color(ecol.r, ecol.g, ecol.b, 0.7), 1.8)
			_map_canvas.draw_circle(esp, 5.0, ecol)
			_map_canvas.draw_string(mono, esp + Vector2(14, 4), str(ev.get("name", "SOS")), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ecol)

		# Player Ship Chevron
		var fwd := Vector2.RIGHT.rotated(ship_world_rot)
		var right := fwd.rotated(PI * 0.5)
		var ship_poly := PackedVector2Array([ship_sp + fwd * 13.0, ship_sp - fwd * 9.0 + right * 8.0, ship_sp - fwd * 5.0, ship_sp - fwd * 9.0 - right * 8.0])
		_map_canvas.draw_arc(ship_sp, 18.0 + sin(_anim_t * 4.0) * 2.5, 0.0, TAU, 24, Color(0.13, 0.89, 1.0, 0.65), 1.6)
		_map_canvas.draw_colored_polygon(ship_poly, Color("#FFFFFF"))
		_map_canvas.draw_string(mono, ship_sp + Vector2(18, -10), "DEIN SCHIFF", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#FFFFFF"))

		# Graduated Zoom Scale & Gate Feedback Bar at bottom-left!
		var zbar_txt := "SYSTEM-ZOOM: %.2fx  •  [RMB] Autopilot setzen" % _solar_zoom
		if _zoom_out_gate > 0:
			zbar_txt += "  •  WEITER RAUSZOOMEN → GALAXIE [%d/3]" % _zoom_out_gate
		elif _zoom_in_gate > 0:
			zbar_txt += "  •  WEITER REINZOOMEN → FLUG [%d/2]" % _zoom_in_gate
		_map_canvas.draw_string(mono, Vector2(24, vp.y - 24), zbar_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#F2B134") if (_zoom_out_gate > 0 or _zoom_in_gate > 0) else Color("#7EA6C9"))

	else:
		# MODE_GALAXY: Interstellar Jump Lanes across Seeded Galaxy + Unlocked Secret Sectors!
		var systems := GameState.get_visible_galaxy_systems()
		var by_id: Dictionary = {}
		for s in systems:
			by_id[str(s["id"])] = s

		var drawn_edges: Dictionary = {}
		for s in systems:
			var sid := str(s["id"])
			var a_arr: Array = s.get("galaxy_pos", [0.5, 0.5])
			var pa := _galaxy_norm_to_screen(Vector2(float(a_arr[0]), float(a_arr[1])))
			for nb in s.get("jump_links", []):
				var nid := str(nb)
				var ek := "%s|%s" % [sid, nid] if sid < nid else "%s|%s" % [nid, sid]
				if drawn_edges.has(ek) or not by_id.has(nid):
					continue
				drawn_edges[ek] = true
				var b_arr: Array = by_id[nid].get("galaxy_pos", [0.5, 0.5])
				var pb := _galaxy_norm_to_screen(Vector2(float(b_arr[0]), float(b_arr[1])))
				var is_secret_edge := bool(s.get("hidden", false)) or bool(by_id[nid].get("hidden", false))
				var active_lane := (sid == current_system_id or nid == current_system_id)
				var lcol := Color(0.95, 0.69, 0.20, 0.85) if is_secret_edge else (Color(0.13, 0.89, 1.0, 0.72) if active_lane else Color(0.35, 0.52, 0.72, 0.34))
				if is_secret_edge:
					_map_canvas.draw_dashed_line(pa, pb, lcol, 2.6, 10.0)
				else:
					_map_canvas.draw_line(pa, pb, lcol, 3.0 if active_lane else 1.8)
				if active_lane:
					var ph := fmod(_anim_t * 0.45, 1.0)
					var dot_p := pa.lerp(pb, ph) if sid == current_system_id else pb.lerp(pa, ph)
					_map_canvas.draw_circle(dot_p, 4.5, Color("#A8F8FF"))

		var story_ch := DataRegistry.get_by_id("story_lore", "chapter_%d" % GameState.story_stage)
		var story_sys := str(story_ch.get("system_id", ""))
		for s in systems:
			var sid := str(s["id"])
			var gp_arr: Array = s.get("galaxy_pos", [0.5, 0.5])
			var sp := _galaxy_norm_to_screen(Vector2(float(gp_arr[0]), float(gp_arr[1])))
			var scol := Color(str(s.get("star_color", "#FFD880")))
			var acol := Color(str(s.get("accent_color", "#22E3FF")))
			var is_here := (sid == current_system_id)
			var is_sel := (_selected_kind == "system" and _selected_id == sid)
			var is_secret := bool(s.get("hidden", false))

			_map_canvas.draw_circle(sp, 36.0, Color(scol.r, scol.g, scol.b, 0.14))
			_map_canvas.draw_circle(sp, 22.0, Color(scol.r, scol.g, scol.b, 0.35))
			_map_canvas.draw_circle(sp, 13.0, scol)
			_map_canvas.draw_arc(sp, 28.0, 0.0, TAU, 36, Color("#F2B134") if is_secret else acol, 2.2)

			if is_here:
				_map_canvas.draw_arc(sp, 38.0 + sin(_anim_t * 4.5) * 3.0, 0.0, TAU, 36, Color("#3CE89E"), 2.6)
				_map_canvas.draw_string(mono, sp + Vector2(-46, -46), "▼ DU BIST HIER", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#3CE89E"))
			if is_sel:
				_map_canvas.draw_arc(sp, 45.0, 0.0, TAU, 40, Color("#FFFFFF"), 2.0)

			if is_secret:
				_map_canvas.draw_string(mono, sp + Vector2(34, -30), "✦ GEHEIMSEKTOR", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#F2B134"))
			elif sid == story_sys and GameState.story_stage < 5:
				_map_canvas.draw_string(mono, sp + Vector2(36, -30), "◈ HAUPTSTORY-ZIEL", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#22E3FF"))
			for hk in GameState.crew_story_hooks:
				if int(hk.get("stage", 0)) < 2 and str(hk.get("target_system_id", "")) == sid:
					_map_canvas.draw_string(mono, sp + Vector2(36, -44), "⚡ CREW-SPUR: %s" % str(hk.get("crew_name", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#FF3E8A"))
					break
			for q in GameState.active_quests:
				if str(q.get("target_system", "")) == sid:
					_map_canvas.draw_string(mono, sp + Vector2(36, -15), "★ AUFTRAGSZIEL", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#F2B134"))
					break

			_map_canvas.draw_string(title_f, sp + Vector2(36, 4), str(s.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#FFFFFF"))
			_map_canvas.draw_string(mono, sp + Vector2(36, 19), "%s (%d Cr)" % [str(s.get("subtitle", "")).substr(0, 26), int(s.get("fuel_cost_credits", 150))], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, acol)


func _draw_warp_cutscene() -> void:
	var vp := _warp_overlay.size
	var center := vp * 0.5
	var mono := UiThemeFactory.get_mono_font()
	var disp := UiThemeFactory.get_display_font()

	_warp_overlay.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.01, 0.03, 0.08, 0.96))
	var accel := sin(clampf(_warp_t / 2.25, 0.0, 1.0) * PI)
	var max_r := center.length() * 1.15

	for st in _warp_stars:
		var ang := float(st["ang"])
		var d0 := fmod(float(st["dist"]) + _warp_t * float(st["spd"]) * (0.5 + 1.4 * accel), 1.0)
		var len_f := 0.03 + 0.24 * accel * float(st["spd"])
		var p0 := center + Vector2.RIGHT.rotated(ang) * (d0 * max_r)
		var p1 := center + Vector2.RIGHT.rotated(ang) * (minf(1.0, d0 + len_f) * max_r)
		var col: Color = st["col"]
		col.a = clampf(d0 * 1.4, 0.15, 0.95)
		_warp_overlay.draw_line(p0, p1, col, 1.6 + 2.4 * accel)

	_warp_overlay.draw_circle(center, 64.0 + accel * 90.0, Color(0.13, 0.89, 1.0, 0.18 * accel))
	_warp_overlay.draw_circle(center, 22.0 + accel * 28.0, Color(0.88, 0.99, 1.0, 0.55 * accel))

	var phase_txt := "HYPERRAUM-ANTRIEB ZÜNDET..." if _warp_t < 0.85 else ("SPRUNG NACH %s..." % _warp_target_name if _warp_t < 1.65 else "ANKUNFT IM SYSTEM %s!" % _warp_target_name)
	_warp_overlay.draw_string(disp, Vector2(center.x - 240, center.y + 150), phase_txt, HORIZONTAL_ALIGNMENT_CENTER, 480, 22, Color("#22E3FF"))
	_warp_overlay.draw_string(mono, Vector2(center.x - 240, center.y + 180), "VEKTOR-KOMPRESSION AKTIV  •  SCHILDE STABIL", HORIZONTAL_ALIGNMENT_CENTER, 480, 12, Color("#DCE6F0"))
