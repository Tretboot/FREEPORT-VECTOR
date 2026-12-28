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

var controller: DockingController = null
var ship: ShipEntity = null

var _bolts: Array[Dictionary] = [] # {bolt: SectorLaser, kind: "enemy"|"turret", damage: float, dir: Vector2}
var _pending: Array[Dictionary] = [] # {d, patrol, color, speed, damaging, spread_min, spread_max}
var _turret_cooldown: float = 0.0
var _rng := RandomNumberGenerator.new()


func setup(p_controller: DockingController) -> void:
	controller = p_controller
	ship = p_controller.ship
	_rng.randomize()


func step(delta: float) -> void:
	if ship == null:
		return
	_step_pending(delta)
	_step_bolts(delta)
	_step_patrol_damage(delta)
	_step_turrets(delta)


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

func _spawn_bolt(from: Vector2, vel: Vector2, color: Color, kind: String, damage: float) -> void:
	var bolt := SectorLaser.new()
	bolt.name = "Laser_%d" % (_bolts.size() + 1)
	add_child(bolt)
	bolt.launch(from, vel, color)
	_bolts.append({"bolt": bolt, "kind": kind, "damage": damage, "dir": vel.normalized()})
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
		if entry["kind"] == "enemy":
			_step_enemy_bolt(entry, i)
		else:
			_step_turret_bolt(entry, i)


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
	# Leichter Physik-Setz + persistenter Hüllen-Chip an einer Außenwand.
	ship.velocity += (entry["dir"] as Vector2) * 26.0
	var wall := _random_exterior_wall_tile()
	if wall != Vector2i(-1, -1):
		ship.grid.add_damage(wall, "bullet_holes", 0.2 + _rng.randf_range(0.0, 0.3), "Laser-Treffer (Unterdrueckungsfeuer)")
		ship.queue_redraw()
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "explosion", 0.85, -9.0)
		am.call("play_sfx", "hull_scrape", 1.1, -7.0)
	EventBus.log_message.emit("TREFFER", "Gegnerischer Laserbohrer strike! Huellenschaden — ausweichen oder Surrender machen.")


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
	for p in controller.patrols():
		if str(p.get("disposition", "")) == "friendly" or bool(p.get("dead", false)):
			continue
		if bolt.global_position.distance_to(p["pos"]) < PATROL_HIT_RADIUS:
			_on_patrol_hit(p, bolt)
			_retire_bolt(entry, i)
			return


func _on_patrol_hit(p: Dictionary, bolt: SectorLaser) -> void:
	var sparks := SparkBurst.new()
	add_child(sparks)
	sparks.burst(p["pos"], bolt.beam_color, 0.8, 16)
	var hp := int(p.get("hp", 36)) - int(TURRET_DAMAGE)
	p["hp"] = hp
	if hp <= 0:
		p["dead"] = true
		p["respawn_timer"] = 30.0
		p["pursuit"] = false
		var big := SparkBurst.new()
		add_child(big)
		big.burst(p["pos"], Color("#FFB347"), 1.8, 44)
		EventBus.log_message.emit("SALVAGE", "%s zerstoert! Bergungstruemmer markiert — die Fraktion schickt Nachschub." % str(p.get("name", "")))
		EventBus.patrol_pursuit_changed.emit(false, 0.0)
	else:
		EventBus.log_message.emit("TURRET", "%s wird von der Point-Defense getroffen (HP %d)." % [str(p.get("name", "")), hp])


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