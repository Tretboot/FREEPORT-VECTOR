class_name PlanetHubOverlay
extends Control
## Atmospheric Planet Landing Cutscene + Interactive Starport Bar, Quest & Crew Hub!
##
## Phase 1 (2.4s, skippable): Atmospheric descent cutscene showing the player's actual
## spacecraft descending through planetary clouds onto an illuminated starport landing pad.
## Phase 2: Interactive Planetary Bar & Starport Hub featuring:
##   - Animated talking Bartender Portrait (PortraitRenderer with facial expressions + lip-sync!)
##   - Local Bar Drinks & Rumor Feed
##   - Inter-System Quest Board (Accept new contracts + Turn in completed contracts for Credits!)
##   - Local Bar Crew Recruits & Full Starport Hull Repair + Launch back to Orbit!

signal launched_to_orbit()
signal crew_hired(crew_def: Dictionary)
signal ship_repaired_full()

var _planet_data: Dictionary = {}
var _system_data: Dictionary = {}
var _ship_tex: Texture2D = null
var _rng := RandomNumberGenerator.new()

# Cutscene state (Real 3D Blender Star Wars 3-Shot Landing Cutscene via SubViewport!)
var _cutscene_active: bool = false
var _cutscene_t: float = 0.0
var _cutscene_flyby_played: bool = false
var _cutscene_touchdown_played: bool = false
var _cutscene_canvas: Control
var _viewport_wrap: SubViewportContainer
var _viewport_3d: SubViewport
var _scene_3d: Node3D
var _cam_3d: Camera3D
var _ship_3d_pivot: Node3D
var _ship_3d_model: Node3D
var _pad_3d: Node3D
var _sun_3d: DirectionalLight3D
var _ship_damage_count: int = 0
var _ship_ext_mods: Array[String] = []

# Hub UI
var _hub_panel: PanelContainer
var _bar_title_lbl: Label
var _starport_lbl: Label
var _credits_lbl: Label
var _bartender_portrait: PortraitRenderer
var _dialogue_lbl: Label
var _rumor_lbl: Label
var _drink_btn: Button
var _quests_box: VBoxContainer
var _crew_box: VBoxContainer
var _local_recruits: Array[Dictionary] = []


func _ready() -> void:
	_rng.randomize()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func _build_ui() -> void:
	# 1. Real 3D Star Wars-Style Landing Cutscene SubViewport + HUD Caption Overlay
	_viewport_wrap = SubViewportContainer.new()
	_viewport_wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_viewport_wrap.stretch = true
	_viewport_wrap.visible = false
	_viewport_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_viewport_wrap)

	_viewport_3d = SubViewport.new()
	_viewport_3d.own_world_3d = true
	_viewport_3d.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_viewport_3d.msaa_3d = Viewport.MSAA_2X
	_viewport_wrap.add_child(_viewport_3d)
	_build_3d_landing_stage()

	_cutscene_canvas = Control.new()
	_cutscene_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cutscene_canvas.visible = false
	_cutscene_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_cutscene_canvas.draw.connect(_draw_landing_cutscene)
	_cutscene_canvas.gui_input.connect(_on_cutscene_input)
	add_child(_cutscene_canvas)

	# 2. Planetary Hub & Bar Panel
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.09, 0.90)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	_hub_panel = PanelContainer.new()
	_hub_panel.set_anchors_preset(Control.PRESET_CENTER)
	_hub_panel.offset_left = -540
	_hub_panel.offset_top = -315
	_hub_panel.offset_right = 540
	_hub_panel.offset_bottom = 315
	_hub_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#091324", "#22E3FF", 2, 10, 0.97, "#22E3FF"))
	add_child(_hub_panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	_hub_panel.add_child(root_v)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	root_v.add_child(hdr)

	var h_left := VBoxContainer.new()
	h_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(h_left)
	_bar_title_lbl = UiThemeFactory.make_label("BAR: ZUR ROSTIGEN DÜSE", 20, "#22E3FF", true)
	_starport_lbl = UiThemeFactory.make_label("VESPERA-IV  //  VESPERA-HAFEN SEKTOR 7", 12, "#8CA7C4")
	h_left.add_child(_bar_title_lbl)
	h_left.add_child(_starport_lbl)

	_credits_lbl = UiThemeFactory.make_label("1200 Cr", 15, "#3CE89E", true)
	hdr.add_child(_credits_lbl)

	var rep_btn := Button.new()
	rep_btn.text = "HÜLLE REPARIEREN (120 Cr)"
	rep_btn.custom_minimum_size = Vector2(205, 36)
	UiThemeFactory.style_button(rep_btn, false, "#F2B134")
	rep_btn.pressed.connect(_on_repair_ship)
	hdr.add_child(rep_btn)

	var launch_btn := Button.new()
	launch_btn.text = "🚀 ZURÜCK INS ORBIT"
	launch_btn.custom_minimum_size = Vector2(185, 36)
	UiThemeFactory.style_button(launch_btn, true, "#3CE89E")
	launch_btn.pressed.connect(_on_launch_orbit)
	hdr.add_child(launch_btn)

	# Main 3-Column Body: [Bartender & Rumors] | [Quests & Contracts] | [Bar Crew Recruits]
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	root_v.add_child(cols)

	# Column 1: Animated Bartender Portrait + Drink + Rumors
	var c1 := PanelContainer.new()
	c1.custom_minimum_size = Vector2(310, 0)
	c1.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0D1B30", "#29476B", 1, 8, 0.94))
	cols.add_child(c1)
	var v1 := VBoxContainer.new()
	v1.add_theme_constant_override("separation", 8)
	c1.add_child(v1)

	_bartender_portrait = PortraitRenderer.new()
	_bartender_portrait.show_wusel_preview = false
	_bartender_portrait.custom_minimum_size = Vector2(280, 210)
	v1.add_child(_bartender_portrait)

	_dialogue_lbl = UiThemeFactory.make_label("Willkommen, Captain!", 12, "#DCE6F0")
	_dialogue_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_dialogue_lbl.custom_minimum_size = Vector2(0, 74)
	v1.add_child(_dialogue_lbl)

	_drink_btn = Button.new()
	_drink_btn.text = "DRINK BESTELLEN (35 Cr) — GERÜCHT HÖREN"
	_drink_btn.custom_minimum_size = Vector2(0, 34)
	UiThemeFactory.style_button(_drink_btn, true, "#F2B134")
	_drink_btn.pressed.connect(_on_order_drink)
	v1.add_child(_drink_btn)

	_rumor_lbl = UiThemeFactory.make_label("", 11, "#F2B134")
	_rumor_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_rumor_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v1.add_child(_rumor_lbl)

	# Column 2: Inter-System Quest & Contract Board
	var c2 := PanelContainer.new()
	c2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c2.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0D1B30", "#29476B", 1, 8, 0.94))
	cols.add_child(c2)
	var v2 := VBoxContainer.new()
	v2.add_theme_constant_override("separation", 8)
	c2.add_child(v2)
	v2.add_child(UiThemeFactory.make_label("AUFTRÄGE & STERNEN-VERTRÄGE", 13, "#22E3FF", true))
	var sc2 := ScrollContainer.new()
	sc2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v2.add_child(sc2)
	_quests_box = VBoxContainer.new()
	_quests_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quests_box.add_theme_constant_override("separation", 8)
	sc2.add_child(_quests_box)

	# Column 3: Bar Crew Hiring Corner
	var c3 := PanelContainer.new()
	c3.custom_minimum_size = Vector2(315, 0)
	c3.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0D1B30", "#29476B", 1, 8, 0.94))
	cols.add_child(c3)
	var v3 := VBoxContainer.new()
	v3.add_theme_constant_override("separation", 8)
	c3.add_child(v3)
	v3.add_child(UiThemeFactory.make_label("BAR-CREW ANHEUERN", 13, "#3CE89E", true))
	var sc3 := ScrollContainer.new()
	sc3.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v3.add_child(sc3)
	_crew_box = VBoxContainer.new()
	_crew_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_crew_box.add_theme_constant_override("separation", 8)
	sc3.add_child(_crew_box)

	# Keep 3D viewport + cutscene caption canvas above dim backdrop when active
	move_child(_viewport_wrap, get_child_count() - 2)
	move_child(_cutscene_canvas, get_child_count() - 1)


func _build_3d_landing_stage() -> void:
	_scene_3d = Node3D.new()
	_scene_3d.name = "LandingStage3D"
	_viewport_3d.add_child(_scene_3d)

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var smat := ProceduralSkyMaterial.new()
	smat.sky_top_color = Color("#071326")
	smat.sky_horizon_color = Color("#2C6A9E")
	smat.ground_bottom_color = Color("#0A1220")
	smat.ground_horizon_color = Color("#1B3858")
	sky.sky_material = smat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.65
	env.glow_enabled = true
	env.glow_intensity = 0.45
	var wenv := WorldEnvironment.new()
	wenv.environment = env
	_scene_3d.add_child(wenv)

	_sun_3d = DirectionalLight3D.new()
	_sun_3d.rotation_degrees = Vector3(-38.0, 32.0, 0.0)
	_sun_3d.light_energy = 1.85
	_sun_3d.light_color = Color("#FFF4DE")
	_scene_3d.add_child(_sun_3d)

	var rim_l := DirectionalLight3D.new()
	rim_l.rotation_degrees = Vector3(22.0, -145.0, 0.0)
	rim_l.light_energy = 0.85
	rim_l.light_color = Color("#4CE4FF")
	_scene_3d.add_child(rim_l)

	# 3D Starport Ground + Glowing Landing Pad + Distant Skyline Towers!
	_pad_3d = Node3D.new()
	_scene_3d.add_child(_pad_3d)
	var gnd := MeshInstance3D.new()
	var gm := PlaneMesh.new()
	gm.size = Vector2(180.0, 180.0)
	gnd.mesh = gm
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color("#162336")
	gmat.roughness = 0.82
	gnd.material_override = gmat
	_pad_3d.add_child(gnd)

	var pad_disc := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 6.2
	pm.bottom_radius = 6.8
	pm.height = 0.35
	pad_disc.mesh = pm
	pad_disc.position = Vector3(0, 0.18, 0)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color("#2C3E58")
	pmat.metallic = 0.5
	pmat.roughness = 0.35
	pad_disc.material_override = pmat
	_pad_3d.add_child(pad_disc)

	# Sleek Glowing Landing Pad Beacon Lights + Starport Perimeter
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color("#22E3FF")
	bmat.emission_enabled = true
	bmat.emission = Color("#22E3FF")
	bmat.emission_energy_multiplier = 2.6
	for bi in range(12):
		var a := TAU * float(bi) / 12.0
		var bp := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.14
		bm.bottom_radius = 0.22
		bm.height = 0.28
		bp.mesh = bm
		bp.position = Vector3(cos(a) * 5.9, 0.38, sin(a) * 5.9)
		bp.material_override = bmat
		_pad_3d.add_child(bp)

	# Glowing Starport Window Strips on Skyline Towers
	var win_mat := StandardMaterial3D.new()
	win_mat.albedo_color = Color("#F2B134")
	win_mat.emission_enabled = true
	win_mat.emission = Color("#F2B134")
	win_mat.emission_energy_multiplier = 2.2
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color("#1B2D44")
	for tx in [-22.0, -16.0, -11.0, 12.0, 17.5, 24.0]:
		var tw := MeshInstance3D.new()
		var tm := BoxMesh.new()
		var th := 6.5 + absf(sin(tx * 0.45)) * 12.0
		tm.size = Vector3(2.8, th, 2.8)
		tw.mesh = tm
		tw.position = Vector3(tx, th * 0.5, -18.0 - absf(tx) * 0.25)
		tw.material_override = tmat
		_pad_3d.add_child(tw)
		var bcn := MeshInstance3D.new()
		var bcm := BoxMesh.new()
		bcm.size = Vector3(2.9, 0.25, 2.9)
		bcn.mesh = bcm
		bcn.position = Vector3(tx, th - 0.6, -18.0 - absf(tx) * 0.25)
		bcn.material_override = win_mat
		_pad_3d.add_child(bcn)

	# Soft translucent 3D cloud deck strips
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.86, 0.94, 1.0, 0.22)
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for ci in range(5):
		var cl := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(24.0 + float(ci) * 4.0, 0.45, 8.0)
		cl.mesh = cm
		cl.position = Vector3(-18.0 + float(ci) * 11.0, 11.0 + float(ci) * 2.2, -10.0 - float(ci) * 3.0)
		cl.material_override = cmat
		_pad_3d.add_child(cl)

	_ship_3d_pivot = Node3D.new()
	_scene_3d.add_child(_ship_3d_pivot)

	_cam_3d = Camera3D.new()
	_cam_3d.fov = 52.0
	_cam_3d.far = 260.0
	_scene_3d.add_child(_cam_3d)
	_cam_3d.current = true


func _rebuild_3d_ship_mesh() -> void:
	if _ship_3d_model != null and is_instance_valid(_ship_3d_model):
		_ship_3d_model.queue_free()
	_ship_3d_model = null

	var glb_path := "res://assets/models/ships/%s.glb" % GameState.active_ship_id
	_ship_3d_model = Node3D.new()
	var loaded_mesh: Node3D = null
	if ResourceLoader.exists(glb_path):
		var packed := load(glb_path) as PackedScene
		if packed != null:
			loaded_mesh = packed.instantiate()
	if loaded_mesh != null:
		# Blender glTF export applies Z-up -> Y-up (-90 deg X); restore horizontal -Z forward & +Y dorsal up!
		loaded_mesh.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		_ship_3d_model.add_child(loaded_mesh)
	else:
		# Clean procedural fallback ship if GLB not yet imported
		var fb := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.2, 0.65, 3.6)
		fb.mesh = bm
		_ship_3d_model.add_child(fb)

	_ship_3d_pivot.add_child(_ship_3d_model)

	# Apply Live Freeform Paint / Active Livery + Installed Engine Exhaust Color to 3D Materials!
	var liv := GameState.get_effective_livery()
	var pri_c := Color(str(liv.get("hull_primary", "#DCE6F0")))
	var sec_c := Color(str(liv.get("hull_secondary", "#2A3E59")))
	var acc_c := Color(str(liv.get("hull_stripe", "#22E3FF")))
	var eng_c := Color(str(GameState.get_active_engine().get("exhaust_color", "#22E3FF")))
	_apply_3d_livery_recursive(_ship_3d_model, pri_c, sec_c, acc_c, eng_c)

	# Attach 3D External Hardpoint Pods / Auxiliary Thrusters reflecting what the player actually built!
	var pod_mat := StandardMaterial3D.new()
	pod_mat.albedo_color = acc_c
	pod_mat.metallic = 0.45
	pod_mat.roughness = 0.32
	for i in range(mini(_ship_ext_mods.size(), 6)):
		var side := -1.0 if (i % 2 == 0) else 1.0
		var z_off := -0.7 + float(int(i / 2)) * 0.95
		var pod := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.22
		pm.bottom_radius = 0.26
		pm.height = 0.95
		pod.mesh = pm
		pod.rotation_degrees = Vector3(90, 0, 0)
		pod.position = Vector3(side * 1.55, -0.08, z_off)
		pod.material_override = pod_mat
		_ship_3d_model.add_child(pod)

	# Visible Glowing Hull Damage Scars / Scorch Embers when player ship is damaged!
	if _ship_damage_count > 0:
		var scar_mat := StandardMaterial3D.new()
		scar_mat.albedo_color = Color("#1A1210")
		scar_mat.emission_enabled = true
		scar_mat.emission = Color("#FF6A1A")
		scar_mat.emission_energy_multiplier = 2.6
		for di in range(mini(_ship_damage_count, 5)):
			var scar := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.18
			scar.mesh = sm
			scar.position = Vector3(-0.6 + float(di) * 0.35, 0.36, -0.8 + float(di) * 0.45)
			scar.material_override = scar_mat
			_ship_3d_model.add_child(scar)


func _apply_3d_livery_recursive(node: Node, pri_c: Color, sec_c: Color, acc_c: Color, eng_c: Color) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for s_idx in range(mi.mesh.get_surface_count()):
				var smat := mi.mesh.surface_get_material(s_idx)
				var mname := smat.resource_name if smat != null else ""
				var mat_copy := StandardMaterial3D.new()
				mat_copy.metallic = 0.35
				mat_copy.roughness = 0.34
				if mname.contains("EngineGlow"):
					mat_copy.albedo_color = eng_c
					mat_copy.emission_enabled = true
					mat_copy.emission = eng_c
					mat_copy.emission_energy_multiplier = 4.2
				elif mname.contains("HullAccent"):
					mat_copy.albedo_color = acc_c
					mat_copy.emission_enabled = true
					mat_copy.emission = acc_c
					mat_copy.emission_energy_multiplier = 0.75
				elif mname.contains("HullSecondary"):
					mat_copy.albedo_color = sec_c
				elif mname.contains("CockpitGlass"):
					mat_copy.albedo_color = Color("#0F2438")
					mat_copy.metallic = 0.85
					mat_copy.roughness = 0.10
					mat_copy.emission_enabled = true
					mat_copy.emission = acc_c * 0.4
				else:
					mat_copy.albedo_color = pri_c
				mi.set_surface_override_material(s_idx, mat_copy)
	for ch in node.get_children():
		_apply_3d_livery_recursive(ch, pri_c, sec_c, acc_c, eng_c)


func begin_landing(system_def: Dictionary, ship_hull_path: String, skip_cutscene: bool = false, ship_damage_cnt: int = 0, ext_mod_ids: Array[String] = []) -> void:
	_system_data = system_def
	_planet_data = system_def.get("planet_bar", {})
	_ship_tex = PortraitRenderer.load_tex(ship_hull_path)
	_ship_damage_count = ship_damage_cnt
	_ship_ext_mods = ext_mod_ids
	_local_recruits.clear()
	var bname := str(_planet_data.get("bar_name", "Bar"))
	var q_pick: String = str(["tiny_tinkerer", "giant_loader", "holo_mystic"][_rng.randi() % 3])
	_local_recruits.append(NpcGenerator.generate_quirky_specialist(_rng, q_pick, bname, false))
	_local_recruits.append(NpcGenerator.generate_crew_candidate(_rng, bname, false))

	visible = true
	if skip_cutscene:
		_enter_hub_ui()
	else:
		_cutscene_active = true
		_cutscene_t = 0.0
		_cutscene_flyby_played = false
		_cutscene_touchdown_played = false
		_hub_panel.visible = false
		_rebuild_3d_ship_mesh()
		_viewport_wrap.visible = true
		_viewport_3d.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_cutscene_canvas.visible = true
		_update_3d_landing_camera()
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_doppler_flyby"):
			am.call("play_doppler_flyby", GameState.active_engine_id)


func _process(delta: float) -> void:
	if not visible or not _cutscene_active:
		return
	_cutscene_t += delta
	_update_3d_landing_camera()
	_cutscene_canvas.queue_redraw()
	if _cutscene_t >= 5.8:
		_enter_hub_ui()


## Star Wars 3-Shot Landing Cinematography:
##   Shot 1 (0.0-2.0s): High Orbital Banking Approach through planetary clouds
##   Shot 2 (2.0-4.0s): Low-Angle Camera-Shake Flyby Roar (Ben-Burtt Doppler Pass!)
##   Shot 3 (4.0-5.8s): Vertical Pad Touchdown with Orbiting Tower Camera & Gear Lock!
func _update_3d_landing_camera() -> void:
	if _cam_3d == null or _ship_3d_pivot == null:
		return
	if _cutscene_t < 2.0:
		var u := _cutscene_t / 2.0
		_ship_3d_pivot.position = Vector3(lerpf(-16.0, 2.0, u), lerpf(16.0, 9.2, u), lerpf(-22.0, -6.0, u))
		_ship_3d_pivot.rotation_degrees = Vector3(-12.0, -34.0, lerpf(24.0, 12.0, u))
		_cam_3d.position = _ship_3d_pivot.position + Vector3(5.8, -1.6, 5.2)
		_cam_3d.look_at(_ship_3d_pivot.position, Vector3.UP)
	elif _cutscene_t < 4.0:
		if not _cutscene_flyby_played:
			_cutscene_flyby_played = true
			var am := get_node_or_null("/root/AudioManager")
			if am != null and am.has_method("play_doppler_flyby"):
				am.call("play_doppler_flyby", GameState.active_engine_id)
		var u2 := (_cutscene_t - 2.0) / 2.0
		_ship_3d_pivot.position = Vector3(lerpf(-18.0, 16.0, u2), lerpf(7.5, 4.2, u2), lerpf(-12.0, 6.0, u2))
		_ship_3d_pivot.rotation_degrees = Vector3(-6.0, -62.0, lerpf(-22.0, -8.0, u2))
		var shake := exp(-absf(u2 - 0.5) * 6.0) * 0.28
		var sh_vec := Vector3(sin(_cutscene_t * 58.0) * shake, cos(_cutscene_t * 64.0) * shake, 0.0)
		_cam_3d.position = Vector3(1.5, 1.4, 5.8) + sh_vec
		_cam_3d.look_at(_ship_3d_pivot.position, Vector3.UP)
	else:
		var u3 := clampf((_cutscene_t - 4.0) / 1.8, 0.0, 1.0)
		var ease_d := 1.0 - pow(1.0 - u3, 2.6)
		_ship_3d_pivot.position = Vector3(0.0, lerpf(5.4, 1.15, ease_d), 0.0)
		_ship_3d_pivot.rotation_degrees = Vector3(lerpf(6.0, 0.0, ease_d), lerpf(-32.0, 22.0, ease_d), lerpf(-8.0, 0.0, ease_d))
		var cam_ang := lerpf(0.62, 1.08, ease_d)
		_cam_3d.position = Vector3(cos(cam_ang) * 10.6, lerpf(3.2, 4.1, ease_d), sin(cam_ang) * 10.6)
		_cam_3d.look_at(Vector3(0.0, lerpf(3.6, 1.35, ease_d), 0.0), Vector3.UP)
		if u3 >= 0.90 and not _cutscene_touchdown_played:
			_cutscene_touchdown_played = true
			var am2 := get_node_or_null("/root/AudioManager")
			if am2 != null and am2.has_method("play_sfx"):
				am2.call("play_sfx", "dock_clamp", 0.78, -4.0)


func _on_cutscene_input(event: InputEvent) -> void:
	if not _cutscene_active:
		return
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed):
		_enter_hub_ui()


func _enter_hub_ui() -> void:
	_cutscene_active = false
	_cutscene_canvas.visible = false
	_viewport_wrap.visible = false
	_viewport_3d.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_hub_panel.visible = true

	var accent := str(_planet_data.get("accent_color", "#22E3FF"))
	_hub_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#091324", accent, 2, 10, 0.97, accent))
	_bar_title_lbl.text = "🍸 %s" % str(_planet_data.get("bar_name", "RAUMHAFEN-BAR"))
	_bar_title_lbl.add_theme_color_override("font_color", Color(accent))
	_starport_lbl.text = "%s  //  %s  (%s)" % [
		str(_planet_data.get("planet_name", "PLANET")),
		str(_planet_data.get("starport_name", "Raumhafen")),
		str(_system_data.get("name", "")),
	]
	_credits_lbl.text = "%d Cr" % GameState.credits
	_drink_btn.text = "%s (%d Cr) — GERÜCHT" % [str(_planet_data.get("drink_name", "Drink")), int(_planet_data.get("drink_price", 40))]

	var bprof := {
		"species_id": "human",
		"morphology_id": "arms_2",
		"body_type_id": str(_planet_data.get("bartender_body", "athletic_f")),
		"hairstyle_id": "standard",
		"hair_color_hex": str(_planet_data.get("bartender_hair", "#F2B134")),
		"facial_hair_id": "none",
		"face_id": "sharp_smirk",
		"skin_hex": "#EAC0A2",
		"outfit_trim_hex": accent,
	}
	_bartender_portrait.set_profile(bprof)
	_bartender_portrait.set_expression("happy")
	_bartender_portrait.speak_for(3.2)
	_dialogue_lbl.text = "%s:\n„%s“" % [str(_planet_data.get("bartender_name", "Barkeeper")), str(_planet_data.get("greeting", "Willkommen!"))]
	var rumors: Array = _planet_data.get("rumors", [])
	_rumor_lbl.text = "GERÜCHT: " + str(rumors[0]) if not rumors.is_empty() else ""

	_rebuild_quests_ui()
	_rebuild_crew_ui()
	# Story Campaign Auto-Progression on key planetary bar visits!
	var sys_id := str(_system_data.get("id", ""))
	if sys_id == "kestrel_rand" and GameState.story_stage == 1:
		GameState.advance_story(2)
		GameState.unlock_lore("valkyr_conspiracy")
		_dialogue_lbl.text = "%s:\n„Ich hab deine Vektor-Blackbox entschlüsselt! Spur führt zur Schmelze Argus-9 im VALKYR-GÜRTEL — schau ins Logbuch [L]!“" % str(_planet_data.get("bartender_name", "Maren"))
	elif sys_id == "nyx_nebel" and GameState.story_stage == 3:
		GameState.advance_story(4)
		GameState.unlock_lore("nyx_underworld")
		_dialogue_lbl.text = "%s:\n„Hier ist der Transponder-Generalschlüssel! Jetzt ab ins SOLIS-ZENTRUM — dort entscheidest du über das Schicksal des Freihafens!“" % str(_planet_data.get("bartender_name", "Lyra"))
	elif sys_id == "solis_zentrum" and GameState.story_stage == 4:
		_dialogue_lbl.text = "%s:\n„Das Vektor-Protokoll ist bereit! Öffne nach dem Start dein Logbuch [L] im Orbit, um deine finale Entscheidung zu treffen!“" % str(_planet_data.get("bartender_name", "Soren"))
	EventBus.planet_landed.emit(str(_planet_data.get("location_id", "")), str(_planet_data.get("planet_name", "")))


func _rebuild_quests_ui() -> void:
	for ch in _quests_box.get_children():
		ch.queue_free()
	_credits_lbl.text = "%d Cr" % GameState.credits
	var here_loc := str(_planet_data.get("location_id", ""))
	var here_sys := str(_system_data.get("id", ""))

	# 1. Active Quests completable RIGHT HERE!
	for q in GameState.active_quests:
		var is_turnin := (str(q.get("target_location", "")) == here_loc or str(q.get("target_system", "")) == here_sys)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#102238", "#3CE89E" if is_turnin else "#F2B134", 1, 6, 0.94))
		_quests_box.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		card.add_child(v)
		v.add_child(UiThemeFactory.make_label("★ AKTIV: %s (+%d Cr)" % [str(q["title"]), int(q["reward_credits"])], 12, "#3CE89E" if is_turnin else "#F2B134", true))
		var sl := UiThemeFactory.make_label(str(q.get("summary", "")), 11, "#C8DAEC")
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD
		v.add_child(sl)
		if is_turnin and str(q.get("target_location", "")) == here_loc:
			var done_btn := Button.new()
			done_btn.text = "✔ AUFTRAG ABGEBEN & +%d Cr KASSIEREN" % int(q["reward_credits"])
			done_btn.custom_minimum_size = Vector2(0, 30)
			UiThemeFactory.style_button(done_btn, true, "#3CE89E")
			var qid := str(q["id"])
			done_btn.pressed.connect(func(): _complete_quest(qid))
			v.add_child(done_btn)

	# 2. New Available Quests in this System!
	for qdef in _system_data.get("quests", []):
		var qid := str(qdef["id"])
		if qid in GameState.completed_quest_ids or _is_quest_active(qid):
			continue
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#0E1D33", "#22E3FF", 1, 6, 0.92))
		_quests_box.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		card.add_child(v)
		v.add_child(UiThemeFactory.make_label("%s  (+%d Cr)" % [str(qdef["title"]), int(qdef["reward_credits"])], 12, "#22E3FF", true))
		var sl := UiThemeFactory.make_label("%s\nAuftraggeber: %s" % [str(qdef.get("summary", "")), str(qdef.get("giver", ""))], 11, "#C8DAEC")
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD
		v.add_child(sl)
		var acc_btn := Button.new()
		acc_btn.text = "AUFTRAG ANNEHMEN"
		acc_btn.custom_minimum_size = Vector2(0, 28)
		UiThemeFactory.style_button(acc_btn, true, "#22E3FF")
		acc_btn.pressed.connect(func(): _accept_quest(qdef))
		v.add_child(acc_btn)

	if _quests_box.get_child_count() == 0:
		_quests_box.add_child(UiThemeFactory.make_label("Alle lokalen Aufträge erledigt! Öffne die Galaxie-Sternenkarte [M] für neue Systeme & Verträge.", 12, "#8CA7C4"))


func _is_quest_active(qid: String) -> bool:
	for q in GameState.active_quests:
		if str(q.get("id", "")) == qid:
			return true
	return false


func _accept_quest(qdef: Dictionary) -> void:
	GameState.active_quests.append(qdef.duplicate(true))
	_bartender_portrait.set_expression("happy")
	_bartender_portrait.speak_for(2.2)
	_dialogue_lbl.text = "%s:\n„Abgemacht! Zielkoordinaten sind auf deiner Sternenkarte [M] markiert.“" % str(_planet_data.get("bartender_name", "Barkeeper"))
	EventBus.log_message.emit("AUFTRAG", "Neuer Vertrag angenommen: %s (+%d Cr)!" % [str(qdef["title"]), int(qdef["reward_credits"])])
	_rebuild_quests_ui()


func _complete_quest(qid: String) -> void:
	for i in range(GameState.active_quests.size()):
		if str(GameState.active_quests[i].get("id", "")) == qid:
			var q: Dictionary = GameState.active_quests[i]
			var rew := int(q.get("reward_credits", 1000))
			GameState.credits += rew
			GameState.completed_contracts += 1
			GameState.completed_quest_ids.append(qid)
			GameState.active_quests.remove_at(i)
			_bartender_portrait.set_expression("happy")
			_bartender_portrait.speak_for(2.8)
			_dialogue_lbl.text = "%s:\n„Erstklassige Arbeit, Captain! +%d Cr direkt auf dein Konto überwiesen.“" % [str(_planet_data.get("bartender_name", "Barkeeper")), rew]
			EventBus.log_message.emit("AUFTRAG", "Vertrag abgeschlossen: %s (+%d Cr)!" % [str(q["title"]), rew])
			_rebuild_quests_ui()
			return


func _rebuild_crew_ui() -> void:
	for ch in _crew_box.get_children():
		ch.queue_free()
	for i in range(_local_recruits.size()):
		var cand: Dictionary = _local_recruits[i]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel_style("#102238", "#2B4A6E", 1, 6, 0.92))
		_crew_box.add_child(card)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		card.add_child(h)
		var pr := PortraitRenderer.new()
		pr.compact_card_mode = true
		pr.show_wusel_preview = false
		pr.custom_minimum_size = Vector2(58, 66)
		pr.set_profile(cand.get("profile", {}))
		h.add_child(pr)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		v.add_child(UiThemeFactory.make_label(str(cand.get("name", "Crew")), 12, "#DCE6F0", true))
		v.add_child(UiThemeFactory.make_label(str(cand.get("role_title", "")), 10, "#8CA7C4"))
		var cost := int(cand.get("hire_cost", 650))
		var btn := Button.new()
		btn.text = "ANHEUERN (-%d Cr)" % cost
		btn.custom_minimum_size = Vector2(0, 26)
		UiThemeFactory.style_button(btn, GameState.credits >= cost, "#3CE89E")
		var idx := i
		btn.pressed.connect(func(): _hire_local_crew(idx))
		v.add_child(btn)


func _hire_local_crew(idx: int) -> void:
	if idx < 0 or idx >= _local_recruits.size():
		return
	var cand: Dictionary = _local_recruits[idx]
	var cost := int(cand.get("hire_cost", 650))
	if GameState.credits < cost:
		_bartender_portrait.set_expression("worried")
		_bartender_portrait.speak_for(1.8)
		_dialogue_lbl.text = "Nicht genug Credits (%d Cr benötigt)!" % cost
		return
	GameState.credits -= cost
	_local_recruits.remove_at(idx)
	crew_hired.emit(cand)
	_bartender_portrait.set_expression("happy")
	_bartender_portrait.speak_for(2.0)
	_dialogue_lbl.text = "%s geht direkt an Bord deines Schiffs!" % str(cand.get("name", "Crew"))
	_credits_lbl.text = "%d Cr" % GameState.credits
	_rebuild_crew_ui()


func _on_order_drink() -> void:
	var price := int(_planet_data.get("drink_price", 40))
	if GameState.credits < price:
		_bartender_portrait.set_expression("worried")
		_bartender_portrait.speak_for(1.6)
		_dialogue_lbl.text = "Sorry Captain, ohne Credits bleibt das Glas leer!"
		return
	GameState.credits -= price
	_credits_lbl.text = "%d Cr" % GameState.credits
	var rumors: Array = _planet_data.get("rumors", [])
	var rtxt := str(rumors[_rng.randi_range(0, rumors.size() - 1)]) if not rumors.is_empty() else "Alles ruhig im Sektor."
	# Bar Rumors unlock Hidden Secret Sectors (like the Ancient Battlefield 'DAS EISEN-GRAB')!
	var unlocked_sec := GameState.unlock_secret_sector_from_rumor()
	if not unlocked_sec.is_empty():
		rtxt = "✦ GEHEIMKOORDINATEN ENTSCHLÜSSELT: %s!\n%s\n(Jetzt auf der Galaxie-Sternenkarte [M] anspringbar!)" % [
			str(unlocked_sec.get("name", "GEHEIMSEKTOR")),
			str(unlocked_sec.get("rumor_hint", "")),
		]
	_bartender_portrait.set_expression("happy")
	_bartender_portrait.speak_for(2.6)
	_dialogue_lbl.text = "%s schenkt ein:\n„Auf einen guten Flug, Captain!“" % str(_planet_data.get("bartender_name", "Barkeeper"))
	_rumor_lbl.text = "NEUES GERÜCHT:\n" + rtxt


func _on_repair_ship() -> void:
	if GameState.credits < 120:
		_dialogue_lbl.text = "Raumhafen-Mechaniker brauchen 120 Cr für die Komplett-Reparatur."
		return
	GameState.credits -= 120
	_credits_lbl.text = "%d Cr" % GameState.credits
	ship_repaired_full.emit()
	_dialogue_lbl.text = "Raumhafen-Crew hat alle Hüllenschäden behoben (-120 Cr)!"


func _on_launch_orbit() -> void:
	visible = false
	launched_to_orbit.emit()


func _draw_landing_cutscene() -> void:
	## Letterbox Cinemascope HUD Overlay over the live 3D Blender Landing SubViewport!
	var vp := _cutscene_canvas.size
	var mono := UiThemeFactory.get_mono_font()
	var disp := UiThemeFactory.get_display_font()
	var accent := Color(str(_planet_data.get("accent_color", "#22E3FF")))

	# Classic Widescreen Cinemascope Letterbox Bars (Star Wars film look!)
	_cutscene_canvas.draw_rect(Rect2(0, 0, vp.x, 76), Color(0.01, 0.02, 0.04, 0.92))
	_cutscene_canvas.draw_rect(Rect2(0, vp.y - 68, vp.x, 68), Color(0.01, 0.02, 0.04, 0.92))
	_cutscene_canvas.draw_line(Vector2(0, 76), Vector2(vp.x, 76), Color(accent.r, accent.g, accent.b, 0.55), 1.6)
	_cutscene_canvas.draw_line(Vector2(0, vp.y - 68), Vector2(vp.x, vp.y - 68), Color(accent.r, accent.g, accent.b, 0.55), 1.6)

	var cx := vp.x * 0.5
	var shot_lbl := "ANFLUG-VEKTOR // ATMOSPHÄREN-EINTRITT: %s" % str(_planet_data.get("planet_name", "PLANET"))
	if _cutscene_t >= 4.0:
		shot_lbl = "TOUCHDOWN // WILLKOMMEN IN '%s'" % str(_planet_data.get("bar_name", "BAR"))
	elif _cutscene_t >= 2.0:
		shot_lbl = "ÜBERFLUG // RAUMHAFEN %s — LANDELICHTER AKTIV" % str(_planet_data.get("starport_name", "SEKTOR 7"))
	var eng_nm := str(GameState.get_active_engine().get("name", "Triebwerk"))
	_cutscene_canvas.draw_string(disp, Vector2(24, 46), shot_lbl, HORIZONTAL_ALIGNMENT_CENTER, vp.x - 48, 19, accent)
	_cutscene_canvas.draw_string(mono, Vector2(24, vp.y - 38), "SCHIFF: %s  •  ANTRIEB: %s  •  ANBAUTEN: %d  •  [KLICK / TASTE] ÜBERSPRINGEN" % [
		GameState.active_ship_id.to_upper(), eng_nm, _ship_ext_mods.size()
	], HORIZONTAL_ALIGNMENT_CENTER, vp.x - 48, 12, Color("#9AB6D4"))
