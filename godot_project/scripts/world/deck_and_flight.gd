extends Node2D
## Milestone 1 Playable Sandbox: Seamless Interior Deck <-> Roof-Closed Flight Sector!
## Features:
##   - Smooth 1080p-4K Strategic Zoom (0.22x Sector <-> 1.0x Roof Sweep <-> 2.6x Interior)
##   - Sensor-Gated Visibility Bubble (sharp contacts inside sensor_strength, noisy blips outside)
##   - RTS / Syndicate Crew Selection (Box-Select, Ctrl+1..4 / 1..4, RMB move/orders, Stances & Overdrive)
##   - Cargo Drag-&-Drop (Deck, Hidden Hatch, Secret Room, External Mag-Clamps) with Arm-Carry Check
##   - Live Ship Paint Livery Switcher (Futuron, WC4, M:Tron, Space Police, Keller-7)
##   - Persistent Damage & Bot Mishap Demo Triggers + Bot Program-Slot Editor
##   - Full Keyboard/Mouse + Gamepad Controller Settings Panel (F1)

var ship: ShipEntity
var cam: Camera2D
var world_backdrop: Node2D
var selection_overlay: Node2D

# Camera & Zoom
var target_zoom: float = 1.95
var current_zoom: float = 1.95
var cam_pan_offset: Vector2 = Vector2.ZERO
var _mid_panning: bool = false
var _last_mouse_screen: Vector2 = Vector2.ZERO

# RTS / Syndicate Box-Selection
var _box_selecting: bool = false
var _box_start_world: Vector2 = Vector2.ZERO
var _box_end_world: Vector2 = Vector2.ZERO
var _active_stance: String = "AUTO"

# Sector contacts (to demonstrate Sensor-Gated Visibility when zooming out!)
var _sector_contacts: Array = [
	{"name": "STATION: KESTREL-HUB", "pos": Vector2(1150, -520), "type": "station", "color": "#22E3FF", "profile_m": 1200.0},
	{"name": "CPC ZOLL-KORVETTE", "pos": Vector2(540, -340), "type": "patrol", "color": "#E63956", "profile_m": 600.0, "angle": 2.4},
	{"name": "WRACK: DRIFT-04", "pos": Vector2(-760, 420), "type": "wreck", "color": "#F2B134", "profile_m": 300.0},
	{"name": "M.S. FORTUNA REX", "pos": Vector2(1850, 920), "type": "casino", "color": "#FF3E8A", "profile_m": 1600.0},
]

# UI references
var _hud_layer: CanvasLayer
var _top_status_lbl: Label
var _zoom_mode_lbl: Label
var _metrics_lbl: Label
var _log_lbl: Label
var _squad_vbox: VBoxContainer
var _livery_btns: Dictionary = {}
var _stance_btns: Dictionary = {}
var _transponder_btn: Button
var _controls_modal: PanelContainer
var _bot_slot_box: VBoxContainer
var _log_lines: Array[String] = []
var _hud_refresh_timer: float = 0.0
var _patrol_phase: float = 0.0


func _ready() -> void:
	world_backdrop = Node2D.new()
	world_backdrop.z_index = -50
	world_backdrop.draw.connect(_draw_sector_space)
	add_child(world_backdrop)

	ship = ShipEntity.new()
	add_child(ship)

	selection_overlay = Node2D.new()
	selection_overlay.z_index = 40
	selection_overlay.draw.connect(_draw_selection_overlay)
	add_child(selection_overlay)

	cam = Camera2D.new()
	cam.ignore_rotation = false
	cam.position = ship.global_position
	add_child(cam)
	cam.make_current()

	if QaCapture.cli_zoom > 0.0:
		target_zoom = clampf(QaCapture.cli_zoom, 0.22, 2.8)
		current_zoom = target_zoom
		cam.zoom = Vector2(current_zoom, current_zoom)
		ship.set_roof_alpha_from_zoom(current_zoom)

	_build_hud()

	EventBus.ship_metrics_updated.connect(_on_metrics_updated)
	EventBus.log_message.connect(_push_log)
	EventBus.flight_status_changed.connect(func(txt: String): _top_status_lbl.text = txt)
	EventBus.bot_mishap_triggered.connect(func(_id, txt, _gp): _push_log("MISHAP", txt))

	_on_metrics_updated(ship.metrics)
	_update_dynamic_hud()
	_rebuild_squad_hud()
	_push_log("SYSTEM", "Willkommen an Bord der %s, %s! Mausrad = Zoom/Dach, LMB = Box-Select/Drag, RMB = Befehl/Kurs." % [
		ship.grid.ship_name, ship.captain_unit.display_name
	])

	if QaCapture.cli_trigger_damage:
		ship.trigger_test_explosion_and_damage()
		ship.trigger_test_mishap_emergency()


func _is_flight_mode() -> bool:
	return current_zoom <= 0.95


func _process(delta: float) -> void:
	# Animate patrol corvette gently in sector so sensor cone feels alive
	if not GameState.game_paused:
		_patrol_phase += delta * 0.25
		_sector_contacts[1]["pos"] = Vector2(560.0 + cos(_patrol_phase) * 260.0, -340.0 + sin(_patrol_phase) * 180.0)
		_sector_contacts[1]["angle"] = _patrol_phase + PI * 0.5

	# Zoom controls (Keyboard +/- and Gamepad LB/RB)
	if Input.is_action_pressed("zoom_in"):
		target_zoom = clampf(target_zoom * (1.0 + delta * 1.8), 0.22, 2.8)
	if Input.is_action_pressed("zoom_out"):
		target_zoom = clampf(target_zoom * (1.0 - delta * 1.8), 0.22, 2.8)

	current_zoom = lerpf(current_zoom, target_zoom, clampf(delta * 10.0, 0.0, 1.0))
	cam.zoom = Vector2(current_zoom, current_zoom)
	ship.set_roof_alpha_from_zoom(current_zoom)

	# Anti-motion-sickness camera alignment: aligned with ship when inside, north-up in sector!
	var align_inside := bool(GameState.controls_config.get("auto_align_interior_camera", true))
	var desired_rot := ship.rotation if (align_inside and current_zoom >= 1.15) else 0.0
	cam.rotation = lerp_angle(cam.rotation, desired_rot, clampf(delta * 6.0, 0.0, 1.0))

	# Interior WASD / Left Stick Captain control (when zoomed IN!)
	if not _is_flight_mode() and not GameState.game_paused:
		var mv := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if mv.length() > 0.2:
			if str(GameState.controls_config.get("interior_wasd_mode", "captain_move")) == "camera_pan":
				cam_pan_offset += mv.rotated(cam.rotation) * (420.0 / current_zoom) * delta
			else:
				var next_local := ship.captain_unit.position + mv * ship.captain_unit.move_speed * delta
				var next_gp := ship.grid.local_to_tile(next_local)
				if ship.grid.is_walkable(next_gp):
					ship.captain_unit.position = next_local
					ship.captain_unit.current_tile = next_gp
					ship.captain_unit.queue_redraw()
	else:
		cam_pan_offset = cam_pan_offset.lerp(Vector2.ZERO, clampf(delta * 5.0, 0.0, 1.0))

	# Step ship physics / autopilot
	ship.step_flight(delta, _is_flight_mode(), get_global_mouse_position())
	cam.global_position = ship.global_position + cam_pan_offset

	world_backdrop.queue_redraw()
	selection_overlay.queue_redraw()

	_hud_refresh_timer += delta
	if _hud_refresh_timer >= 0.25:
		_hud_refresh_timer = 0.0
		_update_dynamic_hud()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F1:
			_controls_modal.visible = not _controls_modal.visible
			return
		if event.keycode == KEY_C:
			cam_pan_offset = Vector2.ZERO
			return
		if event.keycode == KEY_ESCAPE:
			if _controls_modal.visible:
				_controls_modal.visible = false
			else:
				get_tree().quit(0)
			return

	if event.is_action_pressed("toggle_pause"):
		GameState.game_paused = not GameState.game_paused
		_push_log("PAUSE", "Taktik-Pause AKTIV" if GameState.game_paused else "Echtzeit fortgesetzt")
		return
	if event.is_action_pressed("toggle_roof_peek"):
		ship.roof_peek_enabled = not ship.roof_peek_enabled
		ship.set_roof_alpha_from_zoom(current_zoom)
		_push_log("DACH", "Röntgenblick AN" if ship.roof_peek_enabled else "Dach-Automatik AN")
		return
	if event.is_action_pressed("toggle_secret_overlay"):
		ship.show_secret_overlay = not ship.show_secret_overlay
		ship.queue_redraw()
		_push_log("DECK", "Geheimfach-Overlay: " + ("SICHTBAR" if ship.show_secret_overlay else "VERBORGEN"))
		return
	if event.is_action_pressed("flight_resume_autopilot"):
		if not ship.autopilot_active and ship.autopilot_target != Vector2.ZERO:
			ship.set_autopilot_waypoint(ship.autopilot_target)
		return

	# RTS / Syndicate Control Groups (Ctrl+1..4 assigns, 1..4 selects!)
	for g in range(1, 5):
		if event.is_action_pressed("squad_%d" % g):
			if Input.is_key_pressed(KEY_CTRL):
				_assign_selected_to_group(g)
			else:
				_select_group(g)
			return

	# Mouse Wheel Zoom + Drag-&-Drop + RTS Box Select + RMB Orders
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			target_zoom = clampf(target_zoom * 1.15, 0.22, 2.8)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			target_zoom = clampf(target_zoom / 1.15, 0.22, 2.8)
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			_mid_panning = event.pressed
			_last_mouse_screen = event.position
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_on_lmb_down()
			else:
				_on_lmb_up()
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			_on_rmb_down()
	elif event is InputEventMouseMotion:
		if _mid_panning:
			var delta_scr: Vector2 = event.position - _last_mouse_screen
			_last_mouse_screen = event.position
			cam_pan_offset -= delta_scr.rotated(cam.rotation) / current_zoom
		if not ship.drag_cargo_uid.is_empty():
			var local_p := ship.to_local(get_global_mouse_position())
			ship.drag_hover_tile = ship.grid.local_to_tile(local_p)
			ship.queue_redraw()
		elif _box_selecting:
			_box_end_world = get_global_mouse_position()


func _on_lmb_down() -> void:
	if _is_flight_mode():
		return
	var mouse_world := get_global_mouse_position()
	var local_p := ship.to_local(mouse_world)
	var gp := ship.grid.local_to_tile(local_p)

	# 1. Check if clicking a cargo crate for Drag-&-Drop!
	var crate := ship.grid.get_cargo_at(gp)
	if not crate.is_empty():
		var item_def := DataRegistry.get_by_id("items", str(crate["item_id"]))
		var mass_kg := float(item_def.get("mass_kg", 25.0))
		var max_carry := GameState.get_captain_max_carry_kg()
		var has_hauler_selected := _has_logistics_bot_selected()
		if mass_kg > max_carry and not has_hauler_selected:
			_push_log("TRAGLAST", "Zu schwer für Captain (%.0f kg > %.0f kg Max)! Wähle Logistik-Bot oder nutze 4 Arme." % [mass_kg, max_carry])
			ship.captain_unit.show_bubble("Zu schwer (%.0f kg)!" % mass_kg, 2.5)
			return
		ship.drag_cargo_uid = str(crate["uid"])
		ship.drag_hover_tile = gp
		ship.queue_redraw()
		return

	# 2. Otherwise start RTS Box-Select (or single click unit)
	_box_selecting = true
	_box_start_world = mouse_world
	_box_end_world = mouse_world


func _on_lmb_up() -> void:
	if not ship.drag_cargo_uid.is_empty():
		var res := ship.grid.move_cargo(ship.drag_cargo_uid, ship.drag_hover_tile)
		_push_log("FRACHT", str(res.get("reason", "")))
		ship.drag_cargo_uid = ""
		ship.drag_hover_tile = Vector2i(-1, -1)
		ship.queue_redraw()
		return

	if _box_selecting:
		_box_selecting = false
		var shift := Input.is_key_pressed(KEY_SHIFT)
		var drag_dist := _box_start_world.distance_to(_box_end_world)
		var rect := Rect2(_box_start_world, _box_end_world - _box_start_world).abs()
		var any_hit := false
		for u in ship.units:
			if u.kind == CrewUnit.Kind.PASSENGER:
				continue
			var hit := false
			if drag_dist < 10.0:
				hit = u.global_position.distance_to(_box_start_world) <= 22.0
			else:
				hit = rect.has_point(u.global_position)
			if hit:
				u.selected = true
				any_hit = true
			elif not shift:
				u.selected = false
			u.queue_redraw()
		if any_hit:
			_rebuild_squad_hud()


func _on_rmb_down() -> void:
	var mouse_world := get_global_mouse_position()
	if _is_flight_mode():
		# Flight Mode: RMB sets Pilot-Bot Autopilot waypoint!
		ship.set_autopilot_waypoint(mouse_world)
		_push_log("FLUG", "Pilot-Bot-Kurs gesetzt! Du kannst zuschauen oder reinzoomen und an Bord arbeiten.")
		return

	# Interior Mode: RMB sends selected RTS/Syndicate squad in formation or repairs clicked damage!
	var local_p := ship.to_local(mouse_world)
	var target_gp := ship.grid.local_to_tile(local_p)
	if not ship.grid.is_in_bounds(target_gp):
		return

	var selected_units: Array[CrewUnit] = []
	for u in ship.units:
		if u.selected and not u.is_disabled:
			selected_units.append(u)
	if selected_units.is_empty():
		selected_units.append(ship.captain_unit)

	# Formation offsets so squads don't stack on 1 pixel
	var offsets := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for i in range(selected_units.size()):
		var u := selected_units[i]
		var dest := target_gp
		if i > 0:
			var cand: Vector2i = target_gp + offsets[i % offsets.size()]
			if ship.grid.is_walkable(cand):
				dest = cand
		u.command_move_to(dest, true)
		if ship.grid.damage_map.has(target_gp) and u.kind == CrewUnit.Kind.BOT:
			var jid := ship.job_board.post_job("REPAIR_TILE", target_gp, 18.0, {"grid_pos": target_gp})
			var claimed := ship.job_board.claim_best_job_for_bot(u.unit_id, u.current_tile, u.programs, true)
			if not claimed.is_empty():
				u.assign_job(claimed)
	_push_log("SQUAD", "%d Einheit(en) beordert nach (%d, %d)." % [selected_units.size(), target_gp.x, target_gp.y])


func _has_logistics_bot_selected() -> bool:
	for u in ship.units:
		if u.selected and u.kind == CrewUnit.Kind.BOT and not u.is_disabled and "LOGISTICS" in u.programs:
			return true
	return false


func _assign_selected_to_group(g: int) -> void:
	var count := 0
	for u in ship.units:
		if u.selected and u.kind != CrewUnit.Kind.PASSENGER:
			u.squad_group = g
			u.queue_redraw()
			count += 1
	_push_log("RTS", "%d Einheit(en) Gruppe [%d] zugewiesen." % [count, g])
	_rebuild_squad_hud()


func _select_group(g: int) -> void:
	var found := 0
	for u in ship.units:
		u.selected = (u.squad_group == g and u.kind != CrewUnit.Kind.PASSENGER)
		if u.selected:
			found += 1
		u.queue_redraw()
	if found > 0:
		_push_log("RTS", "Gruppe [%d] ausgewählt (%d Einheiten)." % [g, found])
	_rebuild_squad_hud()


func _set_selected_stance(stance: String) -> void:
	_active_stance = stance
	for u in ship.units:
		if u.selected and u.kind != CrewUnit.Kind.PASSENGER:
			u.stance = stance
			u.show_bubble("Haltung: " + stance, 1.8)
	for st in _stance_btns.keys():
		UiThemeFactory.style_button(_stance_btns[st], st == stance, "#F2B134" if st == "BREACH" else "#22E3FF")
	EventBus.squad_stance_changed.emit(stance)


func _trigger_squad_overdrive() -> void:
	var count := 0
	for u in ship.units:
		if u.selected and not u.is_disabled:
			u.trigger_overdrive(12.0)
			count += 1
	if count == 0:
		ship.captain_unit.trigger_overdrive(12.0)
		count = 1
	_push_log("OVERDRIVE", "Squad-Overdrive (+45% Tempo / 12s) für %d Einheit(en) gezündet!" % count)
	EventBus.squad_overdrive_triggered.emit(12.0)


func _draw_sector_space() -> void:
	## Deep Midnight-Blue Sector Grid + Glowing Cyan Sensor Bubble + Fog-of-War Contacts!
	var center := ship.global_position
	var grid_step := 256.0
	var extent := 4200.0
	var start_x: float = floorf((center.x - extent) / grid_step) * grid_step
	var start_y: float = floorf((center.y - extent) / grid_step) * grid_step
	var grid_col := DataRegistry.get_color("space_grid", Color("#132036"))

	var x: float = start_x
	while x <= center.x + extent:
		world_backdrop.draw_line(Vector2(x, center.y - extent), Vector2(x, center.y + extent), grid_col, 1.0)
		x += grid_step
	var y: float = start_y
	while y <= center.y + extent:
		world_backdrop.draw_line(Vector2(center.x - extent, y), Vector2(center.x + extent, y), grid_col, 1.0)
		y += grid_step

	# Sensor-Gated Visibility Bubble (exact radius scales with ship sensor_strength_m!)
	var sensor_r := float(ship.metrics.get("sensor_strength_m", 1200.0))
	world_backdrop.draw_circle(center, sensor_r, Color(0.13, 0.89, 1.0, 0.045))
	world_backdrop.draw_arc(center, sensor_r, 0.0, TAU, 96, Color(0.13, 0.89, 1.0, 0.55), 2.5)
	world_backdrop.draw_arc(center, sensor_r * 1.8, 0.0, TAU, 96, Color(0.95, 0.69, 0.2, 0.20), 1.5)

	var font := ThemeDB.fallback_font
	var lbl_sz := int(clampf(13.0 / maxf(0.2, current_zoom), 13.0, 28.0))
	world_backdrop.draw_string(font, center + Vector2(sensor_r * 0.52, -sensor_r * 0.72), "SENSOR-RADIUS: %.0f m (MK-I)" % sensor_r, HORIZONTAL_ALIGNMENT_LEFT, -1, lbl_sz, Color("#22E3FF"))

	# Autopilot Waypoint Curve (Cyan dashed flight arc!)
	if ship.autopilot_active:
		world_backdrop.draw_line(center, ship.autopilot_target, Color(0.13, 0.89, 1.0, 0.78), 2.5)
		world_backdrop.draw_arc(ship.autopilot_target, 18.0, 0, TAU, 24, Color("#22E3FF"), 2.5)
		world_backdrop.draw_string(font, ship.autopilot_target + Vector2(24, 6), "PILOT-BOT ZIEL", HORIZONTAL_ALIGNMENT_LEFT, -1, lbl_sz, Color("#22E3FF"))

	# Sector Contacts: SHARP inside Sensor Radius, NOISY AMBER BLIPS outside in Fog of War!
	for ct in _sector_contacts:
		var pos: Vector2 = ct["pos"]
		var dist := center.distance_to(pos)
		var col := Color(str(ct["color"]))
		if dist <= sensor_r:
			# Sharp Identified Contact!
			if str(ct["type"]) == "patrol":
				var ang := float(ct.get("angle", 0.0))
				var cone := PackedVector2Array([
					pos,
					pos + Vector2(360, 0).rotated(ang - 0.35),
					pos + Vector2(360, 0).rotated(ang + 0.35),
				])
				world_backdrop.draw_colored_polygon(cone, Color(0.9, 0.22, 0.34, 0.22))
				var ship_tri := PackedVector2Array([
					pos + Vector2(28, 0).rotated(ang),
					pos + Vector2(-18, -14).rotated(ang),
					pos + Vector2(-18, 14).rotated(ang),
				])
				world_backdrop.draw_colored_polygon(ship_tri, col)
			else:
				world_backdrop.draw_arc(pos, 26.0, 0, TAU, 24, col, 2.5)
				world_backdrop.draw_circle(pos, 10.0, col)
			world_backdrop.draw_string(font, pos + Vector2(34, 6), "%s (%.0fm)" % [str(ct["name"]), dist], HORIZONTAL_ALIGNMENT_LEFT, -1, lbl_sz, col)
		elif dist <= sensor_r * 2.1:
			# Outside sharp sensor bubble: noisy amber radar ping!
			world_backdrop.draw_arc(pos, 24.0, 0, TAU, 20, Color(0.95, 0.69, 0.2, 0.55), 2.0)
			world_backdrop.draw_circle(pos, 7.0, Color("#F2B134"))
			world_backdrop.draw_string(font, pos + Vector2(30, 6), "UNBEKANNTER KONTAKT (%.0fm)" % dist, HORIZONTAL_ALIGNMENT_LEFT, -1, lbl_sz, Color(0.95, 0.69, 0.2, 0.85))


func _draw_selection_overlay() -> void:
	if _box_selecting:
		var r := Rect2(_box_start_world, _box_end_world - _box_start_world).abs()
		selection_overlay.draw_rect(r, Color(0.13, 0.89, 1.0, 0.14))
		selection_overlay.draw_rect(r, Color("#22E3FF"), false, 1.8)


func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	add_child(_hud_layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(root)

	# --- TOP BAR ---
	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 14
	top.offset_right = -14
	top.offset_top = 10
	top.offset_bottom = 58
	top.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0F192B", "#22E3FF", 1, 4, 0.92))
	root.add_child(top)

	var thbox := HBoxContainer.new()
	thbox.add_theme_constant_override("separation", 12)
	top.add_child(thbox)

	var brand := Label.new()
	brand.text = "FREEPORT VECTOR // %s" % ship.grid.ship_name.to_upper()
	brand.add_theme_font_size_override("font_size", 15)
	brand.add_theme_color_override("font_color", Color("#22E3FF"))
	thbox.add_child(brand)

	_zoom_mode_lbl = Label.new()
	_zoom_mode_lbl.add_theme_color_override("font_color", Color("#F2B134"))
	thbox.add_child(_zoom_mode_lbl)

	_top_status_lbl = Label.new()
	_top_status_lbl.text = "STANDBY (IM SEKTOR)"
	_top_status_lbl.add_theme_color_override("font_color", Color("#3CE89E"))
	thbox.add_child(_top_status_lbl)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thbox.add_child(sp)

	_transponder_btn = Button.new()
	_transponder_btn.pressed.connect(func(): GameState.set_transponder(not GameState.transponder_active); _update_dynamic_hud())
	thbox.add_child(_transponder_btn)

	var dmg_btn := Button.new()
	dmg_btn.text = "Test: Explosion/Schaden"
	UiThemeFactory.style_button(dmg_btn, false, "#E63956")
	dmg_btn.pressed.connect(func(): ship.trigger_test_explosion_and_damage())
	thbox.add_child(dmg_btn)

	var mishap_btn := Button.new()
	mishap_btn.text = "Test: Bot-Fehlbesetzung"
	UiThemeFactory.style_button(mishap_btn, false, "#FF3E8A")
	mishap_btn.pressed.connect(func(): ship.trigger_test_mishap_emergency())
	thbox.add_child(mishap_btn)

	var ctrl_btn := Button.new()
	ctrl_btn.text = "[F1] Steuerung/Gamepad"
	UiThemeFactory.style_button(ctrl_btn, false, "#22E3FF")
	ctrl_btn.pressed.connect(func(): _controls_modal.visible = not _controls_modal.visible)
	thbox.add_child(ctrl_btn)

	var cg_btn := Button.new()
	cg_btn.text = "Char-Gen"
	UiThemeFactory.style_button(cg_btn, false, "#8AA1BC")
	cg_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/ui/char_gen.tscn"))
	thbox.add_child(cg_btn)

	# --- LEFT SYNDICATE-STYLE RTS SQUAD & BOT PANEL ---
	var left_panel := PanelContainer.new()
	left_panel.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	left_panel.offset_left = 14
	left_panel.offset_right = 280
	left_panel.offset_top = 70
	left_panel.offset_bottom = -96
	left_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0F192B", "#2A4163", 1, 4, 0.90))
	root.add_child(left_panel)

	var lvbox := VBoxContainer.new()
	lvbox.add_theme_constant_override("separation", 8)
	left_panel.add_child(lvbox)

	var sq_title := Label.new()
	sq_title.text = "[CREW-SQUAD // GRUPPEN 1-4]"
	sq_title.add_theme_color_override("font_color", Color("#22E3FF"))
	lvbox.add_child(sq_title)

	var st_row := HBoxContainer.new()
	st_row.add_theme_constant_override("separation", 4)
	for st in ["AUTO", "GUARD", "BREACH"]:
		var sb := Button.new()
		sb.text = st
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiThemeFactory.style_button(sb, st == _active_stance)
		sb.pressed.connect(func(): _set_selected_stance(st))
		st_row.add_child(sb)
		_stance_btns[st] = sb
	lvbox.add_child(st_row)

	var od_btn := Button.new()
	od_btn.text = "STIM-OVERDRIVE (+45% TEMPO / 12s)"
	UiThemeFactory.style_button(od_btn, true, "#F2B134")
	od_btn.pressed.connect(_trigger_squad_overdrive)
	lvbox.add_child(od_btn)

	var sq_scroll := ScrollContainer.new()
	sq_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lvbox.add_child(sq_scroll)
	_squad_vbox = VBoxContainer.new()
	_squad_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_squad_vbox.add_theme_constant_override("separation", 6)
	sq_scroll.add_child(_squad_vbox)

	_bot_slot_box = VBoxContainer.new()
	_bot_slot_box.add_theme_constant_override("separation", 4)
	lvbox.add_child(_bot_slot_box)

	# --- RIGHT PANEL: SHIP METRICS & LIVE PAINT LIVERY SWITCHER ---
	var right_panel := PanelContainer.new()
	right_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right_panel.offset_left = -310
	right_panel.offset_right = -14
	right_panel.offset_top = 70
	right_panel.offset_bottom = 395
	right_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0F192B", "#2A4163", 1, 4, 0.90))
	root.add_child(right_panel)

	var rvbox := VBoxContainer.new()
	rvbox.add_theme_constant_override("separation", 8)
	right_panel.add_child(rvbox)

	var rt_lbl := Label.new()
	rt_lbl.text = "[SCHIFF-TELEMETRIE & LACKIERUNG]"
	rt_lbl.add_theme_color_override("font_color", Color("#22E3FF"))
	rvbox.add_child(rt_lbl)

	_metrics_lbl = Label.new()
	_metrics_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_metrics_lbl.add_theme_font_size_override("font_size", 12)
	_metrics_lbl.add_theme_color_override("font_color", Color("#EAF2FA"))
	rvbox.add_child(_metrics_lbl)

	var liv_title := Label.new()
	liv_title.text = "SCHIFFS-LACKIERUNG (LIVE):"
	liv_title.add_theme_font_size_override("font_size", 11)
	liv_title.add_theme_color_override("font_color", Color("#8AA1BC"))
	rvbox.add_child(liv_title)

	for liv in DataRegistry.get_list("palette_clean", "liveries"):
		var lid := str(liv["id"])
		var lb := Button.new()
		lb.text = str(liv["name"])
		lb.pressed.connect(func():
			GameState.set_livery(lid)
			_refresh_livery_buttons()
		)
		rvbox.add_child(lb)
		_livery_btns[lid] = lb
	_refresh_livery_buttons()

	# --- BOTTOM COMPACT LOG & SHORTCUTS BAR ---
	var bottom := PanelContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 14
	bottom.offset_right = -14
	bottom.offset_top = -84
	bottom.offset_bottom = -10
	bottom.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0F192B", "#2A4163", 1, 4, 0.92))
	root.add_child(bottom)

	var bvbox := VBoxContainer.new()
	bottom.add_child(bvbox)
	var keys_lbl := Label.new()
	keys_lbl.text = "MAUSRAD / LB-RB: Zoom & Dach   |   LMB-Ziehen: RTS Box-Select / Fracht Drag-&-Drop   |   RMB: Squad-Befehl (Nah) / Pilot-Bot-Kurs (Fern)   |   H: Geheimfächer   |   TAB: Dach-Röntgen   |   SPACE: Pause   |   F12: Screenshot"
	keys_lbl.add_theme_font_size_override("font_size", 11)
	keys_lbl.add_theme_color_override("font_color", Color("#22E3FF"))
	bvbox.add_child(keys_lbl)

	_log_lbl = Label.new()
	_log_lbl.add_theme_font_size_override("font_size", 12)
	_log_lbl.add_theme_color_override("font_color", Color("#EAF2FA"))
	bvbox.add_child(_log_lbl)

	# --- CONTROLS & GAMEPAD SETTINGS MODAL (F1) ---
	_controls_modal = _build_controls_modal()
	_controls_modal.visible = false
	root.add_child(_controls_modal)


func _build_controls_modal() -> PanelContainer:
	var modal := PanelContainer.new()
	modal.set_anchors_preset(Control.PRESET_CENTER)
	modal.offset_left = -280
	modal.offset_right = 280
	modal.offset_top = -220
	modal.offset_bottom = 220
	modal.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0B1324", "#22E3FF", 2, 6, 0.97))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	modal.add_child(vb)

	var h := Label.new()
	h.text = "STEUERUNG & CONTROLLER-EINSTELLUNGEN [F1]"
	h.add_theme_font_size_override("font_size", 16)
	h.add_theme_color_override("font_color", Color("#22E3FF"))
	vb.add_child(h)

	var fl_btn := Button.new()
	fl_btn.text = "Flug-Steuerung: CURSOR-STEER (Maus-Kurs + Schub)  [Klick zum Wechseln]"
	UiThemeFactory.style_button(fl_btn, true)
	fl_btn.pressed.connect(func():
		var cur := str(GameState.controls_config["flight_steering"])
		var nxt := "direct_rcs" if cur == "cursor_steer" else "cursor_steer"
		GameState.update_controls_config("flight_steering", nxt)
		fl_btn.text = "Flug-Steuerung: %s  [Klick zum Wechseln]" % ("DIRECT-RCS (Manuelle Rotation & Schub)" if nxt == "direct_rcs" else "CURSOR-STEER (Maus-Kurs + Schub)")
	)
	vb.add_child(fl_btn)

	var wasd_btn := Button.new()
	wasd_btn.text = "Innenraum WASD: CAPTAIN BEWEGEN  [Klick zum Wechseln]"
	UiThemeFactory.style_button(wasd_btn, true)
	wasd_btn.pressed.connect(func():
		var cur := str(GameState.controls_config["interior_wasd_mode"])
		var nxt := "camera_pan" if cur == "captain_move" else "captain_move"
		GameState.update_controls_config("interior_wasd_mode", nxt)
		wasd_btn.text = "Innenraum WASD: %s  [Klick zum Wechseln]" % ("KAMERA SCHWENKEN" if nxt == "camera_pan" else "CAPTAIN BEWEGEN")
	)
	vb.add_child(wasd_btn)

	var gp_info := Label.new()
	gp_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gp_info.add_theme_font_size_override("font_size", 12)
	gp_info.add_theme_color_override("font_color", Color("#EAF2FA"))
	gp_info.text = """GAMEPAD / CONTROLLER (BEREITS IM INPUTMAP AKTIV):
• Linker Stick: Captain bewegen (Nah) / Schub & Strafen (Flug)
• Rechter Stick / RT: RCS-Strafen & Hauptschub-Boost
• LB / RB: Nahtlos Raus- & Reinzoomen (Dach automatisch!)
• D-Pad (Hoch/Rechts/Runter/Links): RTS Squad-Gruppen 1–4
• Start: Taktik-Pause  |  Select/Back: Dach-Röntgenblick  |  Y: Geheimfächer

MAUS & TASTATUR (CREW-SQUAD):
• LMB-Ziehen: Box-Select für Crew & Bots  |  Strg+1..4: Gruppe speichern
• RMB (Innen): Squad-Befehl / Reparieren  |  RMB (Fern): Pilot-Bot-Kurs"""
	vb.add_child(gp_info)

	var close_b := Button.new()
	close_b.text = "SCHLIESSEN"
	UiThemeFactory.style_cta_button(close_b)
	close_b.pressed.connect(func(): modal.visible = false)
	vb.add_child(close_b)
	return modal


func _refresh_livery_buttons() -> void:
	for lid in _livery_btns.keys():
		var liv := DataRegistry.get_livery(lid)
		UiThemeFactory.style_button(_livery_btns[lid], lid == GameState.active_livery_id, str(liv.get("hull_stripe", "#22E3FF")))


func _rebuild_squad_hud() -> void:
	for ch in _squad_vbox.get_children():
		ch.queue_free()
	for ch in _bot_slot_box.get_children():
		ch.queue_free()

	var first_selected_bot: CrewUnit = null
	for u in ship.units:
		if u.kind == CrewUnit.Kind.PASSENGER:
			continue
		if u.selected and u.kind == CrewUnit.Kind.BOT and first_selected_bot == null:
			first_selected_bot = u

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style(
			"#162D47" if u.selected else "#101B2E",
			"#22E3FF" if u.selected else ("#E63956" if u.is_disabled else "#2A4163"),
			2 if u.selected else 1, 3, 0.95
		))
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 8)
		card.add_child(hbox)

		# Small crisp portrait badge or colored bot indicator
		var thumb := PortraitRenderer.new()
		thumb.compact_card_mode = true
		thumb.show_wusel_preview = false
		thumb.custom_minimum_size = Vector2(38, 38)
		if not u.visual_profile.is_empty():
			thumb.set_profile(u.visual_profile)
		else:
			thumb.set_profile({
				"body_type_id": "industrial_bot",
				"outfit_primary_hex": "#DCE6F0",
				"outfit_trim_hex": "#" + u.accent_color.to_html(false),
			})
		hbox.add_child(thumb)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name_btn := Button.new()
		name_btn.text = "[%s] %s" % [str(u.squad_group) if u.squad_group > 0 else "-", u.display_name]
		name_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		UiThemeFactory.style_button(name_btn, u.selected)
		name_btn.pressed.connect(func():
			for o in ship.units:
				o.selected = (o == u)
				o.queue_redraw()
			_rebuild_squad_hud()
		)
		info.add_child(name_btn)

		var st := Label.new()
		st.text = "%s | HP %.0f/%.0f" % [u.get_status_label(), u.hp, u.max_hp]
		st.add_theme_font_size_override("font_size", 10)
		st.add_theme_color_override("font_color", Color("#E63956") if u.is_disabled else Color("#8AA1BC"))
		info.add_child(st)
		hbox.add_child(info)
		_squad_vbox.add_child(card)

	# Program-Slot Quick Editor for selected Bot!
	if first_selected_bot != null:
		var lbl := Label.new()
		lbl.text = "BOT-SLOTS (%s — Klick zum Wechseln):" % first_selected_bot.display_name
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color("#F2B134"))
		_bot_slot_box.add_child(lbl)
		var slot_row := HBoxContainer.new()
		slot_row.add_theme_constant_override("separation", 4)
		for s_idx in range(first_selected_bot.program_slots):
			var p_name := str(first_selected_bot.programs[s_idx]) if s_idx < first_selected_bot.programs.size() else "LEER"
			var sb := Button.new()
			sb.text = "S%d: %s" % [s_idx + 1, p_name]
			sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			UiThemeFactory.style_button(sb, true, "#F2B134")
			sb.pressed.connect(func():
				first_selected_bot.cycle_program_slot(s_idx)
				_rebuild_squad_hud()
			)
			slot_row.add_child(sb)
		_bot_slot_box.add_child(slot_row)


func _on_metrics_updated(m: Dictionary) -> void:
	var void_pct := float(m.get("hidden_void_ratio", 0.0)) * 100.0
	var void_note := "OK (<=15%)" if void_pct <= 15.0 else "ALARM (>15%!)"
	_metrics_lbl.text = (
		"MASSE: %.0f t  |  TOPSPEED: %.0f m/s\n" +
		"CoM-DRIFT: %+.1f°  (RCS-AUSGLEICH: %d%%)\n" +
		"HOHLRAUM-CHECK: %.1f%% [%s]\n" +
		"SCHMUGGELWARE: %d VERSTECKT / %d OFFEN\n" +
		"PERSISTENTE SCHÄDEN: %d AKTIV\n" +
		"SENSOR: %.0f m  |  PROFIL: %.0f m\n" +
		"CAPTAIN-TRAGLAST: %.0f kg"
	) % [
		float(m.get("total_mass_t", 180.0)),
		float(m.get("max_speed_ms", 80.0)),
		float(m.get("effective_drift_deg", 0.0)),
		int(m.get("rcs_compensation_pct", 40)),
		void_pct, void_note,
		int(m.get("hidden_contraband", 0)),
		int(m.get("exposed_contraband", 0)),
		int(m.get("active_damage_count", 0)),
		float(m.get("sensor_strength_m", 1200.0)),
		float(m.get("sensor_profile_m", 450.0)),
		GameState.get_captain_max_carry_kg(),
	]


func _update_dynamic_hud() -> void:
	var mode := "FLUG-MODUS (DACH ZU)" if _is_flight_mode() else "DECK-MODUS (INNENRAUM)"
	_zoom_mode_lbl.text = "ZOOM: %.2fx  [%s]" % [current_zoom, mode]
	_transponder_btn.text = "TRANSPONDER: AN" if GameState.transponder_active else "TRANSPONDER: AUS (SILENT)"
	UiThemeFactory.style_button(_transponder_btn, GameState.transponder_active, "#3CE89E" if GameState.transponder_active else "#E63956")


func _push_log(cat: String, text: String) -> void:
	_log_lines.append("[%s] %s" % [cat, text])
	if _log_lines.size() > 2:
		_log_lines.remove_at(0)
	if _log_lbl != null:
		_log_lbl.text = "  •  ".join(_log_lines)
