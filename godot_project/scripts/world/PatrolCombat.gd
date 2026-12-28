class_name PatrolCombat
extends Node
## M3.5 Combat- & Warnschuss-Direktor.
##
## Zoll: Abfang -> 4 WARNschüsse, die knapp am Rumpf vorbeiziehen (die Bolzen-Lichter
## streifen die normal-mapped Hülle in Rot/Amber) -> dann erst die Inspektion.
## Piraten (hostil): Unterdrückungsfeuer — einzelne schlagende Salven (Funken +
## persistente Hüllen-Chipschäden) + Vorbeischüsse; bei Enough Druck & langsamem
## Schiff: Surrender-Angebot (M4-Brücke). Spieler-Turrets (ext_point_defense_turret)
## feuern automatisch auf Feinde im Sektor (weapon_fired -> FM-SFX).

const HIT_RADIUS := 120.0
const NEAR_RADIUS := 300.0
const PATROL_HIT_RADIUS := 95.0
const TURRET_RANGE := 420.0
const TURRET_COOLDOWN := 1.4
const TURRET_DAMAGE := 12.0
const CUSTOMS_COLOR := Color("#E63956")
const CUSTOMS_GRAZE_COLOR := Color("#F2B134")
const PIRATE_COLOR := Color("#F2B134")
const PIRATE_HIT_COLOR := Color("#FF3E8A")
const TURRET_COLOR := Color("#3CE89E")

const PLAYER_WEAPON_COOLDOWN := 0.34
const PLAYER_WEAPON_DAMAGE := 16.0
const PLAYER_BOLT_COLOR := Color("#22E3FF")
const NPC_ENGAGE_RANGE := 950.0
const NPC_FIRE_COOLDOWN := 0.95

var controller: DockingController = null
var ship: ShipEntity = null

# Player Energy Shield + Live Debris + Dramatic Firefight Lighting!
var player_shield: float = 100.0
var player_max_shield: float = 100.0
var _shield_regen_delay: float = 0.0
var _player_weapon_cd: float = 0.0

var _bolts: Array[Dictionary] = [] # {bolt: SectorLaser, kind: "enemy"|"turret"|"player"|"npc_vs_npc", damage: float, dir: Vector2, source_patrol: Dictionary, target_patrol: Dictionary}
var _pending: Array[Dictionary] = []
var _debris: Array[Dictionary] = [] # {pos: Vector2, vel: Vector2, rot: float, vrot: float, size: float, col: Color, life: float, max_life: float, salvage_cr: int}
var _flash_lights: Array[Dictionary] = [] # {light: PointLight2D, t: float, max_t: float, base_e: float}
var _debris_canvas: Node2D = null
var _light_tex: Texture2D = null
var _turret_cooldown: float = 0.0
var _npc_skirmish_cd: float = 1.5
var _rng := RandomNumberGenerator.new()


func setup(p_controller: DockingController) -> void:
	controller = p_controller
	ship = p_controller.ship
	_rng.randomize()
	_light_tex = ShipEntity._build_radial_light_texture(128)
	_debris_canvas = Node2D.new()
	_debris_canvas.name = "CombatDebrisLayer"
	_debris_canvas.z_index = 12
	_debris_canvas.draw.connect(_draw_debris)
	add_child(_debris_canvas)


func step(delta: float) -> void:
	if ship == null:
		return
	_player_weapon_cd = maxf(0.0, _player_weapon_cd - delta)
	_shield_regen_delay = maxf(0.0, _shield_regen_delay - delta)
	if _shield_regen_delay <= 0.0 and player_shield < player_max_shield:
		player_shield = minf(player_max_shield, player_shield + delta * 6.5)
		ship.update_shield_visual(player_shield / maxf(1.0, player_max_shield), 0.0, 0.0)
	_step_pending(delta)
	_step_bolts(delta)
	_step_patrol_damage(delta)
	_step_turrets(delta)
	_step_npc_skirmishes(delta)
	_step_debris_and_flashes(delta)


## Active Player Space Combat! Fires twin forward plasma cannons (with dynamic muzzle light)!
func fire_player_weapons(aim_world_pos: Vector2 = Vector2.ZERO) -> bool:
	if ship == null or _player_weapon_cd > 0.0:
		return false
	_player_weapon_cd = PLAYER_WEAPON_COOLDOWN
	var fwd := Vector2.RIGHT.rotated(ship.rotation)
	if aim_world_pos != Vector2.ZERO:
		var to_aim := (aim_world_pos - ship.global_position)
		if to_aim.length() > 40.0 and fwd.dot(to_aim.normalized()) > 0.25:
			fwd = to_aim.normalized()
	var right := fwd.rotated(PI * 0.5)
	var nose_dist := float(ship.grid.width) * 16.0 * 0.72
	for side: float in [-1.0, 1.0]:
		var muzzle: Vector2 = ship.global_position + fwd * nose_dist + right * (side * 24.0)
		_spawn_bolt(muzzle, fwd * 690.0 + ship.velocity * 0.35, PLAYER_BOLT_COLOR, "player", PLAYER_WEAPON_DAMAGE)
	_spawn_firefight_flash(ship.global_position + fwd * nose_dist, PLAYER_BOLT_COLOR, 1.85, 3.6, 0.14)
	EventBus.space_combat_event.emit("player_fire", ship.global_position, "Bordgeschütze abgefeuert")
	return true


## Spawns an intense transient PointLight2D flash that illuminates surrounding normal-mapped hulls!
func _spawn_firefight_flash(wpos: Vector2, col: Color, energy: float, scale_f: float, dur: float) -> void:
	if _light_tex == null:
		return
	var lt := PointLight2D.new()
	lt.texture = _light_tex
	lt.global_position = wpos
	lt.color = col
	lt.energy = energy
	lt.texture_scale = scale_f
	lt.height = 75.0
	lt.range_z_min = -60
	lt.range_z_max = 35
	add_child(lt)
	_flash_lights.append({"light": lt, "t": dur, "max_t": dur, "base_e": energy})


## Spawns spinning hull debris plates + glowing salvage crate when ships take damage or explode!
func spawn_hull_debris(wpos: Vector2, count: int, col: Color, with_salvage_cr: int = 0) -> void:
	for i in range(count):
		var ang := _rng.randf_range(0.0, TAU)
		var spd := _rng.randf_range(45.0, 210.0)
		_debris.append({
			"pos": wpos + Vector2.RIGHT.rotated(ang) * _rng.randf_range(6.0, 28.0),
			"vel": Vector2.RIGHT.rotated(ang) * spd,
			"rot": _rng.randf_range(0.0, TAU),
			"vrot": _rng.randf_range(-6.0, 6.0),
			"size": _rng.randf_range(6.0, 16.0),
			"col": col if (i % 3 == 0) else Color("#7B91AC"),
			"life": _rng.randf_range(4.5, 9.5),
			"max_life": 9.5,
			"salvage_cr": with_salvage_cr if (i == 0 and with_salvage_cr > 0) else 0,
		})


# ---------------------------------------------------------------------------
# Abfang-Sequenzen
# ---------------------------------------------------------------------------

func begin_intercept(p: Dictionary) -> void:
	var disp := str(p.get("disposition", "lawful"))
	if disp == "friendly":
		EventBus.log_message.emit("GILDE", "Gilde-Kurier: \"Kurs halten — hier gibt es nichts zu holen.\"")
		return
	if disp == "hostile":
		EventBus.log_message.emit("KART", "Kobal-Kartell: \"Engine stop, sonst entboarden wir!\" — Unterdrückungsfeuer!")
		_suppression_volley(p)
	else:
		EventBus.log_message.emit("ZOLL", "%s: \"Letzte Warnung — erwidern Sie nicht, feuern Sie Warnschüsse!\"" % str(p.get("name", "")))
		_warning_volley(p)


func _warning_volley(p: Dictionary) -> void:
	# 4 reine Vorbeischüsse (rot -> amber), gestaffelt; danach Inspection-Finish.
	for i in 4:
		_pending.append({
			"d": float(i) * 0.35,
			"patrol": p,
			"color": CUSTOMS_COLOR.lerp(CUSTOMS_GRAZE_COLOR, float(i) / 3.0),
			"speed": 360.0,
			"damaging": false,
			"spread_min": 140.0,
			"spread_max": 260.0,
		})
	get_tree().create_timer(2.6).timeout.connect(func():
		if ship != null and is_instance_valid(ship) and not bool(p.get("dead", false)):
			var docked := controller != null and controller.state == DockingController.STATE_DOCKED
			if not docked:
				ship.start_customs_inspection()
	)


func _suppression_volley(p: Dictionary) -> void:
	# 6 Salven: 2 schlagend (Funken + Chipschaden), 4 vorbeiziehend.
	var count := int(p.get("suppression_count", 0)) + 6
	p["suppression_count"] = count
	for i in 6:
		var damaging := (i == 2 or i == 5)
		_pending.append({
			"d": float(i) * 0.3,
			"patrol": p,
			"color": PIRATE_HIT_COLOR if damaging else PIRATE_COLOR,
			"speed": 400.0 if damaging else 360.0,
			"damaging": damaging,
			"spread_min": 20.0 if damaging else 150.0,
			"spread_max": 95.0 if damaging else 270.0,
		})
	# Surrender-Druck: genug Salven + langsamendes Schiff -> Angebot (einmalig pro Patrouille).
	if count >= 6:
		get_tree().create_timer(2.2).timeout.connect(_maybe_offer_surrender.bind(p))


func _maybe_offer_surrender(p: Dictionary) -> void:
	if ship == null or not is_instance_valid(ship):
		return
	if bool(p.get("dead", false)) or bool(p.get("surrender_offered", false)):
		return
	if ship.velocity.length() < 45.0:
		p["surrender_offered"] = true
		EventBus.surrender_offer.emit(str(p.get("faction_id", "")))
		EventBus.log_message.emit("KART", "Kobal-Kartell: \"Motor aus & Hände sichtbar — oder wir klettern rüber!\" (Surrender-Angebot — Kaperei folgt in M4)")


func _step_pending(delta: float) -> void:
	for i in range(_pending.size() - 1, -1, -1):
		var q: Dictionary = _pending[i]
		q["d"] = float(q["d"]) - delta
		if float(q["d"]) > 0.0:
			continue
		_pending.remove_at(i)
		var p: Dictionary = q["patrol"]
		if p.is_empty() or bool(p.get("dead", false)):
			continue
		var from: Vector2 = p["pos"]
		var aim := ship.global_position
		var off_dist := _rng.randf_range(float(q["spread_min"]), float(q["spread_max"]))
		var off_ang := _rng.randf_range(0.0, TAU)
		var aim_point := aim + Vector2.RIGHT.rotated(off_ang) * off_dist
		var dir := (aim_point - from).normalized()
		var dmg := 10.0 if bool(q.get("damaging", false)) else 0.0
		_spawn_bolt(from, dir * float(q["speed"]), q["color"], "enemy", dmg)


# ---------------------------------------------------------------------------
# Bolzen: Treffer & Near-Miss (Grazing-Glow)
# ---------------------------------------------------------------------------

func _spawn_bolt(from: Vector2, vel: Vector2, color: Color, kind: String, damage: float, src_p: Dictionary = {}, tgt_p: Dictionary = {}) -> void:
	var bolt := SectorLaser.new()
	bolt.name = "Laser_%d" % (_bolts.size() + 1)
	add_child(bolt)
	bolt.launch(from, vel, color)
	_bolts.append({"bolt": bolt, "kind": kind, "damage": damage, "dir": vel.normalized(), "source_patrol": src_p, "target_patrol": tgt_p})
	EventBus.weapon_fired.emit("sector_laser_%s" % kind)
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_spatial_sfx"):
		am.call("play_spatial_sfx", "weapon_laser", from, _rng.randf_range(0.92, 1.12), -6.0)
	elif am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "weapon_laser", _rng.randf_range(0.92, 1.12), -7.0)


func _step_bolts(_delta: float) -> void:
	for i in range(_bolts.size() - 1, -1, -1):
		var entry: Dictionary = _bolts[i]
		var bolt: SectorLaser = entry["bolt"]
		if bolt == null or not is_instance_valid(bolt) or bolt.is_queued_for_deletion():
			_bolts.remove_at(i)
			continue
		var k := str(entry["kind"])
		if k == "enemy":
			_step_enemy_bolt(entry, i)
		elif k == "npc_vs_npc":
			_step_npc_bolt(entry, i)
		else:
			_step_turret_bolt(entry, i)


func _step_npc_bolt(entry: Dictionary, i: int) -> void:
	var bolt: SectorLaser = entry["bolt"]
	var tgt: Dictionary = entry.get("target_patrol", {})
	if tgt.is_empty() or bool(tgt.get("dead", false)):
		return
	if bolt.global_position.distance_to(tgt["pos"]) < PATROL_HIT_RADIUS:
		_on_patrol_hit(tgt, bolt, float(entry.get("damage", 10.0)), false)
		_retire_bolt(entry, i)


## Live Sector Ecosystem: CPC Patrols chase & fight Kobal Pirates across the sector (drawing patrols away on radar)!
func _step_npc_skirmishes(delta: float) -> void:
	if controller == null:
		return
	_npc_skirmish_cd -= delta
	if _npc_skirmish_cd > 0.0:
		return
	_npc_skirmish_cd = NPC_FIRE_COOLDOWN
	var pats := controller.patrols()
	for p in pats:
		if bool(p.get("dead", false)) or bool(p.get("pursuit", false)):
			continue
		var disp := str(p.get("disposition", "lawful"))
		if disp == "friendly":
			continue
		var enemy_disp := "hostile" if disp == "lawful" else "lawful"
		for q in pats:
			if bool(q.get("dead", false)) or str(q.get("disposition", "")) != enemy_disp:
				continue
			var d := (p["pos"] as Vector2).distance_to(q["pos"] as Vector2)
			if d <= NPC_ENGAGE_RANGE:
				var aim_dir := ((q["pos"] as Vector2) - (p["pos"] as Vector2)).normalized().rotated(_rng.randf_range(-0.08, 0.08))
				var bcol := CUSTOMS_COLOR if disp == "lawful" else PIRATE_COLOR
				_spawn_bolt(p["pos"], aim_dir * 520.0, bcol, "npc_vs_npc", 8.0, p, q)
				_spawn_firefight_flash(p["pos"], bcol, 1.45, 4.2, 0.16)
				break


func _step_debris_and_flashes(delta: float) -> void:
	for i in range(_flash_lights.size() - 1, -1, -1):
		var fl: Dictionary = _flash_lights[i]
		fl["t"] = float(fl["t"]) - delta
		var lt: PointLight2D = fl["light"]
		if float(fl["t"]) <= 0.0 or lt == null or not is_instance_valid(lt):
			if lt != null and is_instance_valid(lt):
				lt.queue_free()
			_flash_lights.remove_at(i)
		else:
			lt.energy = float(fl["base_e"]) * (float(fl["t"]) / maxf(0.01, float(fl["max_t"])))

	for j in range(_debris.size() - 1, -1, -1):
		var db: Dictionary = _debris[j]
		db["pos"] = (db["pos"] as Vector2) + (db["vel"] as Vector2) * delta
		db["vel"] = (db["vel"] as Vector2) * (1.0 - delta * 0.45)
		db["rot"] = float(db["rot"]) + float(db["vrot"]) * delta
		db["life"] = float(db["life"]) - delta
		var scr := int(db.get("salvage_cr", 0))
		if scr > 0 and ship != null and (db["pos"] as Vector2).distance_to(ship.global_position) <= 185.0:
			GameState.credits += scr
			db["salvage_cr"] = 0
			db["life"] = 0.0
			EventBus.log_message.emit("BERGUNG", "Kampf-Trümmer geborgen (+%d Cr)!" % scr)
		if float(db["life"]) <= 0.0:
			_debris.remove_at(j)

	if _debris_canvas != null:
		_debris_canvas.queue_redraw()


func _draw_debris() -> void:
	if _debris_canvas == null:
		return
	for db in _debris:
		var pos: Vector2 = db["pos"]
		var sz: float = float(db["size"])
		var a := clampf(float(db["life"]) / 1.5, 0.0, 1.0)
		var col: Color = db["col"]
		col.a = a
		if int(db.get("salvage_cr", 0)) > 0:
			_debris_canvas.draw_arc(pos, 18.0, 0.0, TAU, 18, Color(0.24, 0.91, 0.62, a), 2.2)
			_debris_canvas.draw_rect(Rect2(pos - Vector2(7, 7), Vector2(14, 14)), Color(0.95, 0.69, 0.20, a))
		else:
			_debris_canvas.draw_set_transform(pos, float(db["rot"]), Vector2.ONE)
			var poly := PackedVector2Array([Vector2(-sz, -sz * 0.45), Vector2(sz * 0.8, -sz * 0.3), Vector2(sz, sz * 0.5), Vector2(-sz * 0.6, sz * 0.4)])
			_debris_canvas.draw_colored_polygon(poly, col)
			_debris_canvas.draw_polyline(PackedVector2Array([poly[0], poly[1], poly[2], poly[3], poly[0]]), Color(0.04, 0.07, 0.13, a), 1.4)
			_debris_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _step_enemy_bolt(entry: Dictionary, i: int) -> void:
	var bolt: SectorLaser = entry["bolt"]
	var d := bolt.global_position.distance_to(ship.global_position)
	if d < HIT_RADIUS and float(entry["damage"]) > 0.0:
		_on_ship_hit(bolt, entry)
		_retire_bolt(entry, i)
	elif d < NEAR_RADIUS and not bolt.near_missed:
		bolt.near_missed = true
		_on_ship_graze(bolt)


func _on_ship_hit(bolt: SectorLaser, entry: Dictionary) -> void:
	var sparks := SparkBurst.new()
	add_child(sparks)
	sparks.burst(bolt.global_position, bolt.beam_color, 1.25, 30)
	_spawn_firefight_flash(bolt.global_position, bolt.beam_color, 2.2, 5.2, 0.22)
	_shield_regen_delay = 4.5
	var hit_ang := (bolt.global_position - ship.global_position).angle() - ship.rotation
	var dmg := float(entry.get("damage", 10.0))
	if player_shield > 0.0:
		player_shield = maxf(0.0, player_shield - dmg * 2.2)
		ship.update_shield_visual(player_shield / maxf(1.0, player_max_shield), 1.0, hit_ang)
		var am_s := get_node_or_null("/root/AudioManager")
		if am_s != null and am_s.has_method("play_sfx"):
			am_s.call("play_sfx", "hull_scrape", 1.38, -9.0)
		EventBus.log_message.emit("SCHILDE", "Energieschild fängt Treffer ab! Schild: %d%%" % int(round(player_shield)))
		return
	# Shields down -> Hull impact + flying debris + persistent hull scar!
	ship.velocity += (entry["dir"] as Vector2) * 26.0
	spawn_hull_debris(bolt.global_position, 5, bolt.beam_color, 0)
	var wall := _random_exterior_wall_tile()
	if wall != Vector2i(-1, -1):
		ship.grid.add_damage(wall, "bullet_holes", 0.25 + _rng.randf_range(0.0, 0.35), "Laser-Treffer (Gefecht)")
		ship.queue_redraw()
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "explosion", 0.85, -9.0)
		am.call("play_sfx", "hull_scrape", 1.1, -7.0)
	EventBus.log_message.emit("TREFFER", "Schilde UNTEN — Hüllentreffer! Trümmer gelöst — ausweichen oder in Nebel fliehen!")


func _on_ship_graze(bolt: SectorLaser) -> void:
	# Grazing-Glow: abklingender Phosphor-Schimmer + Pulslicht auf der normal-mapped Huelle.
	ship.pulse_graze(bolt.beam_color, 0.9, bolt.global_position)
	var sparks := SparkBurst.new()
	add_child(sparks)
	var to_ship := (ship.global_position - bolt.global_position).normalized()
	var graze_pos := bolt.global_position + to_ship * HIT_RADIUS * 0.7
	sparks.burst(graze_pos, bolt.beam_color, 0.4, 9)
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "hull_scrape", 1.35, -15.0)


func _retire_bolt(entry: Dictionary, i: int) -> void:
	var bolt: SectorLaser = entry["bolt"]
	if bolt != null and is_instance_valid(bolt):
		bolt.queue_free()
	_bolts.remove_at(i)


func _step_turret_bolt(entry: Dictionary, i: int) -> void:
	var bolt: SectorLaser = entry["bolt"]
	if controller == null:
		_retire_bolt(entry, i)
		return
	var is_player := str(entry.get("kind", "")) == "player"
	for p in controller.patrols():
		if (not is_player and str(p.get("disposition", "")) == "friendly") or bool(p.get("dead", false)):
			continue
		if bolt.global_position.distance_to(p["pos"]) < PATROL_HIT_RADIUS:
			_on_patrol_hit(p, bolt, float(entry.get("damage", TURRET_DAMAGE)), is_player)
			_retire_bolt(entry, i)
			return


func _on_patrol_hit(p: Dictionary, bolt: SectorLaser, dmg: float = TURRET_DAMAGE, by_player: bool = true) -> void:
	var sparks := SparkBurst.new()
	add_child(sparks)
	sparks.burst(p["pos"], bolt.beam_color, 0.95, 22)
	_spawn_firefight_flash(p["pos"], bolt.beam_color, 2.0, 4.8, 0.18)
	spawn_hull_debris(p["pos"], 4, bolt.beam_color, 0)
	var hp := int(p.get("hp", 36)) - int(round(dmg))
	p["hp"] = hp
	if by_player and str(p.get("disposition", "")) == "lawful":
		GameState.wanted_stars = mini(4, GameState.wanted_stars + 1)
		p["pursuit"] = true
	if hp <= 0:
		p["dead"] = true
		p["respawn_timer"] = 36.0
		p["pursuit"] = false
		var big := SparkBurst.new()
		add_child(big)
		big.burst(p["pos"], Color("#FFB347"), 2.1, 52)
		_spawn_firefight_flash(p["pos"], Color("#FFAE38"), 3.2, 8.5, 0.45)
		spawn_hull_debris(p["pos"], 14, Color("#F2B134"), 480 if str(p.get("disposition", "")) == "hostile" else 260)
		var am_e := get_node_or_null("/root/AudioManager")
		if am_e != null and am_e.has_method("play_spatial_sfx"):
			am_e.call("play_spatial_sfx", "explosion", p["pos"], 0.88, -3.0)
		EventBus.log_message.emit("SALVAGE", "%s zerstört! Glühende Wrackteile & Bergungs-Kiste treiben im All!" % str(p.get("name", "")))
		EventBus.patrol_pursuit_changed.emit(false, 0.0)
	elif by_player:
		EventBus.log_message.emit("GEFECHT", "%s getroffen (Hülle %d HP)!" % [str(p.get("name", "")), hp])


func _step_patrol_damage(delta: float) -> void:
	if controller == null:
		return
	for p in controller.patrols():
		if not bool(p.get("dead", false)):
			continue
		p["respawn_timer"] = maxf(0.0, float(p.get("respawn_timer", 0.0)) - delta)
		if float(p["respawn_timer"]) <= 0.0:
			p["dead"] = false
			p["hp"] = 36 if str(p.get("disposition", "")) == "hostile" else 60
			p["scan_progress"] = 0.0
			p["suppression_count"] = 0
			EventBus.log_message.emit("ZOLL", "%s kehrt als Ersatzpatrouille zur Route zurueck." % str(p.get("name", "")))


# ---------------------------------------------------------------------------
# Point-Defense-Turret (automatisches Engage)
# ---------------------------------------------------------------------------

func _step_turrets(delta: float) -> void:
	_turret_cooldown = maxf(0.0, _turret_cooldown - delta)
	if _turret_cooldown > 0.0 or controller == null or ship == null:
		return
	var turret_gp := _find_turret_module()
	if turret_gp == Vector2i(-1, -1):
		return
	var best: Dictionary = {}
	var best_d := TURRET_RANGE
	for p in controller.patrols():
		if str(p.get("disposition", "")) == "friendly" or bool(p.get("dead", false)):
			continue
		var d := ship.global_position.distance_to(p["pos"])
		if d < best_d:
			best_d = d
			best = p
	if best.is_empty():
		return
	var muzzle := ship.to_global(ship.grid.tile_to_local_center(turret_gp))
	var aim := (best["pos"] as Vector2) + Vector2.RIGHT.rotated(_rng.randf_range(0.0, TAU)) * _rng.randf_range(0.0, 26.0)
	var dir := (aim - muzzle).normalized()
	_spawn_bolt(muzzle, dir * 540.0, TURRET_COLOR, "turret", TURRET_DAMAGE)
	_turret_cooldown = TURRET_COOLDOWN


func _find_turret_module() -> Vector2i:
	for gp in ship.grid.installed_modules.keys():
		if str(ship.grid.installed_modules[gp]) == "ext_point_defense_turret":
			return gp
	return Vector2i(-1, -1)


func _random_exterior_wall_tile() -> Vector2i:
	var candidates: Array[Vector2i] = []
	for y in range(ship.grid.height):
		for x in range(ship.grid.width):
			var gp := Vector2i(x, y)
			if ship.grid.get_tile(gp) != "WALL":
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if ship.grid.get_tile(gp + d) == "VOID":
					candidates.append(gp)
					break
	if candidates.is_empty():
		return Vector2i(-1, -1)
	return candidates[_rng.randi_range(0, candidates.size() - 1)]