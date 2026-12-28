extends Node2D
## Milestone 2 Playable Vertical-Slice Sandbox:
##   - Seamless Interior Deck <-> Cyan Holo Roof-Sweep <-> Armored Exterior Flight Sector!
##   - Real Nano Banana Sector Ships & Stations (CPC Korvette, Station Kestrel-Hub, Wrack, Fortuna Rex)
##   - Playtest UX Polish: Live Mouseover Highlights + Floating Tooltips on ALL clickable objects
##     AND Decluttered HUD (Livery, Bot-Slot Editor & Scenario Controls tucked in collapsible Menu!)
##   - Full M2 Systems: Tactile Console/Door/Cockpit/Cage Panels (with Tactical Time-Stop),
##     InspectorAI (Volume Check, Vision Cone, Progress/Suspicion HUD, Decoy Confession, 7s Emergency),
##     Passenger Chaos (Wandering, Tampering, Protocol Droid Escort, Undercover Pirate, Crowd-Cover),
##     and all 3 Active Chaos Distractions (Exploding-Head Bot, Short-Circuit Fire, Rost-Marder + Tip)!

var ship: ShipEntity
var cam: Camera2D
var world_backdrop: Node2D
var selection_overlay: Node2D
var world_env: WorldEnvironment
var world_modulate: CanvasModulate
var space_sun: DirectionalLight2D

# Dock state (Upgrades, Building, Paint & Hangar strictly require being docked at a Space Station!)
var is_docked: bool = true
var docked_station_name: String = "STATION: KESTREL-HUB"
var _dock_status_btn: Button
var _dock_drawer_banner: Label
var _repair_btn: Button

# Camera & Zoom
var target_zoom: float = 1.90
var current_zoom: float = 1.90
var cam_pan_offset: Vector2 = Vector2.ZERO
var _mid_panning: bool = false
var _last_mouse_screen: Vector2 = Vector2.ZERO

# RTS / Syndicate Box-Selection
var _box_selecting: bool = false
var _box_start_world: Vector2 = Vector2.ZERO
var _box_end_world: Vector2 = Vector2.ZERO
var _active_stance: String = "AUTO"

# Sector contacts rendered with REAL transparent Nano Banana Sprites!
# M3: Statische Kontakte werden aus data/locations.json gebaut (_build_sector_contacts),
# Patrouillen-Kontakte aus data/factions.json vom DockingController geleitet & bewegt.
var _sector_contacts: Array = []
var _sector_tex: Dictionary = {}
var _stars: Array = []

# M3: Sector Docking & Security Core (Andock-Manöver, Patrouillen, Jettison-Pods)
var docking: DockingController = null

# UI references
var _hud_layer: CanvasLayer
var _brand_lbl: Label
var _top_status_lbl: Label
var _zoom_mode_lbl: Label
var _telemetry_pill_lbl: Label
var _log_lbl: Label
var _squad_vbox: VBoxContainer
var _livery_btns: Dictionary = {}
var _ship_switch_btns: Dictionary = {}
var _stance_btns: Dictionary = {}
var _build_btns: Dictionary = {}
var _transponder_btn: Button
var _build_toggle_btn: Button
var _build_bar: PanelContainer
var _dock_prompt_panel: PanelContainer
var _dock_prompt_lbl: Label
var _nearby_dock_name: String = ""
var _drawer_panel: PanelContainer
var _drawer_toggle_btn: Button
var _controls_modal: PanelContainer
var _gfx_modal: PanelContainer
var _gfx_cycle_buttons: Array = []
var _gfx_open_btn: Button = null
var _bot_slot_box: VBoxContainer
var _hover_tooltip_panel: PanelContainer
var _hover_tooltip_lbl: Label
var _tactile_overlay: TactilePanelOverlay

# Dynamic Inspection HUD Banner (only visible when Inspector is on board!)
var _insp_banner: PanelContainer
var _insp_prog_meter: SegmentedMeter
var _insp_sus_meter: SegmentedMeter
var _insp_status_lbl: Label
var _insp_vals_lbl: Label

var _log_lines: Array[String] = []
var _hud_refresh_timer: float = 0.0
var _hovered_unit: CrewUnit = null


func _ready() -> void:
	_build_sector_contacts()
	_load_sector_textures()
	_generate_starfield()

	world_backdrop = Node2D.new()
	world_backdrop.z_index = -50
	world_backdrop.draw.connect(_draw_sector_space)
	add_child(world_backdrop)

	# 2D + 3D-FX Atmospheric Lighting & Subtle HDR Bloom (GTA-2 x Neo-Noir!)
	_setup_world_lighting_and_bloom()

	ship = ShipEntity.new()
	add_child(ship)

	# v0.0.1.2: Triebwerk-Sound-Layout (links/rechts je nach THRUSTER-Tiles) ans Audio.
	_setup_engine_audio_layout()

	# M3: Sector-Docking- & Security-Core (Patrouillen, Andock-Manöver, Jettison-Pods, Docking-HUD).
	docking = DockingController.new()
	docking.name = "DockingController"
	add_child(docking)
	docking.setup(ship, _sector_contacts)
	EventBus.docking_state_changed.connect(_on_docking_state_changed)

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
	_tactile_overlay.bind_ship(ship)

	EventBus.ship_metrics_updated.connect(_on_metrics_updated)
	EventBus.log_message.connect(_push_log)
	EventBus.flight_status_changed.connect(func(txt: String): _top_status_lbl.text = txt)
	EventBus.bot_mishap_triggered.connect(func(_id, txt, _gp): _push_log("MISHAP", txt))
	EventBus.inspection_started.connect(_on_inspection_started)
	EventBus.inspection_updated.connect(_on_inspection_updated)
	EventBus.inspection_decoy_found.connect(func(nm, fine): _tactile_overlay.open_decoy_dialog(nm, fine))
	EventBus.inspection_marder_caught.connect(func(tip): _tactile_overlay.open_marder_tip_dialog(tip))
	EventBus.inspection_emergency_window.connect(func(rsn, sec, cost, ch): _tactile_overlay.open_emergency_window(rsn, sec, cost, ch))
	EventBus.inspection_finished.connect(_on_inspection_finished)

	if QaCapture.cli_undocked or QaCapture.cli_docking_demo or QaCapture.cli_jettison_demo or QaCapture.cli_combat_demo:
		_set_docked(false, "")
		if QaCapture.cli_undocked and not QaCapture.cli_docking_demo and not QaCapture.cli_jettison_demo and not QaCapture.cli_combat_demo:
			ship.global_position = Vector2(-240, 220)
	else:
		_set_docked(true, "STATION: KESTREL-HUB")
		if docking != null:
			docking.set_initial_docked("kestrel_hub")

	_on_metrics_updated(ship.metrics)
	_update_dynamic_hud()
	_rebuild_squad_hud()
	_push_log("SYSTEM", "Angedockt bei STATION: KESTREL-HUB! [B] Schiffs-Ausbau/Upgrades (nur im Dock), [E] Abdocken/Andocken, [G] Rot-Alarm.")

	if QaCapture.cli_trigger_damage:
		ship.trigger_test_explosion_and_damage()
		ship.trigger_test_mishap_emergency()
	if QaCapture.cli_start_inspection:
		ship.start_customs_inspection()
	if QaCapture.cli_lights_off:
		ship.grid.lights_off = true
		ship.queue_redraw()
	if QaCapture.cli_red_alert:
		ship.set_alert_mode("RED_ALERT")
	if QaCapture.cli_build_demo:
		_install_qa_build_demo()
	if QaCapture.cli_docking_demo and docking != null:
		docking.setup_demo_approach("kestrel_hub")
	if QaCapture.cli_jettison_demo and docking != null:
		docking.setup_jettison_demo()
	if QaCapture.cli_combat_demo and docking != null:
		docking.setup_combat_demo()
	if not QaCapture.cli_open_panel.is_empty():
		var idef := DataRegistry.get_by_id("interactables", QaCapture.cli_open_panel)
		if not idef.is_empty():
			var gp := ship.grid.find_tile_of_type(str(idef["tile_type"]))
			_tactile_overlay.open_tactile_panel(gp, idef)
	if QaCapture.cli_open_gfx:
		# QA: GRAFIK-&-RETRO-FX-Modal direkt beim Boot öffnen (Screenshot-Regression).
		_refresh_gfx_modal()
		_gfx_modal.visible = true


func _setup_world_lighting_and_bloom() -> void:
	# 1. Crisp Subtle HDR Glow / Bloom (no washed-out white clipping!)
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_intensity = 0.28
	env.glow_strength = 0.72
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.15
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	world_env.environment = env
	add_child(world_env)

	# 2. Atmospheric CanvasModulate (dynamically tracks Normal / Lights-Off / Red-Alert / Space!)
	world_modulate = CanvasModulate.new()
	world_modulate.color = Color(0.58, 0.64, 0.73, 1.0)
	add_child(world_modulate)

	# 3. 3D-Normal-Mapped Space Directional Sun (subtle inside deck, bold 3D bevel rim in Space Flight!)
	space_sun = DirectionalLight2D.new()
	space_sun.color = Color("#F5FAFF")
	space_sun.energy = 0.10
	space_sun.height = 0.60
	space_sun.rotation = deg_to_rad(-36.0)
	space_sun.range_z_min = -60
	space_sun.range_z_max = 35
	add_child(space_sun)

	# 4. Compact Atmospheric Space Station Beacons (glows around station dock without tinting nearby ship paint!)
	# M3.5: + Wrack-amber-Beacon & Planet-Blauhalo (Atmosphäre & Orientierung im Sektor).
	var radial := ShipEntity._build_radial_light_texture(128)
	for ct in _sector_contacts:
		var ctype := str(ct["type"])
		if ctype == "station" or ctype == "casino":
			var slt := PointLight2D.new()
			slt.texture = radial
			slt.position = ct["pos"]
			slt.color = Color("#A8EEFF") if ctype == "station" else Color("#FF9CD0")
			slt.energy = 0.42
			slt.texture_scale = 3.2
			slt.height = 80.0
			slt.range_z_min = -55
			slt.range_z_max = 32
			add_child(slt)
		elif ctype == "wreck":
			var wlt := PointLight2D.new()
			wlt.texture = radial
			wlt.position = ct["pos"]
			wlt.color = Color("#F2B134")
			wlt.energy = 0.30
			wlt.texture_scale = 2.4
			wlt.height = 70.0
			wlt.range_z_min = -55
			wlt.range_z_max = 32
			add_child(wlt)
		elif ctype == "planet":
			var plt := PointLight2D.new()
			plt.texture = radial
			plt.position = ct["pos"]
			plt.color = Color("#7CC4FF")
			plt.energy = 0.22
			plt.texture_scale = 5.5
			plt.height = 120.0
			plt.range_z_min = -60
			plt.range_z_max = 30
			add_child(plt)


func _build_sector_contacts() -> void:
	## M3: Sektor-Kontakte aus data/locations.json (Patrouillen fügt der DockingController
	## aus data/factions.json hinzu). Gleiche Dict-Struktur wie bisherige Hardcodes.
	_sector_contacts.clear()
	for loc in DataRegistry.get_list("locations"):
		var kind := str(loc.get("kind", "station"))
		var ctype := "station"
		match kind:
			"wreck":
				ctype = "wreck"
			"casino":
				ctype = "casino"
			"planet":
				ctype = "planet"
		var p_arr: Array = loc.get("sector_pos", [0, 0])
		_sector_contacts.append({
			"name": str(loc.get("name", "?")),
			"pos": Vector2(float(p_arr[0]), float(p_arr[1])),
			"type": ctype,
			"tex_key": str(loc.get("sprite_key", "")),
			"size": float(loc.get("sprite_size", 200.0)),
			"color": str(loc.get("color", "#22E3FF")),
			"profile_m": float(loc.get("profile_m", 800.0)),
			"angle": deg_to_rad(float(loc.get("initial_angle_deg", 0.0))),
			"location_id": str(loc.get("id", "")),
		})


func _load_sector_textures() -> void:
	for k in ["patrol_corvette", "station_kestrel_hub", "wreck_drift_04", "fortuna_rex"]:
		var t := PortraitRenderer.load_tex("res://assets/sprites/sector/%s.png" % k)
		if t != null:
			_sector_tex[k] = t


func _generate_starfield() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 424299
	for _i in range(280):
		_stars.append({
			"pos": Vector2(rng.randf_range(-3800, 3800), rng.randf_range(-2800, 2800)),
			"r": rng.randf_range(0.9, 2.4),
			"col": [Color("#CFE6FF"), Color("#7CC4FF"), Color("#FFE5B4"), Color("#8EA8C9")][rng.randi_range(0, 3)],
			"alpha": rng.randf_range(0.28, 0.85),
		})


func _is_flight_mode() -> bool:
	return current_zoom <= 0.95


func _setup_engine_audio_layout() -> void:
	# Triebwerke links/rechts (THRUSTER-Tiles + Aux-Booster) -> Stereo-Balance & Breite.
	var am := get_node_or_null("/root/AudioManager")
	if am == null or ship == null:
		return
	var el := ship.get_engine_layout()
	am.set_engine_layout(int(el.get("left", 1)), int(el.get("right", 1)))


var _last_audio_zoom_fraction: float = -1.0
var _last_audio_inside_fraction: float = -1.0


## v0.0.1.2 Playtest: dynamischer Sound je nach Zoom & Innenraum-Kontext:
## rausgezoomt => Fern-Hall (LPF + Reverb auf der Musik) + Raum-Ambience,
## reingezoomt (Innenraum) => Triebwerke nur noch tiefes Wummen (Lowpass).
func _update_audio_atmosphere() -> void:
	if ship == null:
		return
	# 0.0 = maximal reingezoomt (Innenraum), 1.0 = maximal rausgezoomt (Strategic View).
	var zoom_fraction := 1.0 - (current_zoom - 0.22) / (2.8 - 0.22)
	# 1.0 = Innenraum, 0.0 = Flug/Außen (Übergang 0.95x .. 1.15x).
	var inside_fraction := clampf((current_zoom - 0.95) / (1.15 - 0.95), 0.0, 1.0)
	# Nicht jeden Frame ins Audio reizen — erst bei spürbarer Änderung.
	if absf(zoom_fraction - _last_audio_zoom_fraction) < 0.01 \
			and absf(inside_fraction - _last_audio_inside_fraction) < 0.01:
		return
	_last_audio_zoom_fraction = zoom_fraction
	_last_audio_inside_fraction = inside_fraction
	var am := get_node_or_null("/root/AudioManager")
	if am == null:
		return
	am.set_zoom_atmosphere(zoom_fraction)
	am.set_ambient_level(zoom_fraction * (1.0 - inside_fraction * 0.85))
	am.set_engine_inside(inside_fraction)


func _process(delta: float) -> void:
	# M3: Patrouillen-Routen, Andock-Zustandsmaschine, Jettison-Pods & Zonen laufen
	# jetzt komplett im DockingController (Daten aus locations.json / factions.json).
	if not GameState.game_paused and docking != null:
		docking.step(delta)

	if Input.is_action_pressed("zoom_in"):
		target_zoom = clampf(target_zoom * (1.0 + delta * 1.8), 0.22, 2.8)
	if Input.is_action_pressed("zoom_out"):
		target_zoom = clampf(target_zoom * (1.0 - delta * 1.8), 0.22, 2.8)

	current_zoom = lerpf(current_zoom, target_zoom, clampf(delta * 10.0, 0.0, 1.0))
	cam.zoom = Vector2(current_zoom, current_zoom)
	ship.set_roof_alpha_from_zoom(current_zoom)
	_update_audio_atmosphere()

	var align_inside := bool(GameState.controls_config.get("auto_align_interior_camera", true))
	var desired_rot := ship.rotation if (align_inside and current_zoom >= 1.15) else 0.0
	cam.rotation = lerp_angle(cam.rotation, desired_rot, clampf(delta * 6.0, 0.0, 1.0))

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

	ship.step_flight(delta, _is_flight_mode(), get_global_mouse_position())
	# Auto-undock cleanly if player engages engines or autopilot while docked!
	if is_docked and (ship.thrust_active > 0.10 or ship.autopilot_active):
		if docking != null:
			docking.force_undock("Thruster")
		else:
			_set_docked(false, "")
			_push_log("DOCK", "Andockklammern gelöst — im freien Raum! Upgrades/Umbau wieder am nächsten Raumdock verfügbar.")

	# Smooth atmospheric lighting transition (Normal / Lights-Off / Red Alert / Space 3D-FX!)
	if world_modulate != null:
		world_modulate.color = world_modulate.color.lerp(ship.get_desired_world_ambient(), clampf(delta * 7.0, 0.0, 1.0))
	if space_sun != null:
		var deck_sun := 0.04 if (ship.grid.lights_off or ship.alert_mode == "RED_ALERT") else 0.12
		space_sun.energy = lerpf(deck_sun, 0.62, ship.roof_alpha)

	cam.global_position = ship.global_position + cam_pan_offset

	_update_hover_feedback()
	world_backdrop.queue_redraw()
	selection_overlay.queue_redraw()

	_hud_refresh_timer += delta
	if _hud_refresh_timer >= 0.25:
		_hud_refresh_timer = 0.0
		_update_dynamic_hud()


func _update_hover_feedback() -> void:
	## Playtest UX Fix #1: Clear Mouseover Highlights + Floating Tooltips on ALL interactive objects!
	if _tactile_overlay.visible or _controls_modal.visible or _gfx_modal.visible or _is_flight_mode():
		_clear_hover()
		return

	var mouse_world := get_global_mouse_position()
	var mouse_screen := get_viewport().get_mouse_position()
	var local_p := ship.to_local(mouse_world)
	var gp := ship.grid.local_to_tile(local_p)

	# Build-Mode Placement Tooltip (takes priority when building modules!)
	if not ship.build_module_id.is_empty():
		var mdef := DataRegistry.get_by_id("ship_modules", ship.build_module_id)
		var chk := ship.grid.can_place_module(ship.build_module_id, gp)
		ship.hover_tile = gp
		ship.queue_redraw()
		var col := "#3CE89E" if bool(chk["ok"]) else "#E63956"
		_show_tooltip("BAU-MODUS: %s (%d Cr)\n%s  |  [RMB/ESC] Abbrechen" % [str(mdef.get("name", "")), int(mdef.get("cost_credits", 0)), str(chk["reason"])], mouse_screen, col)
		return

	# 1. Check Crew / Bots / Passengers / Inspector under cursor
	var hit_unit: CrewUnit = null
	for u in ship.units:
		if u.global_position.distance_to(mouse_world) <= 20.0:
			hit_unit = u
			break

	if _hovered_unit != hit_unit:
		if _hovered_unit != null and is_instance_valid(_hovered_unit):
			_hovered_unit.hovered = false
			_hovered_unit.queue_redraw()
		_hovered_unit = hit_unit
		if _hovered_unit != null:
			_hovered_unit.hovered = true
			_hovered_unit.queue_redraw()

	if hit_unit != null:
		ship.hover_tile = Vector2i(-1, -1)
		var hint := ""
		if hit_unit.kind == CrewUnit.Kind.PASSENGER:
			if hit_unit.passenger_state == CrewUnit.PassengerState.WANDERING or hit_unit.passenger_state == CrewUnit.PassengerState.TAMPERING:
				hint = "%s (%s)\n[LMB] Zurück zum Platz schicken!" % [hit_unit.display_name, hit_unit.get_passenger_state_name()]
			elif hit_unit.passenger_state == CrewUnit.PassengerState.HOSTILE:
				hint = "%s [FEINDLICHER PIRAT!]\nSicherheits-Bots greifen ein!" % hit_unit.display_name
			else:
				hint = "%s (%s)%s" % [hit_unit.display_name, hit_unit.get_passenger_state_name(), "  •  GESUCHTER VIP (CROWD-COVER)" if hit_unit.is_wanted_vip else ""]
		elif hit_unit.kind == CrewUnit.Kind.BOT:
			hint = "%s [%s]\nProgramme: %s  |  [LMB] Auswählen" % [hit_unit.display_name, hit_unit.get_status_label(), ", ".join(hit_unit.programs)]
		elif hit_unit.kind == CrewUnit.Kind.CRITTER:
			hint = "Rost-Marder (FREI!)\nLenkt den Zoll-Inspektor ab!"
		else:
			hint = "%s [CAPTAIN]\n[WASD] Bewegen  |  [LMB] Auswählen" % hit_unit.display_name
		_show_tooltip(hint, mouse_screen, "#22E3FF")
		return

	# 2. Check Cargo Crate under cursor
	var crate := ship.grid.get_cargo_at(gp)
	if not crate.is_empty():
		var idef := DataRegistry.get_by_id("items", str(crate["item_id"]))
		var tag := "ILLEGAL!" if bool(idef.get("illegal", false)) else "LEGAL"
		if bool(idef.get("decoy", false)):
			tag = "KÖDER-WARE"
		var col := "#E63956" if tag == "ILLEGAL!" else ("#F2B134" if tag == "KÖDER-WARE" else "#3CE89E")
		ship.hover_tile = gp
		ship.hover_accent = Color(col)
		ship.queue_redraw()
		_show_tooltip("%s  [%s | %.0f kg]\n[LMB Ziehen] Umsetzen (Doppelboden / Geheimraum / Hardpoint)" % [str(idef.get("name", "Fracht")), tag, float(idef.get("mass_kg", 20))], mouse_screen, col)
		return

	# 3. Check Interactive Console / Door / Secret Wall / Cockpit / Bot Dock / Animal Cage!
	var inter := ship.grid.get_interactable_at(gp)
	if not inter.is_empty():
		var col := str(inter.get("accent_color", "#22E3FF"))
		ship.hover_tile = gp
		ship.hover_accent = Color(col)
		ship.queue_redraw()
		_show_tooltip("%s\n%s" % [str(inter.get("display_name", "Konsole")), str(inter.get("hover_hint", "[LMB] Öffnen"))], mouse_screen, col)
		return

	# 4. Check External Mag-Clamp Hardpoint
	var hp := ship.grid.get_hardpoint_at(gp)
	if not hp.is_empty():
		ship.hover_tile = gp
		ship.hover_accent = Color("#F2B134")
		ship.queue_redraw()
		_show_tooltip("Mag-Clamp Außen-Hardpoint (%s)\nSchwere Außen-Pods hierher ziehen (Scan-Schatten!)" % str(hp.get("side", "")).to_upper(), mouse_screen, "#F2B134")
		return

	_clear_hover()


func _clear_hover() -> void:
	if ship.hover_tile != Vector2i(-1, -1):
		ship.hover_tile = Vector2i(-1, -1)
		ship.queue_redraw()
	if _hovered_unit != null and is_instance_valid(_hovered_unit):
		_hovered_unit.hovered = false
		_hovered_unit.queue_redraw()
		_hovered_unit = null
	if _hover_tooltip_panel != null:
		_hover_tooltip_panel.visible = false


func _show_tooltip(text: String, screen_pos: Vector2, accent_hex: String) -> void:
	_hover_tooltip_lbl.text = text
	_hover_tooltip_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#091324", accent_hex, 1, 5, 0.94, accent_hex))
	_hover_tooltip_panel.visible = true
	var vp := get_viewport_rect().size
	var pos := screen_pos + Vector2(18, 18)
	pos.x = minf(pos.x, vp.x - 360.0)
	pos.y = minf(pos.y, vp.y - 84.0)
	_hover_tooltip_panel.position = pos


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F1:
			if _gfx_modal.visible:
				_gfx_modal.visible = false
			else:
				_controls_modal.visible = not _controls_modal.visible
			return
		if event.keycode == KEY_B:
			_toggle_build_bar()
			return
		if event.keycode == KEY_E:
			_toggle_dock_action()
			return
		if event.keycode == KEY_R:
			if docking != null:
				docking.request_rcs_brake()
			return
		if event.keycode == KEY_T:
			if docking != null:
				docking.request_tug()
			return
		if event.keycode == KEY_X:
			if docking != null:
				docking.skip_tug_express()
			return
		if event.keycode == KEY_J:
			if docking != null:
				docking.jettison_pod()
			return
		if event.keycode == KEY_C:
			cam_pan_offset = Vector2.ZERO
			return
		if event.keycode == KEY_ESCAPE:
			if not ship.build_module_id.is_empty():
				_select_build_module("")
			elif _build_bar.visible:
				_toggle_build_bar()
			elif _tactile_overlay.visible:
				_tactile_overlay.close_panel()
			elif _gfx_modal.visible:
				_gfx_modal.visible = false
			elif _controls_modal.visible:
				_controls_modal.visible = false
			elif _drawer_panel.visible:
				_drawer_panel.visible = false
			else:
				get_tree().quit(0)
			return

	if _tactile_overlay.visible:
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

	for g in range(1, 5):
		if event.is_action_pressed("squad_%d" % g):
			if Input.is_key_pressed(KEY_CTRL):
				_assign_selected_to_group(g)
			else:
				_select_group(g)
			return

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

	# 0. Active Ship-Build Mode: LMB installs the selected interior/external module!
	if not ship.build_module_id.is_empty():
		var res := ship.grid.place_module(ship.build_module_id, gp, true)
		_push_log("WERFT/BAU", str(res.get("reason", "")))
		if bool(res.get("ok", false)):
			ship._recompute_metrics()
			ship.queue_redraw()
			ship.roof_layer.queue_redraw()
			_update_dynamic_hud()
		return

	# 1. Clicking a wandering/tampering passenger sends them straight back to their seat!
	for u in ship.units:
		if u.kind == CrewUnit.Kind.PASSENGER and u.global_position.distance_to(mouse_world) <= 20.0:
			if u.passenger_state == CrewUnit.PassengerState.WANDERING or u.passenger_state == CrewUnit.PassengerState.TAMPERING:
				u.escort_passenger_to_seat(ship.captain_unit.display_name)
				_push_log("PASSAGIER", "%s wurde direkt zurück auf den Platz geschickt." % u.display_name)
				return

	# 2. Check Cargo Crate Drag-&-Drop
	var crate := ship.grid.get_cargo_at(gp)
	if not crate.is_empty():
		var item_def := DataRegistry.get_by_id("items", str(crate["item_id"]))
		var mass_kg := float(item_def.get("mass_kg", 25.0))
		var max_carry := GameState.get_captain_max_carry_kg()
		if mass_kg > max_carry and not _has_logistics_bot_selected():
			_push_log("TRAGLAST", "Zu schwer für Captain (%.0f kg > %.0f kg Max)! Wähle Logistik-Bot oder nutze 4 Arme." % [mass_kg, max_carry])
			ship.captain_unit.show_bubble("Zu schwer (%.0f kg)!" % mass_kg, 2.5)
			return
		ship.drag_cargo_uid = str(crate["uid"])
		ship.drag_hover_tile = gp
		ship.queue_redraw()
		return

	# 3. Check Interactive Console / Door / Secret Wall / Cockpit / Bot Dock / Cage -> Open Tactile Panel!
	var inter := ship.grid.get_interactable_at(gp)
	if not inter.is_empty():
		# Only open if not clicking directly on top of a crew unit to select it
		var clicked_crew := false
		for u in ship.units:
			if u.kind != CrewUnit.Kind.PASSENGER and u.global_position.distance_to(mouse_world) <= 14.0:
				clicked_crew = true
				break
		if not clicked_crew:
			_tactile_overlay.open_tactile_panel(gp, inter)
			EventBus.tactile_panel_requested.emit(gp, inter)
			return

	# 4. Otherwise start RTS Box-Select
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
			if u.kind == CrewUnit.Kind.PASSENGER or u.kind == CrewUnit.Kind.CRITTER:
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
	if not ship.build_module_id.is_empty():
		_select_build_module("")
		return
	var mouse_world := get_global_mouse_position()
	if _is_flight_mode():
		ship.set_autopilot_waypoint(mouse_world)
		_push_log("FLUG", "Pilot-Bot-Kurs gesetzt! Du kannst zuschauen oder reinzoomen und an Bord arbeiten.")
		return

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
			ship.job_board.post_job("REPAIR_TILE", target_gp, 18.0, {"grid_pos": target_gp})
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
		if u.selected and u.kind != CrewUnit.Kind.PASSENGER and u.kind != CrewUnit.Kind.CRITTER:
			u.squad_group = g
			u.queue_redraw()
			count += 1
	_push_log("RTS", "%d Einheit(en) Gruppe [%d] zugewiesen." % [count, g])
	_rebuild_squad_hud()


func _select_group(g: int) -> void:
	var found := 0
	for u in ship.units:
		u.selected = (u.squad_group == g and u.kind != CrewUnit.Kind.PASSENGER and u.kind != CrewUnit.Kind.CRITTER)
		if u.selected:
			found += 1
		u.queue_redraw()
	if found > 0:
		_push_log("RTS", "Gruppe [%d] ausgewählt (%d Einheiten)." % [g, found])
	_rebuild_squad_hud()


func _set_selected_stance(stance: String) -> void:
	_active_stance = stance
	for u in ship.units:
		if u.selected and u.kind != CrewUnit.Kind.PASSENGER and u.kind != CrewUnit.Kind.CRITTER:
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
	## Deep Midnight-Blue Sector Starfield + Subtle Neo-Noir Nebula + Sensor Bubble + REAL Sector Ship Sprites!
	var center := ship.global_position

	# 1. Subtle deep-space cosmic nebula halos (NO brown/mud — pure midnight cyan/indigo!)
	world_backdrop.draw_circle(Vector2(600, -400), 900.0, Color(0.06, 0.22, 0.38, 0.14))
	world_backdrop.draw_circle(Vector2(-850, 500), 820.0, Color(0.14, 0.10, 0.30, 0.14))
	world_backdrop.draw_circle(Vector2(1650, 750), 960.0, Color(0.30, 0.08, 0.26, 0.10))

	# 2. Crisp Starfield
	for st in _stars:
		var c: Color = st["col"]
		c.a = float(st["alpha"])
		world_backdrop.draw_circle(st["pos"], float(st["r"]), c)

	# 3. Clean Tactical Coordinate Grid
	var grid_step := 256.0
	var extent := 4200.0
	var start_x: float = floorf((center.x - extent) / grid_step) * grid_step
	var start_y: float = floorf((center.y - extent) / grid_step) * grid_step
	var grid_col := Color(0.09, 0.16, 0.28, 0.55)

	var x: float = start_x
	while x <= center.x + extent:
		world_backdrop.draw_line(Vector2(x, center.y - extent), Vector2(x, center.y + extent), grid_col, 1.0)
		x += grid_step
	var y: float = start_y
	while y <= center.y + extent:
		world_backdrop.draw_line(Vector2(center.x - extent, y), Vector2(center.x + extent, y), grid_col, 1.0)
		y += grid_step

	# 4. Sensor-Gated Visibility Bubble (dashed/crisp cyan ring like Style A!)
	var sensor_r := float(ship.metrics.get("sensor_strength_m", 1200.0))
	world_backdrop.draw_circle(center, sensor_r, Color(0.13, 0.89, 1.0, 0.045))
	world_backdrop.draw_arc(center, sensor_r, 0.0, TAU, 96, Color(0.13, 0.89, 1.0, 0.60), 2.5)
	world_backdrop.draw_arc(center, sensor_r * 1.75, 0.0, TAU, 96, Color(0.95, 0.69, 0.2, 0.22), 1.5)

	var font := UiThemeFactory.get_mono_font()
	var lbl_sz := int(clampf(13.0 / maxf(0.24, current_zoom), 13.0, 28.0))
	world_backdrop.draw_string(font, center + Vector2(sensor_r * 0.48, -sensor_r * 0.72), "SENSOR-RADIUS: %.0f m (MK-I)" % sensor_r, HORIZONTAL_ALIGNMENT_LEFT, -1, lbl_sz, Color("#22E3FF"))

	# 5. Autopilot Waypoint Curve
	if ship.autopilot_active:
		world_backdrop.draw_line(center, ship.autopilot_target, Color(0.13, 0.89, 1.0, 0.82), 2.8)
		world_backdrop.draw_arc(ship.autopilot_target, 22.0, 0, TAU, 24, Color("#22E3FF"), 2.6)
		world_backdrop.draw_string(font, ship.autopilot_target + Vector2(28, 6), "PILOT-BOT ZIEL", HORIZONTAL_ALIGNMENT_LEFT, -1, lbl_sz, Color("#22E3FF"))

	# 6. Sector Contacts: REAL Nano Banana Ship/Station Sprites inside Sensor Bubble, Amber Radar Blips outside!
	for ct in _sector_contacts:
		var pos: Vector2 = ct["pos"]
		var dist := center.distance_to(pos)
		var col := Color(str(ct["color"]))
		if dist <= sensor_r:
			var ang := float(ct.get("angle", 0.0))
			if str(ct["type"]) == "patrol":
				var cone_range := float(ct.get("cone_range", 360.0))
				var cone_half := float(ct.get("cone_half", 0.35))
				var pursuing := bool(ct.get("pursuit", false))
				var cone_col := Color(0.95, 0.25, 0.30, 0.34) if pursuing else Color(0.9, 0.22, 0.34, 0.20)
				var cone := PackedVector2Array([
					pos,
					pos + Vector2(cone_range, 0).rotated(ang - cone_half),
					pos + Vector2(cone_range, 0).rotated(ang + cone_half),
				])
				world_backdrop.draw_colored_polygon(cone, cone_col)
				world_backdrop.draw_polyline(PackedVector2Array([cone[0], cone[1], cone[2], cone[0]]), Color(0.9, 0.22, 0.34, 0.75 if pursuing else 0.55), 1.5)
				if pursuing:
					world_backdrop.draw_string(font, pos + Vector2(30, 28), "! VERFOLGUNG !", HORIZONTAL_ALIGNMENT_LEFT, -1, lbl_sz, Color("#FF3E56"))

			var tex: Texture2D = _sector_tex.get(str(ct.get("tex_key", "")))
			var sz := float(ct.get("size", 160.0))
			if tex != null:
				world_backdrop.draw_set_transform(pos, ang, Vector2.ONE)
				world_backdrop.draw_texture_rect(tex, Rect2(-sz * 0.5, -sz * 0.5, sz, sz), false)
				world_backdrop.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			else:
				world_backdrop.draw_arc(pos, 26.0, 0, TAU, 24, col, 2.5)
			world_backdrop.draw_string(font, pos + Vector2(sz * 0.45, -sz * 0.25), "%s (%.0fm)" % [str(ct["name"]), dist], HORIZONTAL_ALIGNMENT_LEFT, -1, lbl_sz, col)
		elif dist <= sensor_r * 2.1:
			world_backdrop.draw_arc(pos, 26.0, 0, TAU, 20, Color(0.95, 0.69, 0.2, 0.62), 2.2)
			world_backdrop.draw_circle(pos, 8.0, Color("#F2B134"))
			world_backdrop.draw_string(font, pos + Vector2(32, 6), "UNBEKANNTER KONTAKT (%.0fm)" % dist, HORIZONTAL_ALIGNMENT_LEFT, -1, lbl_sz, Color(0.95, 0.69, 0.2, 0.88))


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
	root.theme = UiThemeFactory.build_global_theme()
	_hud_layer.add_child(root)

	# --- COMPACT SLEEK TOP BAR (Playtest UX Fix #2: Clean & Uncluttered!) ---
	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 14
	top.offset_right = -14
	top.offset_top = 10
	top.offset_bottom = 56
	top.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0B1426", "#22E3FF", 1, 5, 0.92))
	root.add_child(top)

	var thbox := HBoxContainer.new()
	thbox.add_theme_constant_override("separation", 14)
	top.add_child(thbox)

	_brand_lbl = Label.new()
	_brand_lbl.text = "◈ FREEPORT VECTOR // %s" % ship.grid.ship_name.to_upper()
	UiThemeFactory.style_header_label(_brand_lbl, 14, "#22E3FF")
	thbox.add_child(_brand_lbl)

	_zoom_mode_lbl = Label.new()
	UiThemeFactory.style_mono_label(_zoom_mode_lbl, 12, "#F2B134")
	thbox.add_child(_zoom_mode_lbl)

	_top_status_lbl = Label.new()
	_top_status_lbl.text = "STANDBY (IM SEKTOR)"
	UiThemeFactory.style_mono_label(_top_status_lbl, 12, "#3CE89E")
	thbox.add_child(_top_status_lbl)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thbox.add_child(sp)

	_telemetry_pill_lbl = Label.new()
	UiThemeFactory.style_mono_label(_telemetry_pill_lbl, 12, "#CFE2F5")
	thbox.add_child(_telemetry_pill_lbl)

	_transponder_btn = Button.new()
	_transponder_btn.pressed.connect(func(): GameState.set_transponder(not GameState.transponder_active); _update_dynamic_hud())
	thbox.add_child(_transponder_btn)

	_dock_status_btn = Button.new()
	_dock_status_btn.pressed.connect(_toggle_dock_action)
	thbox.add_child(_dock_status_btn)

	_build_toggle_btn = Button.new()
	_build_toggle_btn.text = "⚒ BAUEN [B]"
	UiThemeFactory.style_button(_build_toggle_btn, false, "#3CE89E")
	_build_toggle_btn.pressed.connect(_toggle_build_bar)
	thbox.add_child(_build_toggle_btn)

	_drawer_toggle_btn = Button.new()
	_drawer_toggle_btn.text = "☰ SCHIFFSVERWALTUNG"
	UiThemeFactory.style_button(_drawer_toggle_btn, false, "#22E3FF")
	_drawer_toggle_btn.pressed.connect(func():
		_drawer_panel.visible = not _drawer_panel.visible
		UiThemeFactory.style_button(_drawer_toggle_btn, _drawer_panel.visible, "#22E3FF")
	)
	thbox.add_child(_drawer_toggle_btn)

	var ctrl_btn := Button.new()
	ctrl_btn.text = "[F1] STEUERUNG"
	UiThemeFactory.style_button(ctrl_btn, false, "#8AA1BC")
	ctrl_btn.pressed.connect(func(): _controls_modal.visible = not _controls_modal.visible)
	thbox.add_child(ctrl_btn)

	# --- DYNAMIC CUSTOMS INSPECTION BANNER (Visible ONLY when Inspector is active!) ---
	_insp_banner = PanelContainer.new()
	_insp_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_insp_banner.offset_left = -280
	_insp_banner.offset_right = 280
	_insp_banner.offset_top = 64
	_insp_banner.offset_bottom = 148
	_insp_banner.visible = false
	_insp_banner.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#1A1324", "#F2B134", 2, 6, 0.94, "#F2B134"))
	root.add_child(_insp_banner)

	var ivb := VBoxContainer.new()
	ivb.add_theme_constant_override("separation", 5)
	_insp_banner.add_child(ivb)

	var ih := HBoxContainer.new()
	_insp_status_lbl = Label.new()
	_insp_status_lbl.text = "ZOLL-INSPEKTION AKTIV"
	UiThemeFactory.style_header_label(_insp_status_lbl, 13, "#F2B134")
	ih.add_child(_insp_status_lbl)
	var isp := Control.new()
	isp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ih.add_child(isp)
	_insp_vals_lbl = Label.new()
	UiThemeFactory.style_mono_label(_insp_vals_lbl, 12, "#EAF2FA")
	ih.add_child(_insp_vals_lbl)
	ivb.add_child(ih)

	var m_row1 := HBoxContainer.new()
	var l1 := Label.new()
	l1.text = "FORTSCHRITT"
	l1.custom_minimum_size = Vector2(96, 0)
	UiThemeFactory.style_mono_label(l1, 11, "#22E3FF")
	m_row1.add_child(l1)
	_insp_prog_meter = SegmentedMeter.new()
	_insp_prog_meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_insp_prog_meter.custom_minimum_size = Vector2(0, 14)
	m_row1.add_child(_insp_prog_meter)
	ivb.add_child(m_row1)

	var m_row2 := HBoxContainer.new()
	var l2 := Label.new()
	l2.text = "VERDACHT"
	l2.custom_minimum_size = Vector2(96, 0)
	UiThemeFactory.style_mono_label(l2, 11, "#E63956")
	m_row2.add_child(l2)
	_insp_sus_meter = SegmentedMeter.new()
	_insp_sus_meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_insp_sus_meter.custom_minimum_size = Vector2(0, 14)
	m_row2.add_child(_insp_sus_meter)
	ivb.add_child(m_row2)

	# --- LEFT SLEEK SQUAD HUD (Matching Locked Style D Card Aesthetics!) ---
	var left_panel := PanelContainer.new()
	left_panel.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	left_panel.offset_left = 14
	left_panel.offset_right = 292
	left_panel.offset_top = 68
	left_panel.offset_bottom = -86
	left_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0B1426", "#234166", 1, 6, 0.86))
	root.add_child(left_panel)

	var lvbox := VBoxContainer.new()
	lvbox.add_theme_constant_override("separation", 7)
	left_panel.add_child(lvbox)

	var sq_title := Label.new()
	sq_title.text = "CREW-SQUAD // GRUPPEN 1-4"
	UiThemeFactory.style_header_label(sq_title, 12, "#22E3FF")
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
	od_btn.text = "STIM-OVERDRIVE (+45%)"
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

	# --- COLLAPSIBLE RIGHT DRAWER (Playtest UX Fix #2: Livery, Bot Slots & M2 Scenarios Tucked Away!) ---
	_drawer_panel = PanelContainer.new()
	_drawer_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_drawer_panel.offset_left = -326
	_drawer_panel.offset_right = -14
	_drawer_panel.offset_top = 64
	_drawer_panel.offset_bottom = 620
	_drawer_panel.visible = false # HIDDEN BY DEFAULT so screen stays crystal clear!
	_drawer_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0B1426", "#22E3FF", 1, 6, 0.95, "#22E3FF"))
	root.add_child(_drawer_panel)

	var dscroll := ScrollContainer.new()
	dscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_drawer_panel.add_child(dscroll)

	var dvbox := VBoxContainer.new()
	dvbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dvbox.add_theme_constant_override("separation", 8)
	dscroll.add_child(dvbox)

	var dt_lbl := Label.new()
	dt_lbl.text = "SCHIFFSVERWALTUNG (NUR IM DOCK)"
	UiThemeFactory.style_header_label(dt_lbl, 13, "#22E3FF")
	dvbox.add_child(dt_lbl)

	# M3.5: Debug-/Szenario-Trigger (Inspektion, Pirat, Rot-Alarm, Explosion, Mishap)
	# wurden entfernt — alle Playstates werden spielerisch erreicht:
	# Patrouillen-Abfang -> Inspektion, feindliche Piraten -> Rot-Alarm, Jettison -> [J].
	# Im Drawer bleibt nur die diagnostische Schiffsverwaltung (Hangar/Reparatur/Lackierung).

	# Bot Program-Slot Quick Editor (moved into drawer!)
	_bot_slot_box = VBoxContainer.new()
	_bot_slot_box.add_theme_constant_override("separation", 5)
	dvbox.add_child(_bot_slot_box)

	# Dock-Only Shipyard Status Banner (Upgrades, Ship Switch, Repair & Paint ONLY when docked!)
	_dock_drawer_banner = Label.new()
	_dock_drawer_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiThemeFactory.style_mono_label(_dock_drawer_banner, 11, "#3CE89E")
	dvbox.add_child(_dock_drawer_banner)

	# Ship Hangar Switcher (3 Distinct Playable Ships — Dock Only!)
	var sh_title := Label.new()
	sh_title.text = "SCHIFFS-HANGAR (NUR IM RAUMDOCK):"
	UiThemeFactory.style_mono_label(sh_title, 11, "#F2B134")
	dvbox.add_child(sh_title)

	for sh_def in DataRegistry.get_list("ships"):
		var sh_id := str(sh_def["id"])
		var sb := Button.new()
		sb.text = "%s (%s)" % [str(sh_def["name"]), str(sh_def.get("ship_class", "")).substr(0, 18)]
		sb.pressed.connect(func(): _switch_active_ship(sh_id))
		dvbox.add_child(sb)
		_ship_switch_btns[sh_id] = sb
	_refresh_ship_switch_buttons()

	_repair_btn = Button.new()
	_repair_btn.text = "WERFT-REPARATUR (ALLE SCHÄDEN, -250 Cr)"
	UiThemeFactory.style_button(_repair_btn, false, "#3CE89E")
	_repair_btn.pressed.connect(func():
		if not _require_docked("Werft-Reparatur"):
			return
		var cnt := ship.grid.repair_all_damage()
		if cnt > 0 and GameState.credits >= 250:
			GameState.credits -= 250
			_push_log("WERFT", "%d Hüllenschäden im Dock komplett repariert (-250 Cr)." % cnt)
		else:
			_push_log("WERFT", "Keine aktiven Hüllenschäden vorhanden.")
		ship.queue_redraw()
		_update_dynamic_hud()
	)
	dvbox.add_child(_repair_btn)

	# Ship Paint Livery Switcher (Strictly Dock Only!)
	var liv_title := Label.new()
	liv_title.text = "SCHIFFS-LACKIERUNG (NUR IM RAUMDOCK):"
	UiThemeFactory.style_mono_label(liv_title, 11, "#7EA6C9")
	dvbox.add_child(liv_title)

	for liv in DataRegistry.get_list("palette_clean", "liveries"):
		var lid := str(liv["id"])
		var lb := Button.new()
		lb.text = str(liv["name"])
		lb.pressed.connect(func():
			if not _require_docked("Schiffs-Lackierung"):
				return
			GameState.set_livery(lid)
			_refresh_livery_buttons()
		)
		dvbox.add_child(lb)
		_livery_btns[lid] = lb
	_refresh_livery_buttons()

	# --- LIVE SHIP-BUILD / MODULE OUTFITTING BAR ([B] KEY!) ---
	_build_bar = PanelContainer.new()
	_build_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_build_bar.offset_left = 304
	_build_bar.offset_right = -14
	_build_bar.offset_top = -178
	_build_bar.offset_bottom = -82
	_build_bar.visible = false
	_build_bar.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#091527", "#3CE89E", 2, 6, 0.95, "#3CE89E"))
	root.add_child(_build_bar)

	var bbar_v := VBoxContainer.new()
	bbar_v.add_theme_constant_override("separation", 5)
	_build_bar.add_child(bbar_v)
	var bbar_h := HBoxContainer.new()
	var bbar_lbl := Label.new()
	bbar_lbl.text = "⚒ SCHIFFS-AUSBAU & AUSSEN-MODULE  (Klick auf Modul → Klick auf Deck / Mag-Clamp Hardpoint!)"
	UiThemeFactory.style_header_label(bbar_lbl, 12, "#3CE89E")
	bbar_h.add_child(bbar_lbl)
	var bsp := Control.new()
	bsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bbar_h.add_child(bsp)
	var bclose := Button.new()
	bclose.text = "FERTIG [ESC]"
	UiThemeFactory.style_button(bclose, false, "#E63956")
	bclose.pressed.connect(_toggle_build_bar)
	bbar_h.add_child(bclose)
	bbar_v.add_child(bbar_h)

	var bscroll := ScrollContainer.new()
	bscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bbar_v.add_child(bscroll)
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 6)
	bscroll.add_child(brow)

	for mdef in DataRegistry.get_list("ship_modules"):
		var mid := str(mdef["id"])
		var is_ext := str(mdef.get("slot_type", "")) == "EXTERNAL_HARDPOINT"
		var btn := Button.new()
		btn.text = "%s\n%d Cr  [%s]" % [str(mdef["name"]).substr(0, 20), int(mdef["cost_credits"]), "AUSSEN" if is_ext else "INNEN"]
		btn.tooltip_text = str(mdef.get("desc", ""))
		btn.custom_minimum_size = Vector2(158, 48)
		UiThemeFactory.style_button(btn, false, "#F2B134" if is_ext else "#3CE89E")
		btn.pressed.connect(func(): _select_build_module(mid))
		brow.add_child(btn)
		_build_btns[mid] = btn

	# --- SECTOR STATION DOCKING PROMPT ([E] ANDOCKEN!) ---
	_dock_prompt_panel = PanelContainer.new()
	_dock_prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_dock_prompt_panel.offset_left = -220
	_dock_prompt_panel.offset_right = 220
	_dock_prompt_panel.offset_top = -142
	_dock_prompt_panel.offset_bottom = -88
	_dock_prompt_panel.visible = false
	_dock_prompt_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0B1D33", "#F2B134", 2, 6, 0.96, "#F2B134"))
	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 10)
	_dock_prompt_panel.add_child(dh)
	_dock_prompt_lbl = Label.new()
	_dock_prompt_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_header_label(_dock_prompt_lbl, 13, "#F2B134")
	dh.add_child(_dock_prompt_lbl)
	var dbtn := Button.new()
	dbtn.text = "[E] DOCK ÖFFNEN"
	UiThemeFactory.style_cta_button(dbtn, "#F2B134", "#FFE08A")
	dbtn.pressed.connect(_open_dock_menu)
	dh.add_child(dbtn)
	root.add_child(_dock_prompt_panel)

	# --- COMPACT BOTTOM STATUS & LOG BAR ---
	var bottom := PanelContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 14
	bottom.offset_right = -14
	bottom.offset_top = -74
	bottom.offset_bottom = -10
	bottom.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0B1426", "#234166", 1, 5, 0.90))
	root.add_child(bottom)

	var bvbox := VBoxContainer.new()
	bvbox.add_theme_constant_override("separation", 3)
	bottom.add_child(bvbox)
	var keys_lbl := Label.new()
	keys_lbl.text = "MAUSRAD: Zoom & Holo-Dach   |   LMB: Konsolen / Fracht / Box-Select   |   RMB: Squad / Pilot-Bot   |   B: Ausbau (Dock)   |   E: Andocken/Abbrechen   |   R: Drift-Bremse   |   T: Schlepper   |   X: Schnelldock   |   J: Pod abwerfen"
	UiThemeFactory.style_mono_label(keys_lbl, 11, "#22E3FF")
	bvbox.add_child(keys_lbl)

	_log_lbl = Label.new()
	UiThemeFactory.style_mono_label(_log_lbl, 12, "#EAF2FA")
	bvbox.add_child(_log_lbl)

	# --- FLOATING MOUSEOVER TOOLTIP (Playtest UX Fix #1!) ---
	_hover_tooltip_panel = PanelContainer.new()
	_hover_tooltip_panel.visible = false
	_hover_tooltip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover_tooltip_lbl = Label.new()
	_hover_tooltip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiThemeFactory.style_mono_label(_hover_tooltip_lbl, 12, "#EAF2FA")
	_hover_tooltip_panel.add_child(_hover_tooltip_lbl)
	root.add_child(_hover_tooltip_panel)

	# --- TACTILE CONSOLE & INSPECTION DIALOG OVERLAY (M2!) ---
	_tactile_overlay = TactilePanelOverlay.new()
	root.add_child(_tactile_overlay)

	# --- CONTROLS & GAMEPAD SETTINGS MODAL (F1) ---
	_controls_modal = _build_controls_modal()
	_controls_modal.visible = false
	root.add_child(_controls_modal)

	# --- GFX & RETRO-FX MODAL (80er/90er-Look; wird aus dem F1-Modal geöffnet) ---
	_gfx_modal = _build_gfx_modal()
	_gfx_modal.visible = false
	root.add_child(_gfx_modal)

	# --- FREEPORT FM RADIO WIDGET (M3: AudioManager-Verdrahtung über /root/AudioManager) ---
	var radio := RadioWidget.new()
	radio.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	radio.offset_left = -316
	radio.offset_right = -14
	radio.offset_top = -260
	radio.offset_bottom = -184
	root.add_child(radio)


func _build_controls_modal() -> PanelContainer:
	var modal := PanelContainer.new()
	modal.set_anchors_preset(Control.PRESET_CENTER)
	modal.offset_left = -290
	modal.offset_right = 290
	modal.offset_top = -230
	modal.offset_bottom = 230
	modal.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0B1426", "#22E3FF", 2, 7, 0.97, "#22E3FF"))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	modal.add_child(vb)

	var h := Label.new()
	h.text = "STEUERUNG & CONTROLLER-EINSTELLUNGEN [F1]"
	UiThemeFactory.style_header_label(h, 15, "#22E3FF")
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

	# GFX & Retro-FX (Downscale, Scanlines, Farbtiefe, …) — eigenes Modal.
	_gfx_open_btn = Button.new()
	_gfx_open_btn.text = "GRAFİK & RETRO-FX: %s  [Öffnet Bildschirmeinstellungen — 80er/90er-Look]" % _gfx_preset_label()
	UiThemeFactory.style_button(_gfx_open_btn, true, "#F2B134")
	_gfx_open_btn.pressed.connect(func():
		_refresh_gfx_modal()
		_controls_modal.visible = false
		_gfx_modal.visible = true
	)
	vb.add_child(_gfx_open_btn)

	var gp_info := Label.new()
	gp_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiThemeFactory.style_mono_label(gp_info, 12, "#EAF2FA")
	gp_info.text = """GAMEPAD / CONTROLLER (IM INPUTMAP AKTIV):
• Linker Stick: Captain bewegen (Nah) / Schub & Strafen (Flug)
• Rechter Stick / RT: RCS-Strafen & Hauptschub-Boost
• LB / RB: Nahtlos Raus- & Reinzoomen (Holo-Dach automatisch!)
• D-Pad: RTS Squad-Gruppen 1–4  |  Start: Taktik-Pause  |  Y: Geheimfächer

MAUS & TASTATUR (M2 INTERAKTION):
• Mouseover + LMB auf Konsole / Tür / Cockpit / Bot-Dock / Käfig: Taktiles Detail-Panel!
• LMB auf wandernden Passagier: Zurück zum Platz schicken
• LMB-Ziehen auf Fracht: Umladen in Doppelboden, Geheimraum oder Mag-Clamp"""
	vb.add_child(gp_info)

	# M3.5: CharGen-Return dezent hier unterm Debug-Fluch (kein Drawer-/Szenario-Button mehr).
	var cg_small := Button.new()
	cg_small.text = "ZURÜCK ZUM CHARAKTER-GENERATOR (EXPERIMENTELL)"
	UiThemeFactory.style_button(cg_small, false, "#5A6E85")
	cg_small.add_theme_font_size_override("font_size", 11)
	cg_small.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/ui/char_gen.tscn"))
	vb.add_child(cg_small)

	var close_b := Button.new()
	close_b.text = "SCHLIESSEN"
	UiThemeFactory.style_cta_button(close_b)
	close_b.pressed.connect(func(): modal.visible = false)
	vb.add_child(close_b)
	return modal


# ---------------------------------------------------------------------------
# GFX & RETRO-FX MODAL (80er/90er-Look) — gesteuert über GameState.gfx_config
# & den RetroFx-Autoload (Vollbild-Shader über allen Szenen).
# ---------------------------------------------------------------------------

const GFX_PRESET_LABELS: Dictionary = {
	"clean": "CLEAN (HD)",
	"amiga": "AMIGA 500",
	"crt": "CRT 80S",
	"pixel90s": "PIXEL 90S",
}

## Zyklische Werte je Config-Key (Reihenfolge == Label-Index in GFX_CYCLE_LABELS).
const GFX_CYCLE_VALUES: Dictionary = {
	"pixel_downscale": [1.0, 2.0, 3.0, 4.0],
	"scanlines": [0.0, 0.2, 0.45],
	"color_steps": [0.0, 5.0, 7.0],
	"dither": [0.0, 0.35, 0.7],
	"vignette": [0.0, 0.3],
	"aberration": [0.0, 0.7, 1.5],
	"curvature": [0.0, 0.02, 0.05],
}

const GFX_CYCLE_LABELS: Dictionary = {
	"pixel_downscale": ["DOWNSCALE: AUS", "DOWNSCALE: 2x PIXEL", "DOWNSCALE: 3x PIXEL", "DOWNSCALE: 4x PIXEL"],
	"scanlines": ["SCANLINES: AUS", "SCANLINES: SANFT", "SCANLINES: STRK"],
	"color_steps": ["FARBTIEFE: AUS (32 BIT)", "FARBTIEFE: 8-BIT-LIKE", "FARBTIEFE: 16-BIT-LIKE"],
	"dither": ["DITHERING: AUS", "DITHERING: SANFT", "DITHERING: STARK"],
	"vignette": ["VIGNETTE: AUS", "VIGNETTE: AN"],
	"aberration": ["CHROMA-VERSATZ: AUS", "CHROMA-VERSATZ: SANFT", "CHROMA-VERSATZ: STARK"],
	"curvature": ["CRT-KRÜMMUNG: AUS", "CRT-KRÜMMUNG: SUBTIL", "CRT-KRÜMMUNG: STARK"],
}

const GFX_CYCLE_ORDER: Array = ["pixel_downscale", "scanlines", "color_steps", "dither", "vignette", "aberration", "curvature"]


func _build_gfx_modal() -> PanelContainer:
	var modal := PanelContainer.new()
	modal.set_anchors_preset(Control.PRESET_CENTER)
	modal.offset_left = -330
	modal.offset_right = 330
	modal.offset_top = -252
	modal.offset_bottom = 252
	modal.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0B1426", "#F2B134", 2, 7, 0.97, "#F2B134"))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 7)
	modal.add_child(vb)

	var h := Label.new()
	h.text = "GRAFİK & RETRO-FX — 80ER/90ER LOOK"
	UiThemeFactory.style_header_label(h, 15, "#F2B134")
	vb.add_child(h)

	var info := Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiThemeFactory.style_mono_label(info, 11, "#EAF2FA")
	info.text = "Fertige Looks oder Feinschliff: Downscale (Pixel-Look), Scanlines, Farbtiefe + geordnetes Dithering (Amiga/DOS-Style), Vignette, Chroma-Versatz & CRT-Krümmung. Wirkt in ALLEN Szenen (Intro, CharGen, Welt). Default CLEAN = unangetasteter HD-Look."
	vb.add_child(info)

	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 6)
	vb.add_child(prow)
	for pid in ["clean", "amiga", "crt", "pixel90s"]:
		prow.add_child(_make_gfx_preset_button(String(pid)))

	for key in GFX_CYCLE_ORDER:
		vb.add_child(_make_gfx_cycle_button(String(key)))

	var close_b := Button.new()
	close_b.text = "SCHLIESSEN"
	UiThemeFactory.style_cta_button(close_b)
	close_b.pressed.connect(func(): modal.visible = false)
	vb.add_child(close_b)
	return modal


func _make_gfx_preset_button(pid: String) -> Button:
	var b := Button.new()
	b.name = "preset_" + pid
	b.text = String(GFX_PRESET_LABELS.get(pid, pid.to_upper()))
	UiThemeFactory.style_button(b, false, "#F2B134")
	b.pressed.connect(func():
		GameState.apply_gfx_preset(pid)
		_refresh_gfx_modal()
	)
	return b


func _make_gfx_cycle_button(key: String) -> Button:
	var b := Button.new()
	b.set_meta("gfx_key", key)
	UiThemeFactory.style_button(b, false, "#22E3FF")
	b.add_theme_font_size_override("font_size", 12)
	b.pressed.connect(func(): _cycle_gfx_value(key, GFX_CYCLE_VALUES[key]))
	_gfx_cycle_buttons.append(b)
	return b


func _cycle_gfx_value(key: String, values: Array) -> void:
	var cur := float(GameState.gfx_config.get(key, values[0]))
	var idx := values.size() - 1
	for i in values.size():
		if is_equal_approx(float(values[i]), cur):
			idx = i
			break
	# Feinschliff außerhalb eines Presets => Preset-Tag auf "custom".
	GameState.gfx_config["preset"] = "custom"
	GameState.update_gfx_config(key, float(values[(idx + 1) % values.size()]))
	_refresh_gfx_modal()


func _refresh_gfx_modal() -> void:
	var cur_preset := str(GameState.gfx_config.get("preset", "clean"))
	if _gfx_modal != null:
		for pid in ["clean", "amiga", "crt", "pixel90s"]:
			var pb := _gfx_modal.find_child("preset_" + pid, true, false) as Button
			if pb != null:
				UiThemeFactory.style_button(pb, cur_preset == pid, "#F2B134")
	for b in _gfx_cycle_buttons:
		var key := String(b.get_meta("gfx_key"))
		var values: Array = GFX_CYCLE_VALUES[key]
		var labels: Array = GFX_CYCLE_LABELS[key]
		var cur := float(GameState.gfx_config.get(key, values[0]))
		var idx := 0
		for i in values.size():
			if is_equal_approx(float(values[i]), cur):
				idx = i
				break
		b.text = String(labels[idx])
		UiThemeFactory.style_button(b, idx > 0, "#22E3FF")
	if _gfx_open_btn != null:
		_gfx_open_btn.text = "GRAFİK & RETRO-FX: %s  [Öffnet Bildschirmeinstellungen — 80er/90er-Look]" % _gfx_preset_label()


func _gfx_preset_label() -> String:
	var pid := str(GameState.gfx_config.get("preset", "clean"))
	if pid == "custom":
		return "EIGENE EINSTELLUNGEN"
	return String(GFX_PRESET_LABELS.get(pid, pid.to_upper()))


func _on_inspection_started(insp_name: String, void_warning: bool) -> void:
	_insp_banner.visible = true
	_insp_status_lbl.text = "%s — %s" % [insp_name.to_upper(), "HOHLRAUM-ALARM!" if void_warning else "KONTROLLE LÄUFT"]


func _on_inspection_updated(prog: float, sus: float, status_text: String) -> void:
	if not _insp_banner.visible and prog < 100.0:
		_insp_banner.visible = true
	_insp_status_lbl.text = "ZOLL-INSPEKTION // " + status_text.to_upper()
	_insp_vals_lbl.text = "PROG %3.0f%%  |  VERDACHT %3.0f%%" % [prog, sus]
	_insp_prog_meter.set_values(roundi(prog / 5.0), 20, Color("#22E3FF"))
	var scol := Color("#3CE89E") if sus < 35.0 else (Color("#F2B134") if sus < 70.0 else Color("#E63956"))
	_insp_sus_meter.set_values(roundi(sus / 5.0), 20, scol)


func _on_inspection_finished(passed: bool, summary: String) -> void:
	_insp_status_lbl.text = ("INSPEKTION BESTANDEN!" if passed else "INSPEKTION GESCHEITERT!")
	_insp_status_lbl.add_theme_color_override("font_color", Color("#3CE89E") if passed else Color("#E63956"))
	_push_log("ZOLL", summary)
	get_tree().create_timer(4.5).timeout.connect(func():
		if is_instance_valid(_insp_banner) and not ship.inspector.is_active():
			_insp_banner.visible = false
	)


func _refresh_livery_buttons() -> void:
	for lid in _livery_btns.keys():
		var liv := DataRegistry.get_livery(lid)
		UiThemeFactory.style_button(_livery_btns[lid], lid == GameState.active_livery_id, str(liv.get("hull_stripe", "#22E3FF")))


func _refresh_ship_switch_buttons() -> void:
	for sid in _ship_switch_btns.keys():
		UiThemeFactory.style_button(_ship_switch_btns[sid], sid == ship.grid.ship_id, "#F2B134")


func _require_docked(feature_name: String) -> bool:
	if is_docked:
		return true
	_push_log("RAUMDOCK", "%s ist NUR angedockt an einem Raumdock (z.B. KESTREL-HUB oder FORTUNA REX) möglich! Fliege in Dock-Reichweite & drücke [E]." % feature_name)
	return false


func _set_docked(docked: bool, station_name: String) -> void:
	is_docked = docked
	docked_station_name = station_name if docked else ""
	if is_docked:
		ship.velocity = Vector2.ZERO
		ship.clear_autopilot()
		EventBus.flight_status_changed.emit("ANGEDOCKT: " + docked_station_name)
	else:
		if _build_bar != null and _build_bar.visible:
			_build_bar.visible = false
		_select_build_module("")
		EventBus.flight_status_changed.emit("FREIER RAUM (FLUGBEREIT)")
	_update_dock_gating_ui()


func _toggle_dock_action() -> void:
	if docking != null:
		# M3: [E] startet/bricht das manuelle Andock-Manöver oder entklinkt sanft.
		if is_docked:
			docking.begin_undock()
		elif docking.is_docking_ui_active():
			docking.abort_docking()
		else:
			docking.begin_docking_approach()
		_update_dynamic_hud()
		return
	if is_docked:
		_set_docked(false, "")
		_push_log("DOCK", "Abgedockt! Du kannst jetzt frei fliegen — Schiffs-Umbau ist bis zum nächsten Dock gesperrt.")
	elif not _nearby_dock_name.is_empty():
		_set_docked(true, _nearby_dock_name)
		_push_log("DOCK", "Angedockt bei %s! [B] Schiffs-Ausbau, Hangar, Lackierung & Reparatur freigeschaltet." % _nearby_dock_name)
	else:
		_push_log("DOCK", "Kein Raumdock in Reichweite (< 520 m). Fliege zu STATION: KESTREL-HUB, WRACK: DRIFT-04 oder M.S. FORTUNA REX!")
	_update_dynamic_hud()


func _on_docking_state_changed(state_name: String, location_id: String) -> void:
	## M3-Brücke: Der DockingController führt Regie, die Scene spiegelt den Dock-Status
	## für das Gating-UI (Werft/Hangar/Lackierung nur im Dock).
	var low := state_name.to_lower()
	if low == "docked":
		_set_docked(true, _location_display_name(location_id))
	elif low == "free_flight":
		_set_docked(false, "")


func _location_display_name(loc_id: String) -> String:
	var loc := DataRegistry.get_by_id("locations", loc_id)
	return str(loc.get("name", "RAUMDOCK")) if not loc.is_empty() else "RAUMDOCK"


func _update_dock_gating_ui() -> void:
	if _dock_drawer_banner != null:
		if is_docked:
			_dock_drawer_banner.text = "⚓ ANGEDOCKT AN %s — Umbau, Upgrades & Lackierung FREIGESCHALTET." % docked_station_name
			_dock_drawer_banner.add_theme_color_override("font_color", Color("#3CE89E"))
		else:
			_dock_drawer_banner.text = "🔒 FREIER RAUM — Schiffs-Umbau, Hangar, Lackierung & Reparatur nur im Raumdock!"
			_dock_drawer_banner.add_theme_color_override("font_color", Color("#F2B134"))
	if _build_toggle_btn != null:
		_build_toggle_btn.text = "⚒ BAUEN [B]" if is_docked else "🔒 BAUEN (DOCK)"
		UiThemeFactory.style_button(_build_toggle_btn, _build_bar != null and _build_bar.visible and is_docked, "#3CE89E" if is_docked else "#5A6E85")
	if _repair_btn != null:
		UiThemeFactory.style_button(_repair_btn, false, "#3CE89E" if is_docked else "#5A6E85")
	_refresh_ship_switch_buttons()
	_refresh_livery_buttons()


func _switch_active_ship(new_ship_id: String) -> void:
	if not _require_docked("Schiffs-Wechsel (Hangar)"):
		return
	ship.switch_ship(new_ship_id)
	_brand_lbl.text = "◈ FREEPORT VECTOR // %s" % ship.grid.ship_name.to_upper()
	_refresh_ship_switch_buttons()
	_refresh_livery_buttons()
	_rebuild_squad_hud()
	_update_dynamic_hud()


func _toggle_build_bar() -> void:
	if not _build_bar.visible and not _require_docked("Schiffs-Ausbau & Upgrades"):
		return
	_build_bar.visible = not _build_bar.visible
	_update_dock_gating_ui()
	if not _build_bar.visible:
		_select_build_module("")
	elif _is_flight_mode():
		target_zoom = 1.75


func _select_build_module(mid: String) -> void:
	ship.build_module_id = "" if ship.build_module_id == mid else mid
	for k in _build_btns.keys():
		var mdef := DataRegistry.get_by_id("ship_modules", k)
		var is_ext := str(mdef.get("slot_type", "")) == "EXTERNAL_HARDPOINT"
		UiThemeFactory.style_button(_build_btns[k], k == ship.build_module_id, "#F2B134" if is_ext else "#3CE89E")
	ship.queue_redraw()


func _open_dock_menu() -> void:
	if not is_docked and docking != null and not _nearby_dock_name.is_empty():
		docking.begin_docking_approach()
	elif not is_docked and not _nearby_dock_name.is_empty():
		_set_docked(true, _nearby_dock_name)
	_drawer_panel.visible = true
	UiThemeFactory.style_button(_drawer_toggle_btn, true, "#22E3FF")
	_push_log("DOCK", "Andock-Anflug bei %s — nach Mag-Clamp-Fang sind Werft, Lackierung, Schiffswechsel & Reparatur verfügbar!" % (docked_station_name if not docked_station_name.is_empty() else _nearby_dock_name))


func _install_qa_build_demo() -> void:
	# Places 1 interior Dummy Tank + 1 Aux Reactor + 2 External Attachments on valid slots!
	var fp := ship.grid.find_all_tiles_of_type("FLOOR")
	var placed_int := 0
	for gp in fp:
		if ship.grid.get_cargo_at(gp).is_empty() and not ship.grid.installed_modules.has(gp) and gp != ship.grid.captain_spawn:
			var mid := "mod_dummy_coolant_tank" if placed_int == 0 else "mod_aux_reactor_cell"
			if bool(ship.grid.place_module(mid, gp, false).get("ok", false)):
				placed_int += 1
				if placed_int >= 2:
					break
	var free_hps: Array[Vector2i] = []
	for hp in ship.grid.hardpoints.values():
		if str(hp.get("cargo_uid", "")).is_empty() and str(hp.get("module_id", "")).is_empty():
			free_hps.append(hp["grid_pos"])
	if free_hps.size() >= 1:
		ship.grid.place_module("ext_sensor_array", free_hps[0], false)
	if free_hps.size() >= 2:
		ship.grid.place_module("ext_point_defense_turret", free_hps[1], false)
	ship._recompute_metrics()
	ship.queue_redraw()
	ship.roof_layer.queue_redraw()
	if is_docked:
		_build_bar.visible = true
		_update_dock_gating_ui()


func _rebuild_squad_hud() -> void:
	for ch in _squad_vbox.get_children():
		ch.queue_free()
	for ch in _bot_slot_box.get_children():
		ch.queue_free()

	var first_selected_bot: CrewUnit = null
	for u in ship.units:
		if u.kind == CrewUnit.Kind.PASSENGER or u.kind == CrewUnit.Kind.CRITTER:
			continue
		if u.selected and u.kind == CrewUnit.Kind.BOT and first_selected_bot == null:
			first_selected_bot = u

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style(
			"#132944" if u.selected else "#0E182B",
			"#22E3FF" if u.selected else ("#E63956" if u.is_disabled else "#243D5E"),
			2 if u.selected else 1, 5, 0.94
		))
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 8)
		card.add_child(hbox)

		# Real crisp portrait badge or Nano Banana Wusel bot icon!
		if u.kind == CrewUnit.Kind.CAPTAIN or str(u.visual_profile.get("body_type_id", "")) == "synth_shell":
			var thumb := PortraitRenderer.new()
			thumb.compact_card_mode = true
			thumb.show_wusel_preview = false
			thumb.custom_minimum_size = Vector2(44, 44)
			thumb.set_profile(u.visual_profile)
			hbox.add_child(thumb)
		else:
			var icon_wrap := PanelContainer.new()
			icon_wrap.custom_minimum_size = Vector2(44, 44)
			icon_wrap.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#091322", "#244369", 1, 4, 1.0))
			var tr := TextureRect.new()
			tr.texture = PortraitRenderer.get_wusel_texture_for_profile(u.visual_profile)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_wrap.add_child(tr)
			hbox.add_child(icon_wrap)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 3)
		var name_btn := Button.new()
		name_btn.text = "[%s] %s" % [str(u.squad_group) if u.squad_group > 0 else "-", u.display_name]
		name_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		name_btn.clip_text = true
		UiThemeFactory.style_button(name_btn, u.selected)
		name_btn.pressed.connect(func():
			for o in ship.units:
				o.selected = (o == u)
				o.queue_redraw()
			_rebuild_squad_hud()
		)
		info.add_child(name_btn)

		var st := Label.new()
		st.text = "%s  |  HP %.0f/%.0f" % [u.get_status_label(), u.hp, u.max_hp]
		UiThemeFactory.style_mono_label(st, 10, "#E63956" if u.is_disabled else "#8AA1BC")
		info.add_child(st)
		hbox.add_child(info)
		_squad_vbox.add_child(card)

	if first_selected_bot != null:
		var lbl := Label.new()
		lbl.text = "BOT-SLOTS (%s — Klick zum Wechseln):" % first_selected_bot.display_name
		UiThemeFactory.style_mono_label(lbl, 11, "#F2B134")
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
	if _telemetry_pill_lbl == null:
		return
	var void_pct := float(m.get("hidden_void_ratio", 0.0)) * 100.0
	var stars_str := "★".repeat(GameState.wanted_stars) if GameState.wanted_stars > 0 else "CLEAN"
	_telemetry_pill_lbl.text = "%.0ft | %.0fm/s | HOHLRAUM %.1f%% | %d Cr | %s" % [
		float(m.get("total_mass_t", 180.0)),
		float(m.get("max_speed_ms", 120.0)),
		void_pct,
		GameState.credits,
		stars_str,
	]


func _update_dynamic_hud() -> void:
	var mode_tag := "FLUG-MODUS (HÜLLE ZU)" if _is_flight_mode() else ("HOLO-SWEEP" if ship.roof_alpha > 0.05 else "DECK-MODUS (INNEN)")
	if ship.alert_mode == "RED_ALERT":
		mode_tag = "ROT-ALARM!"
	_zoom_mode_lbl.text = "ZOOM %.2fx  [%s]" % [current_zoom, mode_tag]
	_zoom_mode_lbl.add_theme_color_override("font_color", Color("#FF3E56") if ship.alert_mode == "RED_ALERT" else Color("#F2B134"))
	_transponder_btn.text = "TRANSPONDER: " + ("AN" if GameState.transponder_active else "AUS")
	UiThemeFactory.style_button(_transponder_btn, GameState.transponder_active, "#3CE89E" if GameState.transponder_active else "#F2B134")
	_on_metrics_updated(ship.metrics)

	# M3: Nähe & Andock-Status kommen jetzt vom DockingController (locations.json).
	_nearby_dock_name = docking.get_nearby_dock_name() if docking != null else ""

	if _dock_status_btn != null:
		if is_docked:
			_dock_status_btn.text = "⚓ ANGEDOCKT [E]"
			UiThemeFactory.style_button(_dock_status_btn, true, "#3CE89E")
		elif not _nearby_dock_name.is_empty():
			_dock_status_btn.text = "⚓ ANDOCKEN [E]"
			UiThemeFactory.style_button(_dock_status_btn, true, "#F2B134")
		else:
			_dock_status_btn.text = "FREIER RAUM"
			UiThemeFactory.style_button(_dock_status_btn, false, "#6C84A3")

	if _dock_prompt_panel != null:
		_dock_prompt_panel.visible = (not is_docked) and (not _nearby_dock_name.is_empty()) and (not _build_bar.visible) \
			and (docking == null or not docking.is_docking_ui_active())
		if _dock_prompt_panel.visible:
			_dock_prompt_lbl.text = "RAUMDOCK IN REICHWEITE: %s" % _nearby_dock_name


func _push_log(category: String, text: String) -> void:
	_log_lines.append("[%s] %s" % [category, text])
	if _log_lines.size() > 2:
		_log_lines.remove_at(0)
	if _log_lbl != null:
		_log_lbl.text = "   •   ".join(_log_lines)
