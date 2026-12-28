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
var boarded_vessel: BoardedVesselEntity
var cam: Camera2D
var world_backdrop: Node2D
var selection_overlay: Node2D
var world_env: WorldEnvironment
var world_modulate: CanvasModulate
var space_sun: DirectionalLight2D
var _sector_lights_root: Node2D
var _current_system_locations: Array = []
var _current_sector_theme: Dictionary = {}
var _nearby_planet_id: String = ""
var _nearby_planet_name: String = ""
var _nearby_boardable: Dictionary = {}
var _event_director: SectorEventDirector = null
var _world_anim_t: float = 0.0
var _space_zoom_out_gate: int = 0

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

# Career Progression: Distress Ships (using preserved legacy hulls!), Station Crew Market & Tutorial
var _distress_events: Array[Dictionary] = []
var _crew_candidates: Array[Dictionary] = []
var _active_rescue_event: Dictionary = {}
var _active_rescue_candidate: Dictionary = {}
var _nearby_distress: Dictionary = {}
var _rng := RandomNumberGenerator.new()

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
var _engine_btns: Dictionary = {}
var _stance_btns: Dictionary = {}
var _build_btns: Dictionary = {}
var _transponder_btn: Button
var _build_toggle_btn: Button
var _build_bar: PanelContainer
var _dock_prompt_panel: PanelContainer
var _dock_prompt_lbl: Label
var _nearby_dock_name: String = ""
var _rescue_prompt_panel: PanelContainer
var _rescue_prompt_lbl: Label
var _rescue_modal: PanelContainer
var _rescue_portrait: PortraitRenderer
var _rescue_title_lbl: Label
var _rescue_body_lbl: Label
var _rescue_accept_btn: Button
var _drawer_panel: PanelContainer
var _drawer_toggle_btn: Button
var _map_btn: Button
var _wreck_salvage_btn: Button
var _crew_market_box: VBoxContainer
var _tutorial_overlay: TutorialOverlay
var _star_map: StarMapOverlay
var _planet_hub: PlanetHubOverlay
var _boarding_overlay: ShipBoardingOverlay
var _comms_overlay: CommsHailOverlay
var _codex_overlay: CodexStoryOverlay
var _manual_overlay: MutherManualOverlay
var _crew_hook_modal: PanelContainer
var _crew_hook_title: Label
var _crew_hook_body: Label
var _crew_hook_p1: PortraitRenderer
var _crew_hook_p2: PortraitRenderer
var _crew_hook_btns: VBoxContainer
var _active_crew_hook: Dictionary = {}
var _save_slots_box: VBoxContainer
var _dragging_build_module: String = ""
var _paint_pri_btn: ColorPickerButton
var _paint_sec_btn: ColorPickerButton
var _paint_acc_btn: ColorPickerButton
var _paint_toggle_btn: Button
var _boarding_bar: PanelContainer
var _boarding_bar_lbl: Label
var _beam_btn: Button
var _airlock_lock_btn: Button
var _station_strip_lbl: Label
var _display_mode_btn: Button
var _squad_status_panel: PanelContainer
var _squad_status_lbl: Label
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
	_rng.randomize()
	_event_director = SectorEventDirector.new()
	_event_director.name = "SectorEventDirector"
	add_child(_event_director)
	_event_director.setup_for_system(GameState.current_system_id)
	_event_director.event_announced.connect(func(title: String, detail: String, _col: String, wpos: Vector2):
		_push_log("EVENT", "%s — %s" % [title, detail])
		var am_e := get_node_or_null("/root/AudioManager")
		if am_e != null and am_e.has_method("play_spatial_sfx"):
			am_e.call("play_spatial_sfx", "radar_ping", wpos, 1.05, -4.0)
	)
	_event_director.ion_surge_triggered.connect(func(_s: float):
		var am_i := get_node_or_null("/root/AudioManager")
		if am_i != null and am_i.has_method("play_spatial_sfx") and ship != null:
			am_i.call("play_spatial_sfx", "radio_static", ship.global_position + Vector2(220, -140), 0.72, -8.0)
	)

	_build_sector_contacts()
	_build_distress_events()
	_roll_crew_market()
	_load_sector_textures()
	_generate_starfield()

	world_backdrop = Node2D.new()
	world_backdrop.z_index = -50
	world_backdrop.draw.connect(_draw_sector_space)
	add_child(world_backdrop)
	_event_director.attach_nebula_visuals(self)

	# 2D + 3D-FX Atmospheric Lighting & Subtle HDR Bloom (GTA-2 x Neo-Noir!)
	_setup_world_lighting_and_bloom()

	ship = ShipEntity.new()
	add_child(ship)

	# v0.1.2: Physical Walkable Coupled Vessel Deck + Docking Bridge + Tactical Beaming!
	boarded_vessel = BoardedVesselEntity.new()
	boarded_vessel.name = "BoardedVesselEntity"
	add_child(boarded_vessel)
	boarded_vessel.vessel_loot_collected.connect(func(iid: String, cr: int, lbl: String):
		GameState.credits += cr
		if not iid.is_empty():
			ship.grid.stow_retrieved_pod(iid)
			ship._recompute_metrics()
			ship.queue_redraw()
		_push_log("BERGUNG", "%s (+%d Cr)!" % [lbl, cr])
		_update_dynamic_hud()
	)
	boarded_vessel.survivor_rescued.connect(func(vname: String, rew: int, story_txt: String):
		GameState.credits += rew
		GameState.rescued_crew_count += 1
		if GameState.story_stage == 0:
			GameState.advance_story(1)
			GameState.unlock_lore("kestrel_protocol")
		var cand := NpcGenerator.generate_crew_candidate(_rng, vname, true)
		GameState.add_hired_crew(cand)
		GameState.register_rescued_crew_story(cand)
		ship.add_crew_member(cand)
		_rebuild_squad_hud()
		_push_log("RETTUNG", "%s — %s tritt deiner Crew bei (+%d Cr)! Gerüchte über Verwandte kursieren in anderen Sektoren..." % [story_txt, str(cand["name"]), rew])
		_update_dynamic_hud()
	)
	boarded_vessel.vessel_status_updated.connect(func(txt: String):
		_push_log("ENTER-DECK", txt)
		_update_boarding_bar_ui()
	)
	boarded_vessel.vessel_shields_changed.connect(func(_sh: int): _update_boarding_bar_ui())
	_apply_sector_theme()

	# v0.0.1.2: Triebwerk-Sound-Layout (links/rechts je nach THRUSTER-Tiles) ans Audio.
	_setup_engine_audio_layout()

	# M3: Sector-Docking- & Security-Core (Patrouillen, Andock-Manöver, Jettison-Pods, Docking-HUD).
	docking = DockingController.new()
	docking.name = "DockingController"
	add_child(docking)
	docking.setup(ship, _sector_contacts, _current_system_locations, GameState.current_system_id == "kestrel_rand")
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
		target_zoom = clampf(QaCapture.cli_zoom, 0.13, 2.8)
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

	if QaCapture.cli_undocked or QaCapture.cli_docking_demo or QaCapture.cli_jettison_demo or QaCapture.cli_combat_demo or GameState.current_system_id != "kestrel_rand":
		_set_docked(false, "")
		if GameState.current_system_id != "kestrel_rand":
			ship.global_position = Vector2(0, 760)
			ship.rotation = -PI * 0.5
		elif QaCapture.cli_undocked and not QaCapture.cli_docking_demo and not QaCapture.cli_jettison_demo and not QaCapture.cli_combat_demo:
			ship.global_position = Vector2(-580, 420)
	else:
		_set_docked(true, "STATION: KESTREL-HUB")
		if docking != null:
			docking.set_initial_docked("kestrel_hub")

	_on_metrics_updated(ship.metrics)
	_update_dynamic_hud()
	_rebuild_squad_hud()
	_push_log("SYSTEM", "Willkommen an Bord der %s! Angedockt bei STATION: KESTREL-HUB. [B] Ausbau, [E] Ab-/Andocken, [☰] Triebwerke & Crew." % ship.grid.ship_name)

	# Sync initial swappable engine sound profile with AudioManager
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("set_engine_profile"):
		am.call("set_engine_profile", GameState.active_engine_id)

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
	if QaCapture.cli_open_drawer:
		_drawer_panel.visible = true
		if _tutorial_overlay != null:
			_tutorial_overlay.visible = false
		_rebuild_crew_market_ui()
		_refresh_engine_buttons()
		_refresh_ship_switch_buttons()
	if QaCapture.cli_open_rescue and not _distress_events.is_empty():
		if _tutorial_overlay != null:
			_tutorial_overlay.visible = false
		_open_rescue_dialog(_distress_events[0])
	if not QaCapture.cli_open_map.is_empty():
		if _tutorial_overlay != null:
			_tutorial_overlay.visible = false
		_open_star_map(StarMapOverlay.MODE_GALAXY if QaCapture.cli_open_map.to_lower() == "galaxy" else StarMapOverlay.MODE_SOLAR)
	if QaCapture.cli_open_planet:
		if _tutorial_overlay != null:
			_tutorial_overlay.visible = false
		_trigger_planet_landing(true)
	if QaCapture.cli_open_boarding:
		if _tutorial_overlay != null:
			_tutorial_overlay.visible = false
		for ct in _sector_contacts:
			if bool(ct.get("under_inspection", false)):
				_open_ship_boarding(ct)
				break
	if QaCapture.cli_nebula_demo and not _event_director.nebulae.is_empty():
		_set_docked(false, "")
		if _tutorial_overlay != null:
			_tutorial_overlay.visible = false
		var neb0: Dictionary = _event_director.nebulae[0]
		ship.global_position = (neb0["pos"] as Vector2) + Vector2(180, 120)
		target_zoom = 0.28
		current_zoom = 0.28
		cam.zoom = Vector2(current_zoom, current_zoom)
		ship.set_roof_alpha_from_zoom(current_zoom)
		_event_director.current_nebula_depth = 0.85
		_event_director.current_nebula_name = str(neb0["name"])
	if QaCapture.cli_open_hail:
		if _tutorial_overlay != null:
			_tutorial_overlay.visible = false
		for ct in _sector_contacts:
			if str(ct.get("type", "")) == "npc_ship":
				_open_npc_hail(ct)
				break
	if QaCapture.cli_open_codex:
		if _tutorial_overlay != null:
			_tutorial_overlay.visible = false
		_open_codex()
	if QaCapture.cli_open_manual:
		if _tutorial_overlay != null:
			_tutorial_overlay.visible = false
		_open_manual()
	if QaCapture.cli_landing_3d:
		if _tutorial_overlay != null:
			_tutorial_overlay.visible = false
		_trigger_planet_landing(false)
	if not GameState.pending_load_snapshot.is_empty():
		_apply_loaded_world_snapshot(GameState.pending_load_snapshot)
		GameState.pending_load_snapshot = {}
	if QaCapture.cli_physical_board:
		if _tutorial_overlay != null:
			_tutorial_overlay.visible = false
		GameState.teleporter_unlocked = true
		var tink := NpcGenerator.generate_quirky_specialist(_rng, "tiny_tinkerer", "Crew", true)
		var goli := NpcGenerator.generate_quirky_specialist(_rng, "giant_loader", "Crew", true)
		GameState.add_hired_crew(tink)
		GameState.add_hired_crew(goli)
		ship.add_crew_member(tink)
		ship.add_crew_member(goli)
		_rebuild_squad_hud()
		_begin_physical_boarding("WRACK: DRIFT-04", "wreck_rescue_drift", "", 0)
		if ship.units.size() >= 2:
			boarded_vessel.deploy_unit_via_bridge(ship.captain_unit)
			boarded_vessel.deploy_unit_via_bridge(ship.units[1])
		boarded_vessel.beam_targeting_active = true
		target_zoom = 0.96
		current_zoom = 0.96
		cam.zoom = Vector2(current_zoom, current_zoom)
		cam.rotation = ship.rotation
		cam_pan_offset = ship.to_global(boarded_vessel.get_ideal_camera_local_offset(ship)) - ship.global_position
		ship.set_roof_alpha_from_zoom(current_zoom)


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

	# 4. Atmospheric Space Station, Planet & Distress Beacons (rebuilt cleanly per Star System!)
	_sector_lights_root = Node2D.new()
	_sector_lights_root.name = "SectorLightsRoot"
	add_child(_sector_lights_root)
	_rebuild_sector_lights()


func _rebuild_sector_lights() -> void:
	if _sector_lights_root == null:
		return
	for ch in _sector_lights_root.get_children():
		ch.queue_free()
	var radial := ShipEntity._build_radial_light_texture(128)
	for ct in _sector_contacts:
		var ctype := str(ct["type"])
		if ctype == "station" or ctype == "casino":
			var slt := PointLight2D.new()
			slt.texture = radial
			slt.position = ct["pos"]
			slt.color = Color("#A8EEFF") if ctype == "station" else Color("#FF9CD0")
			slt.energy = 0.42
			slt.texture_scale = 14.0
			slt.height = 120.0
			slt.range_z_min = -55
			slt.range_z_max = 32
			_sector_lights_root.add_child(slt)
		elif ctype == "wreck":
			var wlt := PointLight2D.new()
			wlt.texture = radial
			wlt.position = ct["pos"]
			wlt.color = Color("#F2B134")
			wlt.energy = 0.32
			wlt.texture_scale = 9.0
			wlt.height = 90.0
			wlt.range_z_min = -55
			wlt.range_z_max = 32
			_sector_lights_root.add_child(wlt)
		elif ctype == "planet":
			var plt := PointLight2D.new()
			plt.texture = radial
			plt.position = ct["pos"]
			plt.color = Color(str(ct.get("color", "#7CC4FF")))
			plt.energy = 0.24
			plt.texture_scale = 22.0
			plt.height = 160.0
			plt.range_z_min = -60
			plt.range_z_max = 30
			_sector_lights_root.add_child(plt)

	for ev in _distress_events:
		var dlt := PointLight2D.new()
		dlt.texture = radial
		dlt.position = ev["pos"]
		dlt.color = Color("#F2B134")
		dlt.energy = 0.45
		dlt.texture_scale = 4.6
		dlt.height = 60.0
		dlt.range_z_min = -55
		dlt.range_z_max = 32
		_sector_lights_root.add_child(dlt)
		ev["light"] = dlt

	# Luminous Ambient Light Pools inside every Glowing Nebula Cloud!
	if _event_director != null:
		for neb in _event_director.nebulae:
			var nlt := PointLight2D.new()
			nlt.texture = radial
			nlt.position = neb["pos"]
			nlt.color = Color(str(neb.get("color", "#22E3FF")))
			nlt.energy = 0.34
			nlt.texture_scale = maxf(12.0, float(neb.get("radius", 1300.0)) / 68.0)
			nlt.height = 140.0
			nlt.range_z_min = -60
			nlt.range_z_max = 32
			_sector_lights_root.add_child(nlt)


func _build_distress_events() -> void:
	## Preserved legacy Blender ship hulls repurposed as true-scale stranded distress ships & NPC traffic!
	var sys_id := GameState.current_system_id
	if sys_id == "kestrel_rand":
		# Keep Kestrel-Rand clean with 1 purposeful SOS call (huge wreck fields live in Secret Battlefield 'Das Eisen-Grab'!)
		_distress_events = [
			{
				"id": "distress_courier_01",
				"name": "SOS-NOTRUF: KURIER 'ALTAIR-3'",
				"pos": Vector2(-1320, 520),
				"tex_key": "npc_guild_courier_wreck",
				"size": 580.0,
				"angle": deg_to_rad(28.0),
				"reward_credits": 850,
				"rescued": "distress_courier_01" in GameState.salvaged_locations,
				"story": "Unser Reaktor hat bei einem Asteroiden-Streifer abgeschaltet! Danke fürs Kommen, Captain — ich schließe mich gern Ihrer Crew an!",
			},
		]
		_sector_contacts.append({
			"name": "GILDE-FRACHTER: MERCATOR-2",
			"pos": Vector2(1680, 220),
			"type": "npc_ship",
			"tex_key": "npc_guild_courier",
			"encounter_id": "npc_guild_trader",
			"size": 600.0,
			"color": "#3CE89E",
			"profile_m": 2200.0,
			"angle": deg_to_rad(-35.0),
			"orbit_center": Vector2(1800, 120),
			"orbit_r": 950.0,
			"orbit_speed": 0.045,
			"orbit_phase": 0.4,
			"location_id": "",
			"boardable": true,
			"under_inspection": false,
		})
		_sector_contacts.append({
			"name": "FRACHTER 'VEGA-4' [ZOLL-INSPEKTION!]",
			"pos": Vector2(-1780, -880),
			"type": "npc_ship",
			"tex_key": "npc_heavy_barge",
			"encounter_id": "npc_inspected_freighter",
			"size": 760.0,
			"color": "#FF3E8A",
			"profile_m": 2600.0,
			"angle": deg_to_rad(14.0),
			"location_id": "",
			"boardable": true,
			"under_inspection": true,
			"inspector_tex_key": "npc_customs_cutter",
		})
		_sector_contacts.append({
			"name": "ERZ-BAGGER: TITAN-7",
			"pos": Vector2(2850, -2100),
			"type": "npc_ship",
			"tex_key": "npc_mining_rig",
			"encounter_id": "npc_mining_barge",
			"size": 660.0,
			"color": "#F2B134",
			"profile_m": 2400.0,
			"angle": deg_to_rad(110.0),
			"orbit_center": Vector2(2600, -1600),
			"orbit_r": 1200.0,
			"orbit_speed": -0.032,
			"orbit_phase": 1.8,
			"location_id": "",
			"boardable": true,
			"under_inspection": false,
		})
		_sector_contacts.append({
			"name": "VRIX-TÜFTLERBOOT: 'FUNKEN-1'",
			"pos": Vector2(-2850, -180),
			"type": "npc_ship",
			"tex_key": "npc_raider_scout",
			"encounter_id": "npc_tinkerer_shuttle",
			"size": 440.0,
			"color": "#22E3FF",
			"profile_m": 1800.0,
			"angle": deg_to_rad(42.0),
			"orbit_center": Vector2(-2200, 120),
			"orbit_r": 1050.0,
			"orbit_speed": 0.055,
			"orbit_phase": 2.6,
			"location_id": "",
			"boardable": true,
			"under_inspection": false,
		})
		_sector_contacts.append({
			"name": "KOBAL-RAIDER: 'ROSTKLINGE'",
			"pos": Vector2(-3650, 1950),
			"type": "npc_ship",
			"tex_key": "npc_kobal_raider",
			"encounter_id": "npc_pirate_raider",
			"size": 580.0,
			"color": "#FF3E8A",
			"profile_m": 2200.0,
			"angle": deg_to_rad(-18.0),
			"orbit_center": Vector2(-2900, 1650),
			"orbit_r": 1350.0,
			"orbit_speed": 0.048,
			"orbit_phase": 0.9,
			"location_id": "",
			"boardable": true,
			"under_inspection": false,
		})
	else:
		var ev_id := "distress_%s_01" % sys_id
		_distress_events = [
			{
				"id": ev_id,
				"name": "SOS-NOTRUF: HAVARIST '%s-7'" % sys_id.substr(0, 4).to_upper(),
				"pos": Vector2(-1880, 940),
				"tex_key": "npc_heavy_barge_wreck",
				"size": 720.0,
				"angle": deg_to_rad(42.0),
				"reward_credits": 1350,
				"rescued": ev_id in GameState.salvaged_locations,
				"story": "Danke für die Rettung in diesem Sektor, Captain! Ich kenne mich im System bestens aus und komme gern an Bord!",
			},
		]
		# Populate EVERY other star system with bustling moving NPC trade/mining/pirate traffic too!
		var sys_npcs := [
			["GILDE-KONVOI: 'NORDSTERN'", Vector2(2200, -450), "npc_guild_courier", "npc_guild_trader", "#3CE89E", 600.0, 1450.0, 0.042],
			["SCHWER-SCHÜRFER: 'EISENKERN'", Vector2(-2400, -1450), "npc_mining_rig", "npc_mining_barge", "#F2B134", 660.0, 1650.0, -0.036],
			["FREIHAFEN-TÜFTLER: 'VOLT-3'", Vector2(1850, 2100), "npc_raider_scout", "npc_tinkerer_shuttle", "#22E3FF", 450.0, 1200.0, 0.052],
			["KOBAL-KAPERER: 'SCHATTENZAHN'", Vector2(-3200, 1850), "npc_kobal_raider", "npc_pirate_raider", "#FF3E8A", 590.0, 1750.0, 0.046],
		]
		for ni in range(sys_npcs.size()):
			var sn: Array = sys_npcs[ni]
			_sector_contacts.append({
				"name": str(sn[0]),
				"pos": sn[1],
				"type": "npc_ship",
				"tex_key": str(sn[2]),
				"encounter_id": str(sn[3]),
				"size": float(sn[5]),
				"color": str(sn[4]),
				"profile_m": 2400.0,
				"angle": float(ni) * 1.1,
				"orbit_center": sn[1],
				"orbit_r": float(sn[6]),
				"orbit_speed": float(sn[7]),
				"orbit_phase": float(ni) * 1.5,
				"location_id": "",
				"boardable": true,
				"under_inspection": false,
			})


func _roll_crew_market() -> void:
	_crew_candidates.clear()
	# Always feature 1 signature quirky alien specialist (Tiny Tinkerer / Giant Loader / Holo-Navigator) + 2 varied crew!
	var q_pick: String = str(["tiny_tinkerer", "giant_loader", "holo_mystic"][_rng.randi() % 3])
	_crew_candidates.append(NpcGenerator.generate_quirky_specialist(_rng, q_pick, "Station", false))
	for _i in range(2):
		_crew_candidates.append(NpcGenerator.generate_crew_candidate(_rng, "Station", false))


func _build_sector_contacts() -> void:
	## Loads current Star System's locations (Kestrel-Rand from `locations.json`, other 3 systems
	## dynamically from `star_systems.json` after Hyperspace Jump!).
	_sector_contacts.clear()
	_current_system_locations = []
	var sys := GameState.get_system_by_id(GameState.current_system_id)
	if not sys.is_empty() and str(sys.get("locations_source", "")) != "locations" and sys.has("locations"):
		_current_system_locations = sys["locations"]
	else:
		_current_system_locations = DataRegistry.get_list("locations")

	for loc in _current_system_locations:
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
			"size": float(loc.get("sprite_size", 2000.0)),
			"color": str(loc.get("color", "#22E3FF")),
			"profile_m": float(loc.get("profile_m", 3200.0)),
			"angle": deg_to_rad(float(loc.get("initial_angle_deg", 0.0))),
			"location_id": str(loc.get("id", "")),
			"landable": bool(loc.get("landable", false)),
		})


func _load_sector_textures() -> void:
	var normal_capable := [
		"station_kestrel_hub", "station_argus_foundry", "station_nyx_spire", "station_aegis_citadel",
		"fortuna_rex", "wreck_drift_04", "patrol_corvette",
		"npc_guild_courier", "npc_heavy_barge", "npc_raider_scout",
		"npc_customs_cutter", "npc_mining_rig", "npc_kobal_raider",
	]
	for k in [
		"patrol_corvette", "station_kestrel_hub", "station_argus_foundry", "station_nyx_spire", "station_aegis_citadel",
		"wreck_drift_04", "fortuna_rex",
		"planet_vespera_iv", "planet_ferrum_prime", "planet_sable_ix", "planet_aurelia_iii",
		"npc_guild_courier", "npc_heavy_barge", "npc_raider_scout",
		"npc_customs_cutter", "npc_mining_rig", "npc_kobal_raider",
		"npc_guild_courier_wreck", "npc_heavy_barge_wreck", "npc_raider_scout_wreck",
	]:
		var diff := PortraitRenderer.load_tex("res://assets/sprites/sector/%s.png" % k)
		if diff == null:
			continue
		if k in normal_capable:
			var norm := PortraitRenderer.load_tex("res://assets/sprites/sector/%s_normal.png" % k)
			if norm != null:
				var ct := CanvasTexture.new()
				ct.diffuse_texture = diff
				ct.normal_texture = norm
				ct.specular_shininess = 0.54
				ct.specular_color = Color(0.80, 0.90, 1.0, 1.0)
				_sector_tex[k] = ct
				continue
		_sector_tex[k] = diff


func _apply_sector_theme() -> void:
	var sys := GameState.get_system_by_id(GameState.current_system_id)
	_current_sector_theme = sys.get("sector_theme", {})
	if space_sun != null and not _current_sector_theme.is_empty():
		space_sun.color = Color(str(_current_sector_theme.get("sun_color", "#F5FAFF")))
		space_sun.rotation = deg_to_rad(float(_current_sector_theme.get("sun_angle_deg", -36.0)))
	var bg_hex := str(_current_sector_theme.get("bg_tint", "#091426"))
	RenderingServer.set_default_clear_color(Color(bg_hex))


func _generate_starfield() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 424299 + GameState.current_system_id.hash()
	var sys := GameState.get_system_by_id(GameState.current_system_id)
	var theme_d: Dictionary = sys.get("sector_theme", {})
	var pal_hex: Array = theme_d.get("star_palette", ["#CFE6FF", "#7CC4FF", "#FFE5B4", "#8EA8C9"])
	_stars.clear()
	for _i in range(680):
		var col_h := str(pal_hex[rng.randi() % maxi(1, pal_hex.size())])
		_stars.append({
			"pos": Vector2(rng.randf_range(-14500, 14500), rng.randf_range(-11500, 11500)),
			"r": rng.randf_range(1.1, 3.4),
			"col": Color(col_h),
			"alpha": rng.randf_range(0.32, 0.92),
		})


func _is_flight_mode() -> bool:
	if boarded_vessel != null and boarded_vessel.active:
		return false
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
	_world_anim_t += delta
	if not GameState.game_paused and docking != null:
		docking.step(delta, _event_director.current_nebula_depth if _event_director != null else 0.0)
	# Animate lively moving NPC trade/mining/pirate ships gliding through the sector!
	if not GameState.game_paused:
		for ct in _sector_contacts:
			if str(ct.get("type", "")) == "npc_ship" and ct.has("orbit_center"):
				var ph := float(ct.get("orbit_phase", 0.0)) + float(ct.get("orbit_speed", 0.04)) * delta
				ct["orbit_phase"] = ph
				var oc: Vector2 = ct["orbit_center"]
				var orad := float(ct.get("orbit_r", 1000.0))
				var new_p := oc + Vector2(cos(ph) * orad, sin(ph) * orad * 0.72)
				var move_v := new_p - (ct["pos"] as Vector2)
				if move_v.length() > 0.2:
					ct["angle"] = move_v.angle()
				ct["pos"] = new_p
	if not GameState.game_paused and _event_director != null and ship != null:
		_event_director.step(delta, ship.global_position, is_docked)
		var am_neb := get_node_or_null("/root/AudioManager")
		if am_neb != null and am_neb.has_method("set_nebula_depth"):
			am_neb.call("set_nebula_depth", _event_director.current_nebula_depth)

	if Input.is_action_pressed("zoom_in"):
		target_zoom = clampf(target_zoom * (1.0 + delta * 1.8), 0.13, 2.8)
	if Input.is_action_pressed("zoom_out"):
		target_zoom = clampf(target_zoom * (1.0 - delta * 1.8), 0.13, 2.8)

	if _star_map != null and _star_map.visible:
		_star_map.sync_live_state(ship.global_position, ship.rotation, ship.autopilot_active, ship.autopilot_target)

	current_zoom = lerpf(current_zoom, target_zoom, clampf(delta * 10.0, 0.0, 1.0))
	cam.zoom = Vector2(current_zoom, current_zoom)
	ship.set_roof_alpha_from_zoom(current_zoom)
	_update_audio_atmosphere()

	var align_inside := bool(GameState.controls_config.get("auto_align_interior_camera", true))
	var boarding_now := boarded_vessel != null and boarded_vessel.active
	var desired_rot := ship.rotation if (align_inside and (current_zoom >= 1.15 or boarding_now)) else 0.0
	cam.rotation = lerp_angle(cam.rotation, desired_rot, clampf(delta * 6.0, 0.0, 1.0))

	if not _is_flight_mode() and not GameState.game_paused:
		var mv := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if mv.length() > 0.2:
			if str(GameState.controls_config.get("interior_wasd_mode", "captain_move")) == "camera_pan":
				cam_pan_offset += mv.rotated(cam.rotation) * (420.0 / current_zoom) * delta
			else:
				if boarded_vessel != null and boarded_vessel.active and boarded_vessel.step_captain_wasd(mv, delta, ship):
					_complete_tutorial("deck")
					_update_boarding_bar_ui()
				else:
					var next_local := ship.captain_unit.position + mv * ship.captain_unit.move_speed * delta
					var next_gp := ship.grid.local_to_tile(next_local)
					if ship.grid.is_walkable(next_gp):
						ship.captain_unit.position = next_local
						ship.captain_unit.current_tile = next_gp
						ship.captain_unit.queue_redraw()
						_complete_tutorial("deck")
	else:
		cam_pan_offset = cam_pan_offset.lerp(Vector2.ZERO, clampf(delta * 5.0, 0.0, 1.0))
		if not is_docked and ship.roof_alpha > 0.7:
			_complete_tutorial("undock")
		if ship.velocity.length() > 25.0:
			_complete_tutorial("flight")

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
		var deck_sun := 0.04 if (ship.grid.lights_off or ship.alert_mode == "RED_ALERT") else 0.14
		var space_sun_e := float(_current_sector_theme.get("sun_energy", 0.72))
		space_sun.energy = lerpf(deck_sun, space_sun_e, ship.roof_alpha)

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
	# 0. Coupled Walkable Boarded Vessel Hover Tooltips (Jammed Doors, Power Nodes, Beam Targets!)
	if boarded_vessel != null and boarded_vessel.active:
		var b_tip := boarded_vessel.update_hover(mouse_world)
		if not b_tip.is_empty():
			_show_tooltip(b_tip, mouse_screen, "#3CE89E" if boarded_vessel.beam_targeting_active else "#F2B134")
			return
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
			if boarded_vessel != null and boarded_vessel.active:
				_end_physical_boarding()
				return
			_toggle_dock_action()
			return
		if event.keycode == KEY_O:
			_toggle_nearest_door_lock()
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
		if event.keycode == KEY_F:
			if not _nearby_distress.is_empty():
				_begin_physical_boarding(str(_nearby_distress.get("name", "SOS-HAVARIST")), "wreck_rescue_drift", str(_nearby_distress.get("id", "")), 0)
			elif _event_director != null and not _event_director.active_event.is_empty() and not bool(_event_director.active_event.get("claimed", true)) and ship.global_position.distance_to(_event_director.active_event["pos"]) <= 620.0:
				_claim_active_random_event()
			elif not _nearby_boardable.is_empty():
				_open_npc_hail(_nearby_boardable)
			return
		if event.keycode == KEY_L:
			if _codex_overlay != null and _codex_overlay.visible:
				_codex_overlay.close_codex()
			else:
				_open_codex()
			return
		if event.keycode == KEY_H:
			if _manual_overlay != null and _manual_overlay.visible:
				_manual_overlay.close_manual()
			else:
				_open_manual()
			return
		if event.keycode == KEY_F5:
			_save_to_slot("quicksave")
			return
		if event.keycode == KEY_F9:
			_load_from_slot("quicksave")
			return
		if event.keycode == KEY_SPACE and _is_flight_mode() and not is_docked and not GameState.game_paused:
			if docking != null and docking.combat != null:
				docking.combat.fire_player_weapons(get_global_mouse_position())
			return
		if event.keycode == KEY_C:
			cam_pan_offset = Vector2.ZERO
			return
		if event.keycode == KEY_M:
			if _planet_hub != null and _planet_hub.visible:
				return
			if _star_map != null and _star_map.visible:
				_star_map.close_map(0.30)
			else:
				_open_star_map(StarMapOverlay.MODE_SOLAR)
			return
		if event.keycode == KEY_ESCAPE:
			if _star_map != null and _star_map.visible:
				_star_map.close_map(0.24)
			elif _comms_overlay != null and _comms_overlay.visible:
				_comms_overlay.close_comms()
			elif _codex_overlay != null and _codex_overlay.visible:
				_codex_overlay.close_codex()
			elif _manual_overlay != null and _manual_overlay.visible:
				_manual_overlay.close_manual()
			elif _crew_hook_modal != null and _crew_hook_modal.visible:
				_crew_hook_modal.visible = false
				GameState.game_paused = false
			elif boarded_vessel != null and boarded_vessel.active and boarded_vessel.beam_targeting_active:
				boarded_vessel.beam_targeting_active = false
				_update_boarding_bar_ui()
			elif boarded_vessel != null and boarded_vessel.active:
				_end_physical_boarding()
			elif _boarding_overlay != null and _boarding_overlay.visible:
				_boarding_overlay.visible = false
				GameState.game_paused = false
			elif _planet_hub != null and _planet_hub.visible:
				_planet_hub.visible = false
				GameState.game_paused = false
			elif _rescue_modal != null and _rescue_modal.visible:
				_close_rescue_modal()
			elif not ship.build_module_id.is_empty():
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
			_space_zoom_out_gate = 0
			target_zoom = clampf(target_zoom * 1.16, 0.105, 2.8)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			var next_z := target_zoom / 1.16
			# Never let player stay trapped coupled when zooming out into flight!
			if boarded_vessel != null and boarded_vessel.active and next_z <= 0.72:
				_end_physical_boarding()
				_push_log("ENTER-BRÜCKE", "Beim Rauszoomen automatisch abgekoppelt — Außenteam sicher zurück an Bord!")
			if next_z <= 0.112 and _star_map != null and not _star_map.visible and (_planet_hub == null or not _planet_hub.visible):
				# Graduated Zoom-Gate: 3 intentional scroll-out ticks at wide sector edge -> Solar System Map!
				target_zoom = 0.108
				_space_zoom_out_gate += 1
				if _space_zoom_out_gate >= 3:
					_space_zoom_out_gate = 0
					_open_star_map(StarMapOverlay.MODE_SOLAR)
			else:
				_space_zoom_out_gate = 0
				target_zoom = clampf(next_z, 0.105, 2.8)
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
	var mouse_world := get_global_mouse_position()
	# In Space Flight Mode: Shift+LMB fires cannons; LMB on NPC Ship hails / trades / boards!
	if _is_flight_mode():
		if Input.is_key_pressed(KEY_SHIFT) and not is_docked and docking != null and docking.combat != null:
			docking.combat.fire_player_weapons(mouse_world)
			return
		for ct in _sector_contacts:
			if str(ct.get("type", "")) == "npc_ship":
				var hit_r := maxf(240.0, float(ct.get("size", 560.0)) * 0.45)
				if mouse_world.distance_to(ct["pos"]) <= hit_r:
					_open_npc_hail(ct)
					return
		return
	# Inside Deck Mode: Check clicks inside the Physically Coupled Boarded Vessel first!
	if boarded_vessel != null and boarded_vessel.active:
		if boarded_vessel.handle_world_click(mouse_world, false, ship):
			_update_boarding_bar_ui()
			return
	var local_p := ship.to_local(mouse_world)
	var gp := ship.grid.local_to_tile(local_p)

	# 0. Active Ship-Build Mode: LMB installs the selected interior/external module!
	if not ship.build_module_id.is_empty():
		var res := ship.grid.place_module(ship.build_module_id, gp, true)
		_push_log("WERFT/BAU", str(res.get("reason", "")))
		if bool(res.get("ok", false)):
			ship._rebuild_interior_lights()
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
	# Drag-and-Drop Module Installation release from the Build Bar!
	if not _dragging_build_module.is_empty():
		var mid := _dragging_build_module
		_dragging_build_module = ""
		var local_p := ship.to_local(get_global_mouse_position())
		var gp := ship.grid.local_to_tile(local_p)
		if ship.grid.is_in_bounds(gp):
			var res := ship.grid.place_module(mid, gp, true)
			_push_log("WERFT/DRAG", str(res.get("reason", "")))
			if bool(res.get("ok", false)):
				ship._rebuild_interior_lights()
				ship._recompute_metrics()
				ship.queue_redraw()
				ship.roof_layer.queue_redraw()
				_update_dynamic_hud()
		return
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

	# Right-click inside Physically Coupled Boarded Vessel sends crew across the docking bridge!
	if boarded_vessel != null and boarded_vessel.active:
		if boarded_vessel.handle_world_click(mouse_world, true, ship):
			_update_boarding_bar_ui()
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

	# 1. Per-Sector Cosmic Nebula Halos (distinct atmosphere per star system!)
	var halos: Array = _current_sector_theme.get("nebula_halos", [])
	if not halos.is_empty():
		for h in halos:
			var hp_arr: Array = h.get("pos", [0, 0])
			var hc := Color(str(h.get("color", "#11446E")))
			hc.a = float(h.get("alpha", 0.14))
			world_backdrop.draw_circle(Vector2(float(hp_arr[0]), float(hp_arr[1])), float(h.get("radius", 3000.0)), hc)
	else:
		world_backdrop.draw_circle(Vector2(1800, -1400), 2600.0, Color(0.06, 0.22, 0.38, 0.14))
		world_backdrop.draw_circle(Vector2(-2600, 1400), 2400.0, Color(0.14, 0.10, 0.30, 0.14))
		world_backdrop.draw_circle(Vector2(4400, 1600), 2800.0, Color(0.30, 0.08, 0.26, 0.11))

	# 1b. Glowing Multi-Layer Ion-Nebulae, Drifting Ion Spores & Active Random Events!
	var font := UiThemeFactory.get_mono_font()
	var lbl_sz := int(clampf(13.0 / maxf(0.14, current_zoom), 13.0, 44.0))
	if _event_director != null:
		_event_director.draw_nebulae_and_events(world_backdrop, _world_anim_t, font, lbl_sz)
		if _event_director.ion_flash_alpha > 0.01:
			world_backdrop.draw_circle(center, 1800.0, Color(0.28, 0.85, 1.0, _event_director.ion_flash_alpha * 0.45))

	# 2. Crisp Starfield
	for st in _stars:
		var c: Color = st["col"]
		c.a = float(st["alpha"])
		world_backdrop.draw_circle(st["pos"], float(st["r"]), c)

	# 3. Clean Tactical Coordinate Grid
	var grid_step := 512.0
	var extent := 11000.0
	var start_x: float = floorf((center.x - extent) / grid_step) * grid_step
	var start_y: float = floorf((center.y - extent) / grid_step) * grid_step
	var grid_col := Color(0.09, 0.16, 0.28, 0.50)

	var x: float = start_x
	while x <= center.x + extent:
		world_backdrop.draw_line(Vector2(x, center.y - extent), Vector2(x, center.y + extent), grid_col, 1.4)
		x += grid_step
	var y: float = start_y
	while y <= center.y + extent:
		world_backdrop.draw_line(Vector2(center.x - extent, y), Vector2(center.x + extent, y), grid_col, 1.4)
		y += grid_step

	# 4. Sensor-Gated Visibility Bubble (dashed/crisp cyan ring like Style A!)
	var sensor_r := float(ship.metrics.get("sensor_strength_m", 2600.0))
	world_backdrop.draw_circle(center, sensor_r, Color(0.13, 0.89, 1.0, 0.038))
	world_backdrop.draw_arc(center, sensor_r, 0.0, TAU, 112, Color(0.13, 0.89, 1.0, 0.58), 3.2)
	world_backdrop.draw_arc(center, sensor_r * 1.75, 0.0, TAU, 112, Color(0.95, 0.69, 0.2, 0.20), 2.0)

	world_backdrop.draw_string(font, center + Vector2(sensor_r * 0.48, -sensor_r * 0.72), "SENSOR-RADIUS: %.0f m (MK-I)" % sensor_r, HORIZONTAL_ALIGNMENT_LEFT, -1, lbl_sz, Color("#22E3FF"))

	# 5. Autopilot Waypoint Curve
	if ship.autopilot_active:
		world_backdrop.draw_line(center, ship.autopilot_target, Color(0.13, 0.89, 1.0, 0.82), 3.4)
		world_backdrop.draw_arc(ship.autopilot_target, 32.0, 0, TAU, 24, Color("#22E3FF"), 3.2)
		world_backdrop.draw_string(font, ship.autopilot_target + Vector2(42, 8), "PILOT-BOT ZIEL", HORIZONTAL_ALIGNMENT_LEFT, -1, lbl_sz, Color("#22E3FF"))

	# 6. Sector Contacts: Giant 3D Normal-Mapped Space Stations, Planets & True-Scale Ships!
	for ct in _sector_contacts:
		var pos: Vector2 = ct["pos"]
		var dist := center.distance_to(pos)
		var col := Color(str(ct["color"]))
		var ctype := str(ct["type"])
		var sz := float(ct.get("size", 560.0))
		# Giant celestial bodies & megastructures remain visually visible across the sector!
		var vis_range := maxf(sensor_r + sz * 0.65, float(ct.get("profile_m", 2000.0)) * 1.35) if ctype in ["planet", "station", "casino", "wreck"] else sensor_r
		if dist <= vis_range:
			var ang := float(ct.get("angle", 0.0))
			if ctype == "patrol":
				var cone_range := float(ct.get("cone_range", 740.0))
				var cone_half := float(ct.get("cone_half", 0.35))
				var pursuing := bool(ct.get("pursuit", false))
				var searching := bool(ct.get("searching", false))
				var hunting := bool(ct.get("hunting_pirate", false))
				var cone_col := Color(0.95, 0.25, 0.30, 0.34) if pursuing else (Color(0.95, 0.69, 0.20, 0.26) if hunting else Color(0.9, 0.22, 0.34, 0.20))
				var cone := PackedVector2Array([
					pos,
					pos + Vector2(cone_range, 0).rotated(ang - cone_half),
					pos + Vector2(cone_range, 0).rotated(ang + cone_half),
				])
				world_backdrop.draw_colored_polygon(cone, cone_col)
				world_backdrop.draw_polyline(PackedVector2Array([cone[0], cone[1], cone[2], cone[0]]), Color(0.9, 0.22, 0.34, 0.75 if pursuing else 0.55), 2.0)
				if searching:
					world_backdrop.draw_string(font, pos + Vector2(60, 48), "? SUCHE IM NEBEL...", HORIZONTAL_ALIGNMENT_LEFT, -1, lbl_sz, Color("#F2B134"))
				elif pursuing:
					world_backdrop.draw_string(font, pos + Vector2(60, 48), "! VERFOLGUNG !", HORIZONTAL_ALIGNMENT_LEFT, -1, lbl_sz, Color("#FF3E56"))
				elif hunting:
					world_backdrop.draw_string(font, pos + Vector2(60, 48), "⚔ JAGT PIRATEN!", HORIZONTAL_ALIGNMENT_LEFT, -1, lbl_sz, Color("#22E3FF"))

			var tex: Texture2D = _sector_tex.get(str(ct.get("tex_key", "")))
			if tex != null:
				world_backdrop.draw_set_transform(pos, ang, Vector2.ONE)
				world_backdrop.draw_texture_rect(tex, Rect2(-sz * 0.5, -sz * 0.5, sz, sz), false)
				world_backdrop.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			else:
				world_backdrop.draw_arc(pos, sz * 0.25, 0, TAU, 32, col, 3.0)
			# If a CPC Customs Corvette is actively docked inspecting this freighter, draw the clamped patrol + glowing docking bridge!
			if bool(ct.get("under_inspection", false)):
				var itex: Texture2D = _sector_tex.get(str(ct.get("inspector_tex_key", "patrol_corvette")))
				var side_vec := Vector2(0, 1).rotated(ang) * (sz * 0.44)
				var insp_pos := pos + side_vec
				world_backdrop.draw_line(pos + side_vec * 0.45, insp_pos, Color("#F2B134"), 10.0)
				world_backdrop.draw_line(pos + side_vec * 0.45, insp_pos, Color("#22E3FF"), 3.5)
				if itex != null:
					world_backdrop.draw_set_transform(insp_pos, ang + PI * 0.5, Vector2.ONE)
					world_backdrop.draw_texture_rect(itex, Rect2(-210, -210, 420, 420), false)
					world_backdrop.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				var bp := 0.5 + 0.5 * sin(_world_anim_t * 6.0)
				world_backdrop.draw_arc(pos - Vector2.RIGHT.rotated(ang) * (sz * 0.42), 28.0 + bp * 16.0, 0.0, TAU, 24, Color("#FF3E8A"), 2.4)
			var tag_ext := " [LANDUNG / BAR]" if bool(ct.get("landable", false)) else (" [KLICK/F: FUNK & ENTERN]" if bool(ct.get("boardable", false)) else "")
			world_backdrop.draw_string(font, pos + Vector2(sz * 0.36, -sz * 0.22), "%s%s (%.0fm)" % [str(ct["name"]), tag_ext, dist], HORIZONTAL_ALIGNMENT_LEFT, -1, lbl_sz, col)
		elif dist <= sensor_r * 2.4:
			world_backdrop.draw_arc(pos, 38.0, 0, TAU, 20, Color(0.95, 0.69, 0.2, 0.62), 2.8)
			world_backdrop.draw_circle(pos, 11.0, Color("#F2B134"))
			world_backdrop.draw_string(font, pos + Vector2(48, 8), "UNBEKANNTER KONTAKT (%.0fm)" % dist, HORIZONTAL_ALIGNMENT_LEFT, -1, lbl_sz, Color(0.95, 0.69, 0.2, 0.88))

	# 7. Stranded Distress Ships (Preserved Legacy Hulls with Flashing SOS Beacons!)
	var sos_pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.006)
	for ev in _distress_events:
		var epos: Vector2 = ev["pos"]
		var edist := center.distance_to(epos)
		var rescued := bool(ev.get("rescued", false))
		var etex: Texture2D = _sector_tex.get(str(ev.get("tex_key", "")))
		var esz := float(ev.get("size", 580.0))
		if edist <= sensor_r * 1.55:
			if etex != null:
				world_backdrop.draw_set_transform(epos, float(ev.get("angle", 0.0)), Vector2.ONE)
				world_backdrop.draw_texture_rect(etex, Rect2(-esz * 0.5, -esz * 0.5, esz, esz), false)
				world_backdrop.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			if not rescued:
				var ring_r := esz * 0.42 + sos_pulse * 95.0
				world_backdrop.draw_arc(epos, ring_r, 0.0, TAU, 36, Color(0.95, 0.69, 0.20, 0.85 * (1.0 - sos_pulse * 0.5)), 3.2)
				world_backdrop.draw_string(font, epos + Vector2(esz * 0.42, -32), "%s (%.0fm)" % [str(ev["name"]), edist], HORIZONTAL_ALIGNMENT_LEFT, -1, lbl_sz, Color("#F2B134"))
			else:
				world_backdrop.draw_string(font, epos + Vector2(esz * 0.42, -24), "GERETTET: %s" % str(ev["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, lbl_sz, Color("#3CE89E"))
		elif not rescued:
			world_backdrop.draw_arc(epos, 38.0 + sos_pulse * 26.0, 0.0, TAU, 24, Color(0.95, 0.69, 0.20, 0.72), 2.8)
			world_backdrop.draw_string(font, epos + Vector2(46, 8), "SOS-NOTRUF (%.0fm)" % edist, HORIZONTAL_ALIGNMENT_LEFT, -1, lbl_sz, Color("#F2B134"))


func _draw_selection_overlay() -> void:
	if _box_selecting:
		var r := Rect2(_box_start_world, _box_end_world - _box_start_world).abs()
		selection_overlay.draw_rect(r, Color(0.13, 0.89, 1.0, 0.14))
		selection_overlay.draw_rect(r, Color("#22E3FF"), false, 1.8)


func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 10 # Über RetroFx-Welt-Ebene (Layer 2) -> HUD-Text bleibt 100% scharf!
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
	thbox.add_theme_constant_override("separation", 5)
	top.add_child(thbox)

	_brand_lbl = Label.new()
	_brand_lbl.text = "◈ %s" % ship.grid.ship_name.to_upper()
	UiThemeFactory.style_header_label(_brand_lbl, 13, "#22E3FF")
	thbox.add_child(_brand_lbl)

	_zoom_mode_lbl = Label.new()
	UiThemeFactory.style_mono_label(_zoom_mode_lbl, 11, "#F2B134")
	thbox.add_child(_zoom_mode_lbl)

	_top_status_lbl = Label.new()
	_top_status_lbl.text = "IM SEKTOR"
	UiThemeFactory.style_mono_label(_top_status_lbl, 11, "#3CE89E")
	thbox.add_child(_top_status_lbl)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thbox.add_child(sp)

	_telemetry_pill_lbl = Label.new()
	UiThemeFactory.style_mono_label(_telemetry_pill_lbl, 11, "#CFE2F5")
	thbox.add_child(_telemetry_pill_lbl)

	_transponder_btn = Button.new()
	_transponder_btn.add_theme_font_size_override("font_size", 11)
	_transponder_btn.pressed.connect(func(): GameState.set_transponder(not GameState.transponder_active); _update_dynamic_hud())
	thbox.add_child(_transponder_btn)

	_dock_status_btn = Button.new()
	_dock_status_btn.add_theme_font_size_override("font_size", 11)
	_dock_status_btn.pressed.connect(_toggle_dock_action)
	thbox.add_child(_dock_status_btn)

	_build_toggle_btn = Button.new()
	_build_toggle_btn.text = "⚒ BAU [B]"
	_build_toggle_btn.add_theme_font_size_override("font_size", 11)
	UiThemeFactory.style_button(_build_toggle_btn, false, "#3CE89E")
	_build_toggle_btn.pressed.connect(_toggle_build_bar)
	thbox.add_child(_build_toggle_btn)

	_map_btn = Button.new()
	_map_btn.text = "✦ KARTE [M]"
	_map_btn.add_theme_font_size_override("font_size", 11)
	UiThemeFactory.style_button(_map_btn, false, "#F2B134")
	_map_btn.pressed.connect(func():
		if _star_map != null and _star_map.visible:
			_star_map.close_map(0.24)
		else:
			_open_star_map(StarMapOverlay.MODE_SOLAR)
	)
	thbox.add_child(_map_btn)

	var log_btn := Button.new()
	log_btn.text = "📖 LOG [L]"
	log_btn.add_theme_font_size_override("font_size", 11)
	UiThemeFactory.style_button(log_btn, false, "#3CE89E")
	log_btn.pressed.connect(func():
		if _codex_overlay != null and _codex_overlay.visible:
			_codex_overlay.close_codex()
		else:
			_open_codex()
	)
	thbox.add_child(log_btn)

	var man_btn := Button.new()
	man_btn.text = "▓ MANUAL [H]"
	man_btn.add_theme_font_size_override("font_size", 11)
	man_btn.tooltip_text = "MU/TH/UR 6000 CRT-Handbuch mit animierten Wireframe-Skizzen [H]"
	UiThemeFactory.style_button(man_btn, false, "#33FF88")
	man_btn.pressed.connect(func():
		if _manual_overlay != null and _manual_overlay.visible:
			_manual_overlay.close_manual()
		else:
			_open_manual()
	)
	thbox.add_child(man_btn)

	_drawer_toggle_btn = Button.new()
	_drawer_toggle_btn.text = "☰ WERFT"
	_drawer_toggle_btn.add_theme_font_size_override("font_size", 11)
	UiThemeFactory.style_button(_drawer_toggle_btn, false, "#22E3FF")
	_drawer_toggle_btn.pressed.connect(func():
		_drawer_panel.visible = not _drawer_panel.visible
		UiThemeFactory.style_button(_drawer_toggle_btn, _drawer_panel.visible, "#22E3FF")
		if _drawer_panel.visible:
			_complete_tutorial("dockyard")
			_rebuild_crew_market_ui()
			_refresh_engine_buttons()
			_refresh_ship_switch_buttons()
	)
	thbox.add_child(_drawer_toggle_btn)

	var ctrl_btn := Button.new()
	ctrl_btn.text = "[F1]"
	ctrl_btn.add_theme_font_size_override("font_size", 11)
	ctrl_btn.tooltip_text = "Steuerung, Grafik, Save/Load & End-Credits [F1]"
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

	# --- LEFT TACTICAL SQUAD & MISSION HUD (Signature FREEPORT VECTOR Avionics Style!) ---
	var left_panel := PanelContainer.new()
	left_panel.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	left_panel.offset_left = 14
	left_panel.offset_right = 332
	left_panel.offset_top = 66
	left_panel.offset_bottom = -84
	left_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#091324", "#22E3FF", 1, 6, 0.90))
	root.add_child(left_panel)

	var lvbox := VBoxContainer.new()
	lvbox.add_theme_constant_override("separation", 6)
	left_panel.add_child(lvbox)

	var sq_title := Label.new()
	sq_title.text = "◈ SQUAD & STATIONEN (CREW-POSTEN)"
	UiThemeFactory.style_header_label(sq_title, 12, "#22E3FF")
	lvbox.add_child(sq_title)

	# Live FTL-Style Ship Station Manning Strip!
	_station_strip_lbl = UiThemeFactory.make_label("POSTEN: BRÜCKE ○  REAKTOR ○  SENSOR ○  SCHLEUSE ○", 9, "#F2B134", true)
	lvbox.add_child(_station_strip_lbl)

	# 1-Click Squad Group Selection Tabs [ALLE | 1 | 2 | 3 | 4]
	var grp_row := HBoxContainer.new()
	grp_row.add_theme_constant_override("separation", 3)
	var all_b := Button.new()
	all_b.text = "ALLE"
	all_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_button(all_b, false, "#3CE89E")
	all_b.add_theme_font_size_override("font_size", 11)
	all_b.pressed.connect(func():
		for u in ship.units:
			if u.kind != CrewUnit.Kind.PASSENGER and u.kind != CrewUnit.Kind.CRITTER:
				u.selected = true
				u.queue_redraw()
		_rebuild_squad_hud()
	)
	grp_row.add_child(all_b)
	for g_idx in range(1, 5):
		var gb := Button.new()
		gb.text = "[%d]" % g_idx
		gb.custom_minimum_size = Vector2(36, 0)
		UiThemeFactory.style_button(gb, false, "#22E3FF")
		gb.add_theme_font_size_override("font_size", 11)
		var g_num := g_idx
		gb.pressed.connect(func(): _select_group(g_num))
		grp_row.add_child(gb)
	lvbox.add_child(grp_row)

	var st_row := HBoxContainer.new()
	st_row.add_theme_constant_override("separation", 4)
	for st in ["AUTO", "GUARD", "BREACH"]:
		var sb := Button.new()
		sb.text = st
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiThemeFactory.style_button(sb, st == _active_stance)
		sb.add_theme_font_size_override("font_size", 11)
		sb.pressed.connect(func(): _set_selected_stance(st))
		st_row.add_child(sb)
		_stance_btns[st] = sb
	lvbox.add_child(st_row)

	# 1-Click Tactical Deck Quick-Orders (Follow Captain / Bridge / Airlock / Repair)
	var cmd_row := HBoxContainer.new()
	cmd_row.add_theme_constant_override("separation", 3)
	for cmd_pair in [["FOLGEN", "follow"], ["BRÜCKE", "bridge"], ["SCHLEUSE", "airlock"], ["REP", "repair"]]:
		var cb := Button.new()
		cb.text = str(cmd_pair[0])
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiThemeFactory.style_button(cb, false, "#8CA7C4")
		cb.add_theme_font_size_override("font_size", 10)
		var cid := str(cmd_pair[1])
		cb.pressed.connect(func(): _issue_squad_quick_order(cid))
		cmd_row.add_child(cb)
	lvbox.add_child(cmd_row)

	var od_btn := Button.new()
	od_btn.text = "⚡ STIM-OVERDRIVE (+45% TEMPO)"
	UiThemeFactory.style_button(od_btn, true, "#F2B134")
	od_btn.add_theme_font_size_override("font_size", 11)
	od_btn.pressed.connect(_trigger_squad_overdrive)
	lvbox.add_child(od_btn)

	var sq_scroll := ScrollContainer.new()
	sq_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lvbox.add_child(sq_scroll)
	_squad_vbox = VBoxContainer.new()
	_squad_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_squad_vbox.add_theme_constant_override("separation", 6)
	sq_scroll.add_child(_squad_vbox)

	# Live Sector / Nebula / Active Quest Telemetry Footer inside Left Panel!
	_squad_status_panel = PanelContainer.new()
	_squad_status_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0C1B30", "#294A70", 1, 5, 0.94))
	_squad_status_lbl = UiThemeFactory.make_label("SEKTOR: KESTREL-RAND  •  AUFTRÄGE: 0", 10, "#8CA7C4")
	_squad_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_squad_status_panel.add_child(_squad_status_lbl)
	lvbox.add_child(_squad_status_panel)

	# --- COLLAPSIBLE RIGHT DRAWER (Triebwerks-Bucht, Crew-Markt, Schiffs-Werft, Reparatur, Lackierung!) ---
	_drawer_panel = PanelContainer.new()
	_drawer_panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_drawer_panel.offset_left = -378
	_drawer_panel.offset_right = -14
	_drawer_panel.offset_top = 64
	_drawer_panel.offset_bottom = -268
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

	_bot_slot_box = VBoxContainer.new()
	_bot_slot_box.add_theme_constant_override("separation", 5)
	dvbox.add_child(_bot_slot_box)

	_dock_drawer_banner = Label.new()
	_dock_drawer_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiThemeFactory.style_mono_label(_dock_drawer_banner, 11, "#3CE89E")
	dvbox.add_child(_dock_drawer_banner)

	# Wreck Salvage & Physical Airlock Boarding Button (shown when docked at any Wreck!)
	_wreck_salvage_btn = Button.new()
	_wreck_salvage_btn.text = "⚓ SCHLEUSENBRÜCKE KOPPELN — AN BORD GEHEN!"
	_wreck_salvage_btn.visible = false
	UiThemeFactory.style_cta_button(_wreck_salvage_btn, "#F2B134", "#FFE08A")
	_wreck_salvage_btn.pressed.connect(_trigger_wreck_rescue)
	dvbox.add_child(_wreck_salvage_btn)

	# --- 1. SWAPPABLE MOD-SAMPLE ENGINE BAY ---
	var eng_title := Label.new()
	eng_title.text = "TRIEBWERKS-BUCHT (MOD-SAMPLE-SOUNDS):"
	UiThemeFactory.style_mono_label(eng_title, 11, "#22E3FF")
	dvbox.add_child(eng_title)

	for ed in DataRegistry.get_list("engines"):
		var eid := str(ed["id"])
		var erow := HBoxContainer.new()
		erow.add_theme_constant_override("separation", 4)
		var prev_b := Button.new()
		prev_b.text = "🔊"
		prev_b.tooltip_text = "Triebwerk-Sound Probehören"
		prev_b.custom_minimum_size = Vector2(32, 0)
		UiThemeFactory.style_button(prev_b, false, str(ed.get("exhaust_color", "#22E3FF")))
		prev_b.pressed.connect(func():
			var am_p := get_node_or_null("/root/AudioManager")
			if am_p != null and am_p.has_method("preview_engine_profile"):
				am_p.call("preview_engine_profile", eid)
			_push_log("TRIEBWERK", "Hörprobe: %s (%s)" % [str(ed["name"]), str(ed.get("desc", ""))])
		)
		erow.add_child(prev_b)

		var eb := Button.new()
		eb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		eb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		eb.clip_text = true
		eb.tooltip_text = str(ed.get("desc", ""))
		eb.pressed.connect(func(): _on_select_engine(eid))
		erow.add_child(eb)
		_engine_btns[eid] = eb
		dvbox.add_child(erow)
	_refresh_engine_buttons()

	# --- 2. STATION CREW RECRUITMENT BOARD ---
	var crew_hdr_row := HBoxContainer.new()
	var crew_title := Label.new()
	crew_title.text = "CREW ANHEUERN (STATION):"
	crew_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_mono_label(crew_title, 11, "#3CE89E")
	crew_hdr_row.add_child(crew_title)
	var refresh_crew_b := Button.new()
	refresh_crew_b.text = "↻ NEU"
	UiThemeFactory.style_button(refresh_crew_b, false, "#3CE89E")
	refresh_crew_b.pressed.connect(func(): _roll_crew_market(); _rebuild_crew_market_ui())
	crew_hdr_row.add_child(refresh_crew_b)
	dvbox.add_child(crew_hdr_row)

	_crew_market_box = VBoxContainer.new()
	_crew_market_box.add_theme_constant_override("separation", 5)
	dvbox.add_child(_crew_market_box)
	_rebuild_crew_market_ui()

	# --- 3. SHIPYARD / HANGAR (PROGRESSION PURCHASE & SWAP!) ---
	var sh_title := Label.new()
	sh_title.text = "SCHIFFS-WERFT & HANGAR (IM DOCK):"
	UiThemeFactory.style_mono_label(sh_title, 11, "#F2B134")
	dvbox.add_child(sh_title)

	for sh_def in DataRegistry.get_list("ships"):
		var sh_id := str(sh_def["id"])
		var sb := Button.new()
		sb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		sb.clip_text = true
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

	# Freeform Hull Paint Customizer (reflected in 2D AND 3D Star Wars Landing Cutscene!)
	var fp_title := Label.new()
	fp_title.text = "🎨 FREIE LACKIERUNG (PRIMÄR / SEKUNDÄR / AKZENT):"
	UiThemeFactory.style_mono_label(fp_title, 10, "#3CE89E")
	dvbox.add_child(fp_title)
	var fp_row := HBoxContainer.new()
	fp_row.add_theme_constant_override("separation", 4)
	_paint_pri_btn = ColorPickerButton.new()
	_paint_pri_btn.color = Color(str(GameState.custom_paint.get("primary", "#DCE6F0")))
	_paint_pri_btn.custom_minimum_size = Vector2(44, 28)
	_paint_pri_btn.tooltip_text = "Primärfarbe Hülle"
	_paint_sec_btn = ColorPickerButton.new()
	_paint_sec_btn.color = Color(str(GameState.custom_paint.get("secondary", "#2A3E59")))
	_paint_sec_btn.custom_minimum_size = Vector2(44, 28)
	_paint_sec_btn.tooltip_text = "Sekundärfarbe Panzerung"
	_paint_acc_btn = ColorPickerButton.new()
	_paint_acc_btn.color = Color(str(GameState.custom_paint.get("accent", "#22E3FF")))
	_paint_acc_btn.custom_minimum_size = Vector2(44, 28)
	_paint_acc_btn.tooltip_text = "Streifen- & Leuchtakzent"
	var apply_fp := func(_c: Color = Color.WHITE):
		if not _require_docked("Freie Lackierung"):
			return
		GameState.set_custom_paint(true, "#" + _paint_pri_btn.color.to_html(false), "#" + _paint_sec_btn.color.to_html(false), "#" + _paint_acc_btn.color.to_html(false))
		_paint_toggle_btn.text = "FREIE FARBE: AN"
		UiThemeFactory.style_button(_paint_toggle_btn, true, "#3CE89E")
	_paint_pri_btn.color_changed.connect(apply_fp)
	_paint_sec_btn.color_changed.connect(apply_fp)
	_paint_acc_btn.color_changed.connect(apply_fp)
	_paint_toggle_btn = Button.new()
	_paint_toggle_btn.text = "FREIE FARBE: AN" if bool(GameState.custom_paint.get("enabled", false)) else "FREIE FARBE: AUS"
	_paint_toggle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_button(_paint_toggle_btn, bool(GameState.custom_paint.get("enabled", false)), "#3CE89E")
	_paint_toggle_btn.pressed.connect(func():
		if not _require_docked("Freie Lackierung"):
			return
		var nxt := not bool(GameState.custom_paint.get("enabled", false))
		GameState.set_custom_paint(nxt, "#" + _paint_pri_btn.color.to_html(false), "#" + _paint_sec_btn.color.to_html(false), "#" + _paint_acc_btn.color.to_html(false))
		_paint_toggle_btn.text = "FREIE FARBE: AN" if nxt else "FREIE FARBE: AUS"
		UiThemeFactory.style_button(_paint_toggle_btn, nxt, "#3CE89E")
	)
	fp_row.add_child(_paint_pri_btn)
	fp_row.add_child(_paint_sec_btn)
	fp_row.add_child(_paint_acc_btn)
	fp_row.add_child(_paint_toggle_btn)
	dvbox.add_child(fp_row)

	# --- LIVE SHIP-BUILD / MODULE OUTFITTING BAR ([B] KEY!) ---
	_build_bar = PanelContainer.new()
	_build_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_build_bar.offset_left = 340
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
		var cat := str(mdef.get("category", "AUSSEN" if is_ext else "INNEN"))
		var cat_hex := str(mdef.get("category_color", "#F2B134" if is_ext else "#3CE89E"))
		var btn := Button.new()
		btn.text = "%s\n%d Cr [%s]" % [str(mdef["name"]).substr(0, 19), int(mdef["cost_credits"]), cat]
		btn.tooltip_text = "%s\n(Klick ODER direkt per Drag-&-Drop aufs Schiff ziehen!)" % str(mdef.get("desc", ""))
		btn.custom_minimum_size = Vector2(162, 48)
		UiThemeFactory.style_button(btn, false, cat_hex)
		btn.button_down.connect(func():
			_select_build_module(mid)
			_dragging_build_module = mid
		)
		btn.pressed.connect(func(): _dragging_build_module = "")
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

	# --- DISTRESS RESCUE PROMPT ([F] ÜBERLEBENDE RETTEN!) ---
	_rescue_prompt_panel = PanelContainer.new()
	_rescue_prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_rescue_prompt_panel.offset_left = -240
	_rescue_prompt_panel.offset_right = 240
	_rescue_prompt_panel.offset_top = -196
	_rescue_prompt_panel.offset_bottom = -146
	_rescue_prompt_panel.visible = false
	_rescue_prompt_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0D221E", "#3CE89E", 2, 6, 0.96, "#3CE89E"))
	var rh := HBoxContainer.new()
	rh.add_theme_constant_override("separation", 10)
	_rescue_prompt_panel.add_child(rh)
	_rescue_prompt_lbl = Label.new()
	_rescue_prompt_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_header_label(_rescue_prompt_lbl, 12, "#3CE89E")
	rh.add_child(_rescue_prompt_lbl)
	var rbtn := Button.new()
	rbtn.text = "[F] AKTION"
	UiThemeFactory.style_cta_button(rbtn, "#3CE89E", "#A6FFD6")
	rbtn.pressed.connect(func():
		if not _nearby_distress.is_empty():
			_begin_physical_boarding(str(_nearby_distress.get("name", "SOS-HAVARIST")), "wreck_rescue_drift", str(_nearby_distress.get("id", "")), 0)
		elif _event_director != null and not _event_director.active_event.is_empty() and not bool(_event_director.active_event.get("claimed", true)) and ship.global_position.distance_to(_event_director.active_event["pos"]) <= 620.0:
			_claim_active_random_event()
		elif not _nearby_boardable.is_empty():
			_open_npc_hail(_nearby_boardable)
	)
	rh.add_child(rbtn)
	root.add_child(_rescue_prompt_panel)

	# --- LIVE PHYSICAL BOARDING BRIDGE & TELEPORTER CONTROL BAR (Bottom-Center — never overlaps top banners!) ---
	_boarding_bar = PanelContainer.new()
	_boarding_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_boarding_bar.offset_left = -430
	_boarding_bar.offset_right = 430
	_boarding_bar.offset_top = -136
	_boarding_bar.offset_bottom = -82
	_boarding_bar.visible = false
	_boarding_bar.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0C1A2E", "#3CE89E", 2, 7, 0.97, "#3CE89E"))
	var bbh := HBoxContainer.new()
	bbh.add_theme_constant_override("separation", 6)
	_boarding_bar.add_child(bbh)
	_boarding_bar_lbl = UiThemeFactory.make_label("⚓ SCHLEUSENBRÜCKE AKTIV", 11, "#3CE89E", true)
	_boarding_bar_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boarding_bar_lbl.clip_text = true
	bbh.add_child(_boarding_bar_lbl)
	_airlock_lock_btn = Button.new()
	_airlock_lock_btn.text = "🚪 SCHLEUSE: AUF"
	UiThemeFactory.style_button(_airlock_lock_btn, true, "#3CE89E")
	_airlock_lock_btn.pressed.connect(func():
		var al := ship.grid.find_tile_of_type("AIRLOCK")
		if al != Vector2i(-1, -1):
			var lkd := ship.grid.toggle_door_lock(al)
			ship.queue_redraw()
			_push_log("SCHLEUSE", "Eigene Luftschleuse %s!" % ("VERRIEGELT" if lkd else "GEÖFFNET"))
			_update_boarding_bar_ui()
	)
	bbh.add_child(_airlock_lock_btn)
	var b_walk := Button.new()
	b_walk.text = "🚶 CREW RÜBER"
	UiThemeFactory.style_button(b_walk, true, "#22E3FF")
	b_walk.pressed.connect(func():
		if boarded_vessel == null or not boarded_vessel.active:
			return
		if ship.grid.is_airlock_locked():
			_push_log("SCHLEUSE", "Eigene Luftschleuse ist verriegelt — erst [🚪 SCHLEUSE] oder [O] öffnen!")
			return
		for u in ship.units:
			if u.selected and not u.is_disabled and u.kind != CrewUnit.Kind.PASSENGER and u.kind != CrewUnit.Kind.CRITTER:
				boarded_vessel.deploy_unit_via_bridge(u)
		if boarded_vessel.away_units.is_empty():
			boarded_vessel.deploy_unit_via_bridge(ship.captain_unit)
		_update_boarding_bar_ui()
	)
	bbh.add_child(b_walk)
	_beam_btn = Button.new()
	_beam_btn.text = "⚡ BEAMEN"
	UiThemeFactory.style_button(_beam_btn, false, "#F2B134")
	_beam_btn.pressed.connect(_toggle_beam_targeting)
	bbh.add_child(_beam_btn)
	var b_rec := Button.new()
	b_rec.text = "↩ RÜCK-BEAM"
	UiThemeFactory.style_button(b_rec, false, "#3CE89E")
	b_rec.pressed.connect(func():
		if boarded_vessel != null:
			var n := boarded_vessel.recall_all_away_units()
			_push_log("TELEPORTER", "%d Crew-Mitglied(er) sicher zurück an Bord geholt!" % n)
			_update_boarding_bar_ui()
	)
	bbh.add_child(b_rec)
	var b_dec := Button.new()
	b_dec.text = "🔓 ABKOPPELN [E]"
	UiThemeFactory.style_cta_button(b_dec, "#E63956", "#FF7B90")
	b_dec.pressed.connect(_end_physical_boarding)
	bbh.add_child(b_dec)
	root.add_child(_boarding_bar)

	# --- INTERACTIVE GUIDED TUTORIAL OVERLAY (Top-Right, collapsible & skippable!) ---
	_tutorial_overlay = TutorialOverlay.new()
	_tutorial_overlay.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_tutorial_overlay.offset_left = -356
	_tutorial_overlay.offset_right = -14
	_tutorial_overlay.offset_top = 64
	_tutorial_overlay.offset_bottom = 290
	var hide_tut := GameState.tutorial_dismissed or QaCapture.cli_docking_demo or QaCapture.cli_combat_demo or QaCapture.cli_open_gfx or QaCapture.cli_start_inspection
	_tutorial_overlay.visible = not hide_tut
	root.add_child(_tutorial_overlay)

	# --- RESCUE / DIALOGUE CUTSCENE MODAL (with Animated Talking Portrait!) ---
	_rescue_modal = _build_rescue_modal()
	_rescue_modal.visible = false
	root.add_child(_rescue_modal)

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
	keys_lbl.text = "MAUSRAD: Zoom (Deck ↔ Flug ↔ System ↔ Galaxie)  |  LMB: Konsolen / NPC-Funk  |  RMB: Squad / Autopilot  |  E: Dock/Landen  |  F: Entern  |  L: Story/Lore  |  F11: Vollbild"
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

	# --- SEAMLESS SOLAR SYSTEM & GALAXY HYPERSPACE MAP OVERLAY ---
	_star_map = StarMapOverlay.new()
	_star_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_star_map.autopilot_requested.connect(func(wp: Vector2, lbl: String):
		if is_docked and docking != null:
			docking.force_undock("Autopilot")
		ship.set_autopilot_waypoint(wp)
		_push_log("STERNENKARTE", "Autopilot-Kurs gesetzt auf %s!" % lbl)
	)
	_star_map.hyperspace_jump_requested.connect(_execute_hyperspace_jump)
	_star_map.planet_landing_requested.connect(func(_loc_id: String): _trigger_planet_landing(false))
	_star_map.map_closed.connect(func(ret_z: float):
		target_zoom = clampf(ret_z, 0.16, 2.8)
	)
	root.add_child(_star_map)

	# --- ATMOSPHERIC PLANET LANDING CUTSCENE + BAR/QUEST HUB OVERLAY ---
	_planet_hub = PlanetHubOverlay.new()
	_planet_hub.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_planet_hub.launched_to_orbit.connect(func():
		GameState.game_paused = false
		_push_log("ORBIT", "Start geglückt — zurück im Orbit! Sternenkarte [M] für Hyperraumsprünge.")
		_update_dynamic_hud()
	)
	_planet_hub.crew_hired.connect(func(cand: Dictionary):
		GameState.add_hired_crew(cand)
		ship.add_crew_member(cand)
		_rebuild_squad_hud()
		_update_dynamic_hud()
		_push_log("CREW", "%s in der Bar angeheuert!" % str(cand.get("name", "Crew")))
	)
	_planet_hub.ship_repaired_full.connect(func():
		ship.grid.repair_all_damage()
		ship.queue_redraw()
		_update_dynamic_hud()
	)
	root.add_child(_planet_hub)

	# --- SHIP-TO-SHIP EXTERIOR DOCKING & STEALTH BOARDING OVERLAY ---
	_boarding_overlay = ShipBoardingOverlay.new()
	_boarding_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_boarding_overlay.cargo_stolen.connect(func(item_id: String, cr: int):
		GameState.credits += cr
		if not item_id.is_empty():
			ship.grid.stow_retrieved_pod(item_id)
			ship._recompute_metrics()
			ship.queue_redraw()
		_update_dynamic_hud()
	)
	_boarding_overlay.boarding_closed.connect(func(alarm: bool, loot_txt: String):
		GameState.game_paused = false
		if alarm:
			_push_log("ENTER-ALARM", "ENTDECKT! Alarm ausgelöst (+1 Fahndungsstern)! Entkommen mit: %s" % loot_txt)
		else:
			_push_log("SCHLEICH-ENTER", "Lautlos abgedockt! Beute gesichert: %s" % loot_txt)
		_update_dynamic_hud()
	)
	root.add_child(_boarding_overlay)

	# --- SHIP-TO-SHIP INTERACTIVE NPC HAILING, TRADE, ROBBERY & AID OVERLAY ---
	_comms_overlay = CommsHailOverlay.new()
	_comms_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_comms_overlay.comms_closed.connect(func(): GameState.game_paused = false; _update_dynamic_hud())
	_comms_overlay.trade_item_acquired.connect(func(iid: String, cr_d: int, lbl: String):
		GameState.credits = maxi(0, GameState.credits + cr_d)
		if not iid.is_empty():
			ship.grid.stow_retrieved_pod(iid)
			ship._recompute_metrics()
			ship.queue_redraw()
		_push_log("FUNK-DEAL", "%s (%+d Cr)" % [lbl, cr_d])
		_update_dynamic_hud()
	)
	_comms_overlay.crew_recruited_from_hail.connect(func(q_body: String, _cname: String):
		var cand := NpcGenerator.generate_quirky_specialist(_rng, q_body, "Funk-Rekrut", true)
		GameState.add_hired_crew(cand)
		ship.add_crew_member(cand)
		_rebuild_squad_hud()
		_push_log("CREW", "%s hat sich deiner Crew per Funk angeschlossen!" % str(cand["name"]))
	)
	_comms_overlay.physical_boarding_requested.connect(func(tct: Dictionary, lid: String, sh: int):
		GameState.game_paused = false
		_begin_physical_boarding(str(tct.get("name", "FREMDES SCHIFF")), lid, str(tct.get("name", "")), sh)
	)
	root.add_child(_comms_overlay)

	# --- MULTI-CHAPTER STORY CAMPAIGN & UNLOCKABLE LORE CODEX ([L]) ---
	_codex_overlay = CodexStoryOverlay.new()
	_codex_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_codex_overlay.codex_closed.connect(func(): GameState.game_paused = false)
	_codex_overlay.finale_choice_made.connect(func(_cid: String, summary: String):
		_push_log("KAMPAGNE", summary)
		_update_dynamic_hud()
	)
	root.add_child(_codex_overlay)

	# --- MU/TH/UR 6000 RETRO CRT MANUAL OVERLAY ([H]) ---
	_manual_overlay = MutherManualOverlay.new()
	_manual_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_manual_overlay.manual_closed.connect(func(): GameState.game_paused = false)
	root.add_child(_manual_overlay)

	# --- EMERGENT RESCUED-CREW STORY ENCOUNTER MODAL ---
	_crew_hook_modal = _build_crew_hook_modal()
	_crew_hook_modal.visible = false
	root.add_child(_crew_hook_modal)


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

	# True Exclusive Fullscreen Mode Switcher (hides Windows Taskbar completely!)
	_display_mode_btn = Button.new()
	_display_mode_btn.text = _display_mode_label()
	UiThemeFactory.style_button(_display_mode_btn, GameState.display_mode != "windowed", "#3CE89E")
	_display_mode_btn.pressed.connect(func():
		GameState.cycle_display_mode()
		_display_mode_btn.text = _display_mode_label()
		UiThemeFactory.style_button(_display_mode_btn, GameState.display_mode != "windowed", "#3CE89E")
	)
	vb.add_child(_display_mode_btn)

	# GFX & Retro-FX (Downscale, Scanlines, Farbtiefe, …) — eigenes Modal.
	_gfx_open_btn = Button.new()
	_gfx_open_btn.text = "GRAFIK & RETRO-FX: %s  [Öffnet Bildschirmeinstellungen — 80er/90er-Look]" % _gfx_preset_label()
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

	# Save & Load Slots directly inside [F1] Modal (plus [F5] Quicksave / [F9] Quickload!)
	var sv_hdr := UiThemeFactory.make_label("💾 SPIELSTÄNDE SPEICHERN & LADEN ([F5] SCHNELLSAVE / [F9] SCHNELLLADEN):", 11, "#3CE89E", true)
	vb.add_child(sv_hdr)
	_save_slots_box = VBoxContainer.new()
	_save_slots_box.add_theme_constant_override("separation", 4)
	vb.add_child(_save_slots_box)
	_refresh_save_slots_ui()

	# End-Credits & CharGen-Return sauber im F1-Menü (End-Credits erst hier oder am Kampagnen-Ende!)
	var btn_row_misc := HBoxContainer.new()
	btn_row_misc.add_theme_constant_override("separation", 6)
	var ec_btn := Button.new()
	ec_btn.text = "END-CREDITS ANSEHEN"
	ec_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_button(ec_btn, false, "#F2B134")
	ec_btn.add_theme_font_size_override("font_size", 11)
	ec_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/ui/end_credits.tscn"))
	btn_row_misc.add_child(ec_btn)

	var cg_small := Button.new()
	cg_small.text = "NEUE KARRIERE (CHAR-GEN)"
	cg_small.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_button(cg_small, false, "#5A6E85")
	cg_small.add_theme_font_size_override("font_size", 11)
	cg_small.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/ui/char_gen.tscn"))
	btn_row_misc.add_child(cg_small)
	vb.add_child(btn_row_misc)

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
	modal.offset_top = -240
	modal.offset_bottom = 240
	modal.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0B1426", "#F2B134", 2, 7, 0.97, "#F2B134"))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 7)
	modal.add_child(vb)

	var h := Label.new()
	h.text = "GRAFIK & RETRO-FX — 80ER/90ER LOOK"
	UiThemeFactory.style_header_label(h, 15, "#F2B134")
	vb.add_child(h)

	var info := Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiThemeFactory.style_mono_label(info, 11, "#EAF2FA")
	info.text = "Fertige Looks oder Feinschliff: Downscale, Scanlines, Farbtiefe + Bayer-Dithering, Vignette, Chroma-Versatz & CRT-Krümmung. Standard CLEAN = gestochen scharfes HD; mit UI-Schutz bleibt Text auch im CRT-/Amiga-Look klar lesbar!"
	vb.add_child(info)

	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 6)
	vb.add_child(prow)
	for pid in ["clean", "amiga", "crt", "pixel90s"]:
		prow.add_child(_make_gfx_preset_button(String(pid)))

	for key in GFX_CYCLE_ORDER:
		vb.add_child(_make_gfx_cycle_button(String(key)))

	var ui_prot_btn := Button.new()
	ui_prot_btn.name = "world_only_toggle"
	ui_prot_btn.text = "UI-SCHUTZ: AN (RETRO-FX NUR AUF WELT, HUD BLEIBT SCHARF)"
	UiThemeFactory.style_button(ui_prot_btn, true, "#3CE89E")
	ui_prot_btn.add_theme_font_size_override("font_size", 11)
	ui_prot_btn.pressed.connect(func():
		var cur := bool(GameState.gfx_config.get("world_only", true))
		GameState.update_gfx_config("world_only", not cur)
		ui_prot_btn.text = "UI-SCHUTZ: AN (RETRO-FX NUR AUF WELT, HUD BLEIBT SCHARF)" if (not cur) else "UI-SCHUTZ: AUS (RETRO-FX ÜBER ALLES INKL. UI)"
		UiThemeFactory.style_button(ui_prot_btn, not cur, "#3CE89E")
	)
	vb.add_child(ui_prot_btn)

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
		_gfx_open_btn.text = "GRAFIK & RETRO-FX: %s  [Öffnet Bildschirmeinstellungen — 80er/90er-Look]" % _gfx_preset_label()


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
		var sdef := DataRegistry.get_by_id("ships", sid)
		var owned: bool = (sid in GameState.owned_ships)
		var active: bool = (sid == ship.grid.ship_id)
		var price := int(sdef.get("price_credits", 0))
		var sb: Button = _ship_switch_btns[sid]
		if active:
			sb.text = "★ %s  [AKTIV]" % str(sdef.get("name", sid))
		elif owned:
			sb.text = "⚓ %s  [IM HANGAR]" % str(sdef.get("name", sid))
		else:
			sb.text = "🛒 %s  (%d Cr)" % [str(sdef.get("name", sid)), price]
		UiThemeFactory.style_button(sb, active, "#F2B134" if owned else "#22E3FF")


func _refresh_engine_buttons() -> void:
	for eid in _engine_btns.keys():
		var ed := DataRegistry.get_by_id("engines", eid)
		var owned: bool = (eid in GameState.owned_engines)
		var active: bool = (eid == GameState.active_engine_id)
		var cost := int(ed.get("cost_credits", 0))
		var eb: Button = _engine_btns[eid]
		if active:
			eb.text = "★ %s  [AKTIV]" % str(ed.get("name", eid))
		elif owned:
			eb.text = "⚙ %s  [EINBAUEN]" % str(ed.get("name", eid))
		else:
			eb.text = "🛒 %s  (%d Cr)" % [str(ed.get("name", eid)), cost]
		UiThemeFactory.style_button(eb, active, str(ed.get("exhaust_color", "#22E3FF")))


func _on_select_engine(eid: String) -> void:
	if not _require_docked("Triebwerks-Wechsel"):
		return
	var res := GameState.buy_or_equip_engine(eid)
	_push_log("TRIEBWERK", str(res.get("reason", "")))
	if bool(res.get("ok", false)):
		ship._recompute_metrics()
		ship.queue_redraw()
		_refresh_engine_buttons()
		_update_dynamic_hud()
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("preview_engine_profile"):
			am.call("preview_engine_profile", eid)


func _rebuild_crew_market_ui() -> void:
	if _crew_market_box == null:
		return
	for ch in _crew_market_box.get_children():
		ch.queue_free()
	if _crew_candidates.is_empty():
		var empty_l := Label.new()
		empty_l.text = "Aktuell keine weiteren Bewerber — klicke [↻ NEU]."
		UiThemeFactory.style_mono_label(empty_l, 10, "#7EA6C9")
		_crew_market_box.add_child(empty_l)
		return
	for i in range(_crew_candidates.size()):
		var cand: Dictionary = _crew_candidates[i]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0E1A2E", "#244369", 1, 5, 0.94))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var thumb := PortraitRenderer.new()
		thumb.compact_card_mode = true
		thumb.show_wusel_preview = false
		thumb.custom_minimum_size = Vector2(44, 44)
		thumb.set_profile(cand["profile"])
		row.add_child(thumb)

		var inf := VBoxContainer.new()
		inf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		inf.add_theme_constant_override("separation", 2)
		var nl := Label.new()
		nl.text = "%s — %s" % [str(cand["profile"]["name"]), str(cand["role_title"])]
		UiThemeFactory.style_mono_label(nl, 11, "#EAF2FA")
		inf.add_child(nl)
		var pl := Label.new()
		pl.text = "Skills: %s" % ", ".join(cand["programs"])
		UiThemeFactory.style_mono_label(pl, 10, "#7EA6C9")
		inf.add_child(pl)
		row.add_child(inf)

		var cost := int(cand.get("hire_cost", 650))
		var hb := Button.new()
		hb.text = "%d Cr" % cost
		UiThemeFactory.style_button(hb, true, "#3CE89E")
		hb.pressed.connect(_hire_crew_candidate.bind(i))
		row.add_child(hb)
		_crew_market_box.add_child(card)


func _hire_crew_candidate(idx: int) -> void:
	if not _require_docked("Crew anheuern"):
		return
	if idx < 0 or idx >= _crew_candidates.size():
		return
	var cand: Dictionary = _crew_candidates[idx]
	var cost := int(cand.get("hire_cost", 650))
	if GameState.credits < cost:
		_push_log("CREW", "Nicht genug Credits (%d Cr benötigt)!" % cost)
		return
	GameState.credits -= cost
	_crew_candidates.remove_at(idx)
	GameState.add_hired_crew(cand)
	ship.add_crew_member(cand)
	_complete_tutorial("crew")
	_push_log("CREW", "%s angeheuert (-%d Cr) — meldet sich an der Luftschleuse zum Dienst!" % [str(cand["name"]), cost])
	_rebuild_crew_market_ui()
	_rebuild_squad_hud()
	_update_dynamic_hud()


func _build_rescue_modal() -> PanelContainer:
	var modal := PanelContainer.new()
	modal.set_anchors_preset(Control.PRESET_CENTER)
	modal.offset_left = -310
	modal.offset_right = 310
	modal.offset_top = -175
	modal.offset_bottom = 175
	modal.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0B1628", "#3CE89E", 2, 7, 0.97, "#3CE89E"))

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	modal.add_child(root)

	_rescue_title_lbl = Label.new()
	_rescue_title_lbl.text = "FUNK-NOTRUF // ÜBERLEBENDER AN BORD!"
	UiThemeFactory.style_header_label(_rescue_title_lbl, 15, "#3CE89E")
	root.add_child(_rescue_title_lbl)

	var mid := HBoxContainer.new()
	mid.add_theme_constant_override("separation", 14)
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(mid)

	var p_wrap := PanelContainer.new()
	p_wrap.custom_minimum_size = Vector2(168, 200)
	p_wrap.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#08111F", "#22E3FF", 1, 5, 1.0))
	_rescue_portrait = PortraitRenderer.new()
	_rescue_portrait.show_wusel_preview = false
	_rescue_portrait.set_anchors_preset(Control.PRESET_FULL_RECT)
	p_wrap.add_child(_rescue_portrait)
	mid.add_child(p_wrap)

	_rescue_body_lbl = Label.new()
	_rescue_body_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rescue_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiThemeFactory.style_mono_label(_rescue_body_lbl, 12, "#EAF2FA")
	mid.add_child(_rescue_body_lbl)

	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 8)
	root.add_child(btns)

	_rescue_accept_btn = Button.new()
	_rescue_accept_btn.text = "AN BORD NEHMEN (KOSTENLOSE CREW + PRÄMIE!)"
	_rescue_accept_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_cta_button(_rescue_accept_btn, "#3CE89E", "#A6FFD6")
	_rescue_accept_btn.pressed.connect(_confirm_rescue)
	btns.add_child(_rescue_accept_btn)

	var close_b := Button.new()
	close_b.text = "SPÄTER"
	UiThemeFactory.style_button(close_b, false, "#8AA1BC")
	close_b.pressed.connect(_close_rescue_modal)
	btns.add_child(close_b)
	return modal


func _open_rescue_dialog(ev: Dictionary) -> void:
	_active_rescue_event = ev
	_active_rescue_candidate = NpcGenerator.generate_crew_candidate(_rng, "Gerettet", true)
	_rescue_title_lbl.text = "RETTUNG // " + str(ev.get("name", "NOTRUF"))
	var c_name := str(_active_rescue_candidate["name"])
	var role_t := str(_active_rescue_candidate["role_title"])
	var reward := int(ev.get("reward_credits", 850))
	_rescue_body_lbl.text = "»%s«\n\nÜBERLEBENDER: %s\nSPEZIALGEBIET: %s (%s)\nBERGUNGS-PRÄMIE: +%d Cr\n\nDer Gerettete tritt deiner Crew kostenlos bei!" % [
		str(ev.get("story", "Danke für die Rettung, Captain!")),
		c_name, role_t, ", ".join(_active_rescue_candidate["programs"]), reward,
	]
	_rescue_portrait.set_profile(_active_rescue_candidate["profile"])
	_rescue_portrait.speak_for(4.5, "happy")
	GameState.game_paused = true
	_rescue_modal.visible = true


func _confirm_rescue() -> void:
	if _active_rescue_event.is_empty():
		_close_rescue_modal()
		return
	var ev_id := str(_active_rescue_event.get("id", "rescue"))
	var reward := int(_active_rescue_event.get("reward_credits", 850))
	_active_rescue_event["rescued"] = true
	if _active_rescue_event.has("light") and is_instance_valid(_active_rescue_event["light"]):
		(_active_rescue_event["light"] as PointLight2D).color = Color("#3CE89E")
		(_active_rescue_event["light"] as PointLight2D).energy = 0.22
	if not (ev_id in GameState.salvaged_locations):
		GameState.salvaged_locations.append(ev_id)
	GameState.credits += reward
	GameState.rescued_crew_count += 1
	GameState.add_hired_crew(_active_rescue_candidate)
	GameState.register_rescued_crew_story(_active_rescue_candidate)
	ship.add_crew_member(_active_rescue_candidate)
	EventBus.distress_rescued.emit(ev_id, reward)
	_complete_tutorial("crew")
	_push_log("RETTUNG", "%s gerettet & an Bord aufgenommen (+%d Cr Bergungsprämie)!" % [str(_active_rescue_candidate["name"]), reward])
	_close_rescue_modal()
	_rebuild_squad_hud()
	_update_dynamic_hud()


func _close_rescue_modal() -> void:
	_rescue_modal.visible = false
	GameState.game_paused = false
	_active_rescue_event = {}


func _trigger_wreck_rescue() -> void:
	_drawer_panel.visible = false
	_begin_physical_boarding(docked_station_name if not docked_station_name.is_empty() else "WRACK: DRIFT-04", "wreck_rescue_drift", "die_drift", 0)


func _display_mode_label() -> String:
	match GameState.display_mode:
		"exclusive_fullscreen":
			return "BILDSCHIRM: ECHTES VOLLBILD (OHNE TASKLEISTE) [F11 / Alt+Enter]"
		"borderless":
			return "BILDSCHIRM: RANDLOSES VOLLBILD [F11 / Alt+Enter]"
	return "BILDSCHIRM: FENSTERMODUS (1280×720) [Klick oder F11 für Vollbild]"


func _open_npc_hail(ct: Dictionary) -> void:
	if _comms_overlay == null:
		return
	ship.velocity = Vector2.ZERO
	ship.clear_autopilot()
	GameState.game_paused = true
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "comms_blip", 1.05, -5.0)
	_comms_overlay.open_hail(ct)


func _open_codex() -> void:
	if _codex_overlay == null:
		return
	GameState.game_paused = true
	_codex_overlay.open_codex()


func _open_manual(chapter: int = -1) -> void:
	if _manual_overlay == null:
		return
	GameState.game_paused = true
	_manual_overlay.open_manual(chapter)


func _build_world_save_snapshot() -> Dictionary:
	return {
		"ship_grid": ship.grid.export_save_snapshot() if ship != null else {},
		"ship_pos": [ship.global_position.x, ship.global_position.y] if ship != null else [0.0, 0.0],
		"ship_rot": ship.rotation if ship != null else 0.0,
		"is_docked": is_docked,
		"docked_station_name": docked_station_name,
	}


func _apply_loaded_world_snapshot(snap: Dictionary) -> void:
	if ship == null or snap.is_empty():
		return
	if snap.get("ship_grid") is Dictionary:
		ship.grid.apply_save_snapshot(snap["ship_grid"])
		ship._rebuild_interior_lights()
		ship._recompute_metrics()
		ship.queue_redraw()
	var sp_arr: Variant = snap.get("ship_pos", [])
	if sp_arr is Array and (sp_arr as Array).size() == 2:
		ship.global_position = Vector2(float(sp_arr[0]), float(sp_arr[1]))
	ship.rotation = float(snap.get("ship_rot", ship.rotation))
	_set_docked(bool(snap.get("is_docked", true)), str(snap.get("docked_station_name", "")))
	_push_log("SPIELSTAND", "Spielstand erfolgreich geladen! (Seed: %s)" % GameState.galaxy_seed)


func _save_to_slot(slot_id: String) -> void:
	var res := GameState.save_game(slot_id, _build_world_save_snapshot())
	if bool(res.get("ok", false)):
		_push_log("SPEICHERN", "💾 Gespeichert in [%s]: %s" % [slot_id.to_upper(), str(res.get("summary", ""))])
	else:
		_push_log("SPEICHERN", "Fehler: " + str(res.get("reason", "")))
	_refresh_save_slots_ui()


func _load_from_slot(slot_id: String) -> void:
	var res := GameState.load_game(slot_id)
	if not bool(res.get("ok", false)):
		_push_log("LADEN", str(res.get("reason", "Kein Spielstand vorhanden.")))
		return
	get_tree().change_scene_to_file("res://scenes/world/deck_and_flight.tscn")


func _refresh_save_slots_ui() -> void:
	if _save_slots_box == null:
		return
	for ch in _save_slots_box.get_children():
		ch.queue_free()
	for s in GameState.list_save_slots():
		var sid := str(s["slot_id"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		var lbl := UiThemeFactory.make_label("%s: %s" % [sid.to_upper(), str(s["summary"]).substr(0, 38)], 10, "#DCE6F0" if bool(s["exists"]) else "#6B84A0")
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)
		var sb := Button.new()
		sb.text = "SAVE"
		UiThemeFactory.style_button(sb, false, "#3CE89E")
		sb.add_theme_font_size_override("font_size", 10)
		sb.pressed.connect(func(): _save_to_slot(sid))
		row.add_child(sb)
		var lb := Button.new()
		lb.text = "LOAD"
		lb.disabled = not bool(s["exists"])
		UiThemeFactory.style_button(lb, bool(s["exists"]), "#22E3FF")
		lb.add_theme_font_size_override("font_size", 10)
		lb.pressed.connect(func(): _load_from_slot(sid))
		row.add_child(lb)
		_save_slots_box.add_child(row)


func _build_crew_hook_modal() -> PanelContainer:
	var modal := PanelContainer.new()
	modal.set_anchors_preset(Control.PRESET_CENTER)
	modal.offset_left = -390
	modal.offset_right = 390
	modal.offset_top = -230
	modal.offset_bottom = 230
	modal.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#091324", "#FF3E8A", 2, 9, 0.98, "#FF3E8A"))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	modal.add_child(vb)
	_crew_hook_title = UiThemeFactory.make_label("CREW-SCHICKSAL", 16, "#FF3E8A", true)
	vb.add_child(_crew_hook_title)
	var mid := HBoxContainer.new()
	mid.add_theme_constant_override("separation", 12)
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(mid)
	_crew_hook_p1 = PortraitRenderer.new()
	_crew_hook_p1.show_wusel_preview = false
	_crew_hook_p1.custom_minimum_size = Vector2(148, 175)
	mid.add_child(_crew_hook_p1)
	_crew_hook_body = UiThemeFactory.make_label("", 12, "#EAF2FA")
	_crew_hook_body.autowrap_mode = TextServer.AUTOWRAP_WORD
	_crew_hook_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_child(_crew_hook_body)
	_crew_hook_p2 = PortraitRenderer.new()
	_crew_hook_p2.show_wusel_preview = false
	_crew_hook_p2.custom_minimum_size = Vector2(148, 175)
	mid.add_child(_crew_hook_p2)
	_crew_hook_btns = VBoxContainer.new()
	_crew_hook_btns.add_theme_constant_override("separation", 6)
	vb.add_child(_crew_hook_btns)
	return modal


func _open_crew_story_encounter(hook: Dictionary) -> void:
	if _crew_hook_modal == null:
		return
	_active_crew_hook = hook
	hook["stage"] = 2
	var script := DynamicQuestEngine.build_encounter_script(hook)
	_crew_hook_title.text = str(script["title"])
	_crew_hook_body.text = str(script["intro"])
	_crew_hook_p1.set_profile(hook.get("crew_profile", {}))
	_crew_hook_p1.speak_for(3.0, "worried" if bool(script["is_betrayal"]) else "happy")
	_crew_hook_p2.set_profile({
		"name": str(hook.get("relative_name", "Fremder")),
		"body_type_id": str(hook.get("relative_body", "athletic_m")),
		"hair_color_hex": str(hook.get("relative_hair", "#F2B134")),
		"outfit_trim_hex": "#E63956" if bool(script["is_betrayal"]) else "#3CE89E",
	})
	_crew_hook_p2.speak_for(3.0, "angry" if bool(script["is_betrayal"]) else "happy")
	for ch in _crew_hook_btns.get_children():
		ch.queue_free()
	for choice in script["choices"]:
		var cb := Button.new()
		cb.text = str(choice["label"])
		cb.custom_minimum_size = Vector2(0, 36)
		UiThemeFactory.style_button(cb, true, str(choice["accent"]))
		var cid := str(choice["id"])
		cb.pressed.connect(func(): _resolve_crew_story_choice(cid))
		_crew_hook_btns.add_child(cb)
	GameState.game_paused = true
	_crew_hook_modal.visible = true
	EventBus.crew_story_hook_triggered.emit(hook)


func _resolve_crew_story_choice(choice_id: String) -> void:
	_crew_hook_modal.visible = false
	GameState.game_paused = false
	if _active_crew_hook.is_empty():
		return
	_active_crew_hook["stage"] = 3
	_active_crew_hook["outcome"] = choice_id
	var rship := str(_active_crew_hook.get("relative_ship", "Verräter-Schiff"))
	match choice_id:
		"accept_gift":
			GameState.credits += 1100
			var sec := GameState.unlock_secret_sector_from_rumor()
			var stxt := " & Geheimsektor '%s' auf Sternenkarte [M] entsperrt!" % str(sec.get("name", "")) if not sec.is_empty() else "!"
			_push_log("CREW-STORY", "🤝 Wiedersehen geglückt! +1.100 Cr%s" % stxt)
		"invite_escort":
			GameState.credits += 750
			GameState.add_faction_rep("freight_guild", 25)
			_push_log("CREW-STORY", "🛡 Gilde-Empfehlung erhalten: +750 Cr & +25 Frachtführer-Gilde-Ruf!")
		"space_duel":
			if docking != null:
				docking.spawn_hostile_duel_target(rship, ship.global_position + Vector2(680, -320))
			_push_log("CREW-STORY", "⚔ RAUMKAMPF! %s greift an — nutze [LEERTASTE] zum Feuern & Schilde!" % rship)
		"deck_showdown":
			GameState.credits += 1450
			_begin_physical_boarding("VERRÄTER: " + rship, "pirate_raider_deck", "", 100)
			_push_log("CREW-STORY", "🔫 ENTER-SHOWDOWN! Du hast %s gekoppelt — überwältige die Wachen & sichere den Tresor!" % rship)
		_:
			_push_log("CREW-STORY", "💨 Störsender gezündet — sauber entkommen!")
	_active_crew_hook = {}
	_update_dynamic_hud()


func _begin_physical_boarding(vname: String, lid: String, contact_id: String, shields_val: int) -> void:
	if boarded_vessel == null:
		return
	ship.velocity = Vector2.ZERO
	ship.clear_autopilot()
	if not boarded_vessel.couple_to_player_ship(ship, lid, vname, contact_id, shields_val):
		return
	ship.force_interior_open = true
	ship.set_roof_alpha_from_zoom(current_zoom)
	target_zoom = 0.96
	cam_pan_offset = ship.to_global(boarded_vessel.get_ideal_camera_local_offset(ship)) - ship.global_position
	_update_boarding_bar_ui()
	_push_log("ENTER-BRÜCKE", "Schleusenbrücke zu %s gekoppelt! Klicke ins fremde Deck, um Crew rüberzuschicken, Schotts aufzuschweißen & Notstrom zu geben!" % vname)


func _end_physical_boarding() -> void:
	if boarded_vessel == null or not boarded_vessel.active:
		return
	boarded_vessel.recall_all_away_units()
	boarded_vessel.decouple()
	ship.force_interior_open = false
	ship.set_roof_alpha_from_zoom(current_zoom)
	cam_pan_offset = Vector2.ZERO
	_update_boarding_bar_ui()
	_push_log("ENTER-BRÜCKE", "Schleusenbrücke eingezogen — Schiff abgekoppelt!")


func _toggle_nearest_door_lock() -> void:
	# Toggles lock/unlock on the nearest DOOR or AIRLOCK to the Captain (on own ship OR coupled vessel)!
	var dirs: Array[Vector2i] = [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	if boarded_vessel != null and boarded_vessel.active and boarded_vessel.is_captain_aboard():
		for au in boarded_vessel.away_units:
			if bool(au.get("is_captain", false)):
				var cgp: Vector2i = au["tile"]
				for d in dirs:
					var t: Vector2i = cgp + d
					var tt := boarded_vessel.get_tile(t)
					if tt == "DOOR" or tt == "AIRLOCK":
						boarded_vessel.toggle_door_lock(t)
						_update_boarding_bar_ui()
						return
	if ship != null and ship.captain_unit != null:
		var cgp2 := ship.captain_unit.current_tile
		for d in dirs:
			var t2: Vector2i = cgp2 + d
			var tt2 := ship.grid.get_tile(t2)
			if tt2 in ["DOOR", "AIRLOCK", "SECRET_WALL"]:
				var lkd := ship.grid.toggle_door_lock(t2)
				ship.queue_redraw()
				_push_log("SCHOTT", "%s bei (%d,%d) %s!" % [tt2, t2.x, t2.y, "VERRIEGELT" if lkd else "GEÖFFNET"])
				_update_boarding_bar_ui()
				return


func _toggle_beam_targeting() -> void:
	if boarded_vessel == null or not boarded_vessel.active:
		return
	var has_tp := bool(ship.metrics.get("has_teleporter", false))
	if not has_tp:
		_push_log("TELEPORTER", "🔒 Beamen noch gesperrt! Kaufe & installiere erst ein Teleporter-Pad ([B] im Raumdock, 4.200 Cr) oder die SV Korsar-Mk.II — bis dahin läuft die Crew durch die Schleusenbrücke!")
		return
	if boarded_vessel.shields > 0:
		_push_log("TELEPORTER", "Beamen blockiert: Zielschilde sind aktiv (%d%%)! Erst Schildgenerator sabotieren!" % boarded_vessel.shields)
		return
	boarded_vessel.beam_targeting_active = not boarded_vessel.beam_targeting_active
	_update_boarding_bar_ui()
	if boarded_vessel.beam_targeting_active:
		_push_log("TELEPORTER", "⚡ BEAM-ZIELMODUS AKTIV: Klicke einen beliebigen begehbaren Raum im fremden Schiff, um deine Crew direkt hinein zu beamen!")


func _update_boarding_bar_ui() -> void:
	if _boarding_bar == null:
		return
	var act := boarded_vessel != null and boarded_vessel.active
	_boarding_bar.visible = act
	if not act:
		return
	var sh_s := "SCHILDE AUS" if boarded_vessel.shields <= 0 else "SCHILDE %d%%" % boarded_vessel.shields
	_boarding_bar_lbl.text = "⚓ %s | %s | TEAM: %d" % [boarded_vessel.vessel_name, sh_s, boarded_vessel.away_units.size()]
	if _airlock_lock_btn != null:
		var al_lkd := ship.grid.is_airlock_locked()
		_airlock_lock_btn.text = "🔒 SCHLEUSE: ZU" if al_lkd else "🚪 SCHLEUSE: AUF"
		UiThemeFactory.style_button(_airlock_lock_btn, not al_lkd, "#E63956" if al_lkd else "#3CE89E")
	if _beam_btn != null:
		var has_tp := bool(ship.metrics.get("has_teleporter", false))
		var can_b := has_tp and boarded_vessel.shields <= 0
		if not has_tp:
			_beam_btn.text = "🔒 TELEPORTER [B]"
			UiThemeFactory.style_button(_beam_btn, false, "#5A6E85")
		elif boarded_vessel.beam_targeting_active:
			_beam_btn.text = "⚡ ZIEL KLICKEN!"
			UiThemeFactory.style_button(_beam_btn, true, "#3CE89E")
		elif can_b:
			_beam_btn.text = "⚡ BEAMEN"
			UiThemeFactory.style_button(_beam_btn, false, "#F2B134")
		else:
			_beam_btn.text = "🛡 SCHILDE AN"
			UiThemeFactory.style_button(_beam_btn, false, "#E63956")


func _complete_tutorial(step_id: String) -> void:
	if _tutorial_overlay != null and _tutorial_overlay.visible:
		_tutorial_overlay.complete_step(step_id)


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


func _open_star_map(p_mode: String) -> void:
	if _star_map == null:
		return
	var nebs: Array = _event_director.nebulae if _event_director != null else []
	_star_map.open_map(p_mode, GameState.current_system_id, _sector_contacts, _distress_events, ship.global_position, ship.rotation, ship.autopilot_active, ship.autopilot_target, nebs)


func _issue_squad_quick_order(order_id: String) -> void:
	var sel: Array[CrewUnit] = []
	for u in ship.units:
		if u.selected and not u.is_disabled and u.kind != CrewUnit.Kind.PASSENGER and u.kind != CrewUnit.Kind.CRITTER:
			sel.append(u)
	if sel.is_empty():
		for u in ship.units:
			if not u.is_disabled and u.kind != CrewUnit.Kind.PASSENGER and u.kind != CrewUnit.Kind.CRITTER:
				sel.append(u)
	var target_gp := ship.captain_unit.current_tile
	var label := "Captain"
	match order_id:
		"bridge":
			var h := ship.grid.find_tile_of_type("COCKPIT_HELM")
			if h != Vector2i(-1, -1):
				target_gp = h
				label = "Brücke"
		"airlock":
			var a := ship.grid.find_tile_of_type("AIRLOCK")
			if a != Vector2i(-1, -1):
				target_gp = a
				label = "Luftschleuse (Enter-Bereitschaft)"
		"repair":
			if not ship.grid.damage_map.is_empty():
				target_gp = ship.grid.damage_map.keys()[0]
				label = "Schadensstelle"
			else:
				var r := ship.grid.find_tile_of_type("REACTOR")
				if r != Vector2i(-1, -1):
					target_gp = r
					label = "Reaktor-Check"
	var offs := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for i in range(sel.size()):
		var dest := target_gp
		if i > 0:
			var cand: Vector2i = target_gp + offs[i % offs.size()]
			if ship.grid.is_walkable(cand):
				dest = cand
		sel[i].command_move_to(dest, true)
	_push_log("SQUAD", "%d Crew-Einheit(en) -> %s!" % [sel.size(), label])


func _open_ship_boarding(target_ct: Dictionary) -> void:
	if _boarding_overlay == null:
		return
	ship.velocity = Vector2.ZERO
	ship.clear_autopilot()
	GameState.game_paused = true
	var am_b := get_node_or_null("/root/AudioManager")
	if am_b != null and am_b.has_method("play_spatial_sfx"):
		am_b.call("play_spatial_sfx", "dock_clamp", target_ct["pos"], 0.92, -3.0)
	_boarding_overlay.open_boarding(target_ct, ship.metrics)


func _claim_active_random_event() -> void:
	if _event_director == null or _event_director.active_event.is_empty():
		return
	var ev := _event_director.active_event
	ev["claimed"] = true
	var rew := int(ev.get("reward_credits", 450))
	if rew > 0:
		GameState.credits += rew
	var am_c := get_node_or_null("/root/AudioManager")
	if am_c != null and am_c.has_method("play_note"):
		am_c.call("play_note", "synth_lead", 5, -5.0)
	_push_log("EVENT", "%s geborgen! +%d Cr auf dein Konto." % [str(ev.get("title", "Event")), rew])
	_update_dynamic_hud()


func _execute_hyperspace_jump(target_system_id: String, fuel_cost: int) -> void:
	var sys := GameState.get_system_by_id(target_system_id)
	if sys.is_empty():
		return
	GameState.credits = maxi(0, GameState.credits - fuel_cost)
	GameState.current_system_id = target_system_id
	if not (target_system_id in GameState.visited_systems):
		GameState.visited_systems.append(target_system_id)
	_set_docked(false, "")
	if boarded_vessel != null and boarded_vessel.active:
		_end_physical_boarding()
	if _event_director != null:
		_event_director.setup_for_system(target_system_id)
	_build_sector_contacts()
	_build_distress_events()
	_apply_sector_theme()
	_generate_starfield()
	_rebuild_sector_lights()
	if target_system_id == "valkyr_guertel" and GameState.story_stage == 2:
		GameState.unlock_lore("valkyr_conspiracy")
	elif target_system_id == "nyx_nebel" and GameState.story_stage == 3:
		GameState.unlock_lore("nyx_underworld")
	if docking != null:
		docking.load_system(_sector_contacts, _current_system_locations, target_system_id == "kestrel_rand")
	# Place ship cleanly in arrival orbit outside the system's main station
	ship.global_position = Vector2(0, 620)
	ship.velocity = Vector2.ZERO
	ship.rotation = -PI * 0.5
	ship.clear_autopilot()
	target_zoom = 0.34
	current_zoom = 0.34
	EventBus.star_system_changed.emit(target_system_id, str(sys.get("name", target_system_id)))
	_push_log("HYPERRAUM", "Sprung erfolgreich! Willkommen im System %s (-%d Cr Treibstoff). Öffne [M] oder lande auf dem lokalen Planeten!" % [str(sys.get("name", target_system_id)), fuel_cost])
	_update_dynamic_hud()
	# Trigger any pending Emergent Rescued-Crew Story Encounter in this destination system!
	var pending_hk := DynamicQuestEngine.find_pending_hook_for_system(GameState.crew_story_hooks, target_system_id)
	if not pending_hk.is_empty():
		get_tree().create_timer(1.4).timeout.connect(func():
			if is_instance_valid(self) and not pending_hk.is_empty() and int(pending_hk.get("stage", 0)) < 2:
				_open_crew_story_encounter(pending_hk)
		)


func _trigger_planet_landing(skip_cutscene: bool = false) -> void:
	if _planet_hub == null:
		return
	var sys := GameState.get_system_by_id(GameState.current_system_id)
	if sys.is_empty():
		return
	if is_docked and docking != null:
		docking.force_undock("Planetenlandung")
	ship.velocity = Vector2.ZERO
	ship.clear_autopilot()
	GameState.game_paused = true
	var ext_mods: Array[String] = []
	for mid in ship.grid.installed_modules.values():
		if str(mid).begins_with("ext_"):
			ext_mods.append(str(mid))
	_planet_hub.begin_landing(sys, ship.grid.hull_sprite_path, skip_cutscene, ship.grid.damage_map.size(), ext_mods)


func _toggle_dock_action() -> void:
	if not is_docked and not _nearby_planet_id.is_empty() and _nearby_dock_name.is_empty():
		_trigger_planet_landing(false)
		return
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
	## für das Gating-UI (Werft/Hangar/Lackierung nur im Dock) & optimales Andock-Framing!
	var low := state_name.to_lower()
	if low == "docking_maneuver":
		_complete_tutorial("docking")
		# Auto-zoom smoothly into optimal monumental docking overview so giant station pier & runway lights fit cleanly!
		if QaCapture.cli_zoom <= 0.0 and target_zoom > 0.56:
			target_zoom = 0.46
	elif low == "docked":
		_set_docked(true, _location_display_name(location_id))
		if location_id == "die_drift" and not ("die_drift" in GameState.salvaged_locations):
			_push_log("WRACK", "Angedockt an WRACK: DRIFT-04! Öffne [☰ SCHIFFSVERWALTUNG] um das Wrack zu durchsuchen & Überlebende zu retten!")
	elif low == "free_flight":
		_set_docked(false, "")


func _location_display_name(loc_id: String) -> String:
	for loc in _current_system_locations:
		if str(loc.get("id", "")) == loc_id:
			return str(loc.get("name", "RAUMDOCK"))
	var fallback := DataRegistry.get_by_id("locations", loc_id)
	return str(fallback.get("name", "RAUMDOCK")) if not fallback.is_empty() else "RAUMDOCK"


func _update_dock_gating_ui() -> void:
	if _dock_drawer_banner != null:
		if is_docked:
			_dock_drawer_banner.text = "⚓ ANGEDOCKT AN %s — Umbau, Upgrades & Lackierung FREIGESCHALTET." % docked_station_name
			_dock_drawer_banner.add_theme_color_override("font_color", Color("#3CE89E"))
		else:
			_dock_drawer_banner.text = "🔒 FREIER RAUM — Schiffs-Umbau, Hangar, Lackierung & Reparatur nur im Raumdock!"
			_dock_drawer_banner.add_theme_color_override("font_color", Color("#F2B134"))
	if _build_toggle_btn != null:
		_build_toggle_btn.text = "⚒ BAU [B]" if is_docked else "🔒 BAU"
		UiThemeFactory.style_button(_build_toggle_btn, _build_bar != null and _build_bar.visible and is_docked, "#3CE89E" if is_docked else "#5A6E85")
	if _repair_btn != null:
		UiThemeFactory.style_button(_repair_btn, false, "#3CE89E" if is_docked else "#5A6E85")
	if _wreck_salvage_btn != null:
		var at_wreck := is_docked and (docked_station_name.contains("WRACK") or docked_station_name.contains("DRIFT-04"))
		_wreck_salvage_btn.visible = at_wreck
	_refresh_engine_buttons()
	_refresh_ship_switch_buttons()
	_refresh_livery_buttons()


func _switch_active_ship(new_ship_id: String) -> void:
	if not _require_docked("Schiffs-Werft / Hangar"):
		return
	var res := GameState.buy_or_select_ship(new_ship_id)
	_push_log("WERFT", str(res.get("reason", "")))
	if not bool(res.get("ok", false)):
		return
	ship.switch_ship(new_ship_id)
	_setup_engine_audio_layout()
	_brand_lbl.text = "◈ %s" % ship.grid.ship_name.to_upper()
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
	if not is_docked and _nearby_dock_name.is_empty() and not _nearby_planet_id.is_empty():
		_trigger_planet_landing(false)
		return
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

		# Real crisp portrait badge for Captain, Hired/Rescued Crew & Synths, or Wusel bot icon!
		if u.kind == CrewUnit.Kind.CAPTAIN or u.kind == CrewUnit.Kind.CREW or str(u.visual_profile.get("body_type_id", "")) == "synth_shell":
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

		var top_u := HBoxContainer.new()
		top_u.add_theme_constant_override("separation", 4)
		var grp_b := Button.new()
		grp_b.text = "[%s]" % (str(u.squad_group) if u.squad_group > 0 else "-")
		grp_b.custom_minimum_size = Vector2(30, 0)
		grp_b.tooltip_text = "Klick: RTS-Gruppe 1-4 wechseln"
		UiThemeFactory.style_button(grp_b, u.squad_group > 0, "#F2B134")
		grp_b.add_theme_font_size_override("font_size", 10)
		grp_b.pressed.connect(func():
			u.squad_group = (u.squad_group % 4) + 1
			u.queue_redraw()
			_rebuild_squad_hud()
		)
		top_u.add_child(grp_b)

		var name_btn := Button.new()
		name_btn.text = u.display_name
		name_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		name_btn.clip_text = true
		UiThemeFactory.style_button(name_btn, u.selected)
		name_btn.add_theme_font_size_override("font_size", 11)
		name_btn.pressed.connect(func():
			for o in ship.units:
				o.selected = (o == u)
				o.queue_redraw()
			_rebuild_squad_hud()
		)
		top_u.add_child(name_btn)
		info.add_child(top_u)

		# Crisp Visual HP Progress Bar + Status Text
		var hp_ratio := clampf(u.hp / maxf(1.0, u.max_hp), 0.0, 1.0)
		var hp_bg := ColorRect.new()
		hp_bg.custom_minimum_size = Vector2(0, 5)
		hp_bg.color = Color("#132033")
		var hp_fill := ColorRect.new()
		hp_fill.anchor_right = hp_ratio
		hp_fill.anchor_bottom = 1.0
		hp_fill.color = Color("#3CE89E" if hp_ratio > 0.55 else ("#F2B134" if hp_ratio > 0.25 else "#E63956"))
		hp_bg.add_child(hp_fill)
		info.add_child(hp_bg)

		var st_row_u := HBoxContainer.new()
		st_row_u.add_theme_constant_override("separation", 4)
		var st := Label.new()
		st.text = "%s" % u.get_status_label()
		st.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		st.clip_text = true
		UiThemeFactory.style_mono_label(st, 9, "#E63956" if u.is_disabled else "#8AA1BC")
		st_row_u.add_child(st)
		if u.kind == CrewUnit.Kind.CREW or u.kind == CrewUnit.Kind.BOT:
			var post_b := Button.new()
			post_b.text = CrewUnit.get_station_label(u.assigned_station)
			post_b.tooltip_text = "Klick: Schiffs-Posten zuweisen (FREI / BRÜCKE / REAKTOR / SENSOR / SCHLEUSE)"
			post_b.add_theme_font_size_override("font_size", 9)
			UiThemeFactory.style_button(post_b, u.assigned_station != "NONE", "#3CE89E" if u.is_manning_assigned_station() else "#F2B134")
			post_b.pressed.connect(func():
				u.cycle_assigned_station()
				ship._recompute_metrics()
				_rebuild_squad_hud()
			)
			st_row_u.add_child(post_b)
		for prog in u.programs.slice(0, 1):
			var pchip := PanelContainer.new()
			var pcol := "#22E3FF" if str(prog) == "PILOT" else ("#3CE89E" if str(prog) in ["REPAIR", "MEDIC"] else "#F2B134")
			pchip.add_theme_stylebox_override("panel", UiThemeFactory.make_badge_style(pcol))
			var pl := UiThemeFactory.make_label(str(prog).substr(0, 3), 8, pcol)
			pchip.add_child(pl)
			st_row_u.add_child(pchip)
		info.add_child(st_row_u)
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
	if _space_zoom_out_gate > 0:
		mode_tag = "WEITER RAUSZOOMEN → SYSTEMKARTE [%d/3]" % _space_zoom_out_gate
	elif ship.alert_mode == "RED_ALERT":
		mode_tag = "ROT-ALARM!"
	_zoom_mode_lbl.text = "ZOOM %.2fx  [%s]" % [current_zoom, mode_tag]
	if _station_strip_lbl != null:
		var mn := ship.get_station_manning_summary()
		_station_strip_lbl.text = "POSTEN: BRÜ %s  REAK %s  SENS %s  SCHL %s" % [
			"●" if bool(mn.get("HELM", false)) else "○",
			"●" if bool(mn.get("REACTOR", false)) else "○",
			"●" if bool(mn.get("SENSORS", false)) else "○",
			"●" if bool(mn.get("AIRLOCK", false)) else "○",
		]
		var any_m := bool(mn.get("HELM", false)) or bool(mn.get("REACTOR", false)) or bool(mn.get("SENSORS", false)) or bool(mn.get("AIRLOCK", false))
		_station_strip_lbl.add_theme_color_override("font_color", Color("#3CE89E") if any_m else Color("#F2B134"))
	_zoom_mode_lbl.add_theme_color_override("font_color", Color("#FF3E56") if ship.alert_mode == "RED_ALERT" else Color("#F2B134"))
	_transponder_btn.text = "TX: " + ("AN" if GameState.transponder_active else "AUS")
	UiThemeFactory.style_button(_transponder_btn, GameState.transponder_active, "#3CE89E" if GameState.transponder_active else "#F2B134")
	_on_metrics_updated(ship.metrics)

	# M3: Nähe & Andock-Status kommen jetzt vom DockingController + Landbare Planeten!
	_nearby_dock_name = docking.get_nearby_dock_name() if docking != null else ""
	_nearby_planet_id = ""
	_nearby_planet_name = ""
	if not is_docked:
		for ct in _sector_contacts:
			if bool(ct.get("landable", false)):
				var p_rad := float(ct.get("size", 3800.0)) * 0.5
				if ship.global_position.distance_to(ct["pos"]) <= p_rad + 900.0:
					_nearby_planet_id = str(ct.get("location_id", ""))
					_nearby_planet_name = str(ct.get("name", "PLANET"))
					break

	if _dock_status_btn != null:
		if is_docked:
			_dock_status_btn.text = "⚓ ANGEDOCKT [E]"
			UiThemeFactory.style_button(_dock_status_btn, true, "#3CE89E")
		elif not _nearby_dock_name.is_empty():
			_dock_status_btn.text = "⚓ ANDOCKEN [E]"
			UiThemeFactory.style_button(_dock_status_btn, true, "#F2B134")
		elif not _nearby_planet_id.is_empty():
			_dock_status_btn.text = "🌍 LANDEN [E]"
			UiThemeFactory.style_button(_dock_status_btn, true, "#3CE89E")
		else:
			_dock_status_btn.text = "FREIER RAUM"
			UiThemeFactory.style_button(_dock_status_btn, false, "#6C84A3")

	if _dock_prompt_panel != null:
		var show_dock := (not is_docked) and (not _nearby_dock_name.is_empty()) and (not _build_bar.visible) \
			and (docking == null or not docking.is_docking_ui_active())
		var show_land := (not is_docked) and (not show_dock) and (not _nearby_planet_id.is_empty()) and (_planet_hub == null or not _planet_hub.visible)
		_dock_prompt_panel.visible = show_dock or show_land
		if show_dock:
			_dock_prompt_lbl.text = "RAUMDOCK IN REICHWEITE: %s" % _nearby_dock_name
		elif show_land:
			_dock_prompt_lbl.text = "ORBIT ERREICHT: %s — [E] LANDEN (BAR & AUFTRÄGE)!" % _nearby_planet_name

	# Nearby Stranded Distress Ship, Unclaimed Event Cache, OR Boardable Foreign Ship ([F])!
	_nearby_distress = {}
	_nearby_boardable = {}
	var nearby_event_title := ""
	if not is_docked and (_rescue_modal == null or not _rescue_modal.visible) and (_boarding_overlay == null or not _boarding_overlay.visible):
		for ev in _distress_events:
			if bool(ev.get("rescued", false)):
				continue
			if ship.global_position.distance_to(ev["pos"]) <= 640.0:
				_nearby_distress = ev
				break
		if _nearby_distress.is_empty() and _event_director != null and not _event_director.active_event.is_empty() and not bool(_event_director.active_event.get("claimed", true)):
			if ship.global_position.distance_to(_event_director.active_event["pos"]) <= 620.0:
				nearby_event_title = str(_event_director.active_event.get("title", "EVENT"))
		if _nearby_distress.is_empty() and nearby_event_title.is_empty():
			for ct in _sector_contacts:
				if bool(ct.get("boardable", false)) and ship.global_position.distance_to(ct["pos"]) <= 680.0:
					_nearby_boardable = ct
					break
	if _rescue_prompt_panel != null:
		var show_f := (not _nearby_distress.is_empty()) or (not nearby_event_title.is_empty()) or (not _nearby_boardable.is_empty())
		_rescue_prompt_panel.visible = show_f
		if not _nearby_distress.is_empty():
			_rescue_prompt_lbl.text = "%s — ÜBERLEBENDE AN BORD! [F] RETTEN" % str(_nearby_distress.get("name", "NOTRUF"))
		elif not nearby_event_title.is_empty():
			_rescue_prompt_lbl.text = "✦ %s — [F] BERGEN / AUSLESEN" % nearby_event_title
		elif not _nearby_boardable.is_empty():
			_rescue_prompt_lbl.text = "📡 %s — [F / KLICK] FUNK, HANDEL, ÜBERFALL & ENTERN" % str(_nearby_boardable.get("name", "SCHIFF"))

	# Update Left-Panel Sector / Nebula / GTA-Stealth / Shield Telemetry Footer
	if _squad_status_lbl != null:
		var sys := GameState.get_system_by_id(GameState.current_system_id)
		var sname := str(sys.get("name", GameState.current_system_id.to_upper()))
		var sh_pct := int(round(docking.combat.player_shield)) if (docking != null and docking.combat != null) else 100
		var extra_p := int(ship.metrics.get("extra_dock_ports", 0))
		var port_txt := "PORTS: %d | SCHILD: %d%%" % [1 + extra_p, sh_pct]
		if docking != null and docking.nebula_evade_progress > 0.02:
			_squad_status_lbl.text = "☁ VERSTECKT IM NEBEL — VERFOLGER VERLIEREN SPUR: %d%%\nSCHILD: %d%%  •  TRANSPONDER AUS!" % [int(docking.nebula_evade_progress * 100.0), sh_pct]
			_squad_status_lbl.add_theme_color_override("font_color", Color("#3CE89E"))
		elif _event_director != null and _event_director.current_nebula_depth > 0.15:
			_squad_status_lbl.text = "☁ IM NEBEL: %s  |  SCHILD: %d%%\nSTEALTH & UNTERWASSER-LFO AKTIV (%d%%)" % [_event_director.current_nebula_name, sh_pct, int(_event_director.current_nebula_depth * 100.0)]
			_squad_status_lbl.add_theme_color_override("font_color", Color("#22E3FF"))
		elif not GameState.active_quests.is_empty():
			var q0: Dictionary = GameState.active_quests[0]
			_squad_status_lbl.text = "★ AUFTRAG (%d): %s\nSYSTEM: %s  •  %s" % [GameState.active_quests.size(), str(q0.get("title", "")), sname, port_txt]
			_squad_status_lbl.add_theme_color_override("font_color", Color("#F2B134"))
		else:
			_squad_status_lbl.text = "SYSTEM: %s  •  %s\nAUFTRÄGE: 0 (LANDE AUF PLANET FÜR BAR)" % [sname, port_txt]
			_squad_status_lbl.add_theme_color_override("font_color", Color("#8CA7C4"))


func _push_log(category: String, text: String) -> void:
	_log_lines.append("[%s] %s" % [category, text])
	if _log_lines.size() > 2:
		_log_lines.remove_at(0)
	if _log_lbl != null:
		_log_lbl.text = "   •   ".join(_log_lines)
