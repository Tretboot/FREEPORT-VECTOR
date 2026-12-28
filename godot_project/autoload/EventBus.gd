extends Node
## Global typed EventBus for loose coupling across all FREEPORT VECTOR systems.

# Navigation & Game Flow
signal captain_created(profile: Dictionary)
signal livery_changed(livery_id: String)
signal controls_config_changed(config: Dictionary)
signal gfx_config_changed(config: Dictionary) # GRAFIK & RETRO-FX (80er/90er-Look)

# Zoom, Roof & Flight
signal zoom_mode_changed(mode: String, zoom_value: float) # "INTERIOR" | "TRANSITION" | "FLIGHT"
signal roof_alpha_changed(alpha: float)
signal transponder_toggled(active: bool)
signal autopilot_waypoint_set(world_pos: Vector2)
signal autopilot_cleared()
signal flight_status_changed(status_text: String)

# Ship Grid, Cargo & Persistent Damage
signal ship_metrics_updated(metrics: Dictionary)
signal cargo_moved(cargo_uid: String, from_pos: Vector2i, to_pos: Vector2i)
signal tile_damaged(grid_pos: Vector2i, damage_type: String, severity: float)
signal tile_repaired(grid_pos: Vector2i)

# Wusel Bots, JobBoard & RTS/Syndicate Squads
signal job_posted(job: Dictionary)
signal job_completed(job_id: String, bot_id: String, was_mishap: bool)
signal bot_mishap_triggered(bot_id: String, bubble_text: String, grid_pos: Vector2i)
signal squad_selection_changed(unit_ids: Array)
signal squad_stance_changed(stance: String)
signal squad_overdrive_triggered(duration_s: float)

# Milestone 2: Customs Inspection, Tactile Panels, Passenger Chaos & Distractions
signal inspection_started(inspector_name: String, void_warning: bool)
signal inspection_updated(progress_pct: float, suspicion_pct: float, status_text: String)
signal inspection_emergency_window(reason: String, seconds_left: float, bribe_cost: int, bribe_chance: float)
signal inspection_decoy_found(item_name: String, fine_credits: int)
signal inspection_marder_caught(tip_credits: int)
signal inspection_finished(passed: bool, summary: String)
signal tactile_panel_requested(tile_pos: Vector2i, interactable_def: Dictionary)
signal tactile_panel_closed()
signal dampener_jolt_triggered(abuse_count: int)
signal distraction_triggered(kind: String, grid_pos: Vector2i)
signal passenger_event(unit_id: String, state_name: String, detail: String)

# Toast / Log Feed
signal log_message(category: String, text: String)

# Milestone 3: Docking-Manöver, Zero-Docking-Jettison, Patrouillen & Retro-Audio-Hooks
# (AudioManager bindet diese Signale defensiv — Namen & Argumentanzahl exakt halten!)
signal docking_state_changed(state_name: String, location_id: String) # "FREE_FLIGHT" | "DOCKING_MANEUVER" | "CAPTURED" | "DOCKED" | "TUG_ACTIVE" | "UNDOCKING"
signal docking_clamp_locked(location_id: String)
signal docking_impact(intensity: float)
signal thruster_state_changed(thrust_0_1: float, rcs_active: bool)
signal thruster_strafe_changed(strafe_0_1: float) # -1..1 seitlicher Schub (Triebwerk-Scheren-Pan)
signal weapon_fired(weapon_id: String)
signal patrol_pursuit_changed(in_pursuit: bool, threat_level: float)
signal sector_zone_changed(zone_id: String, danger_level: float)
signal prox_alarm_ping(urgency: float)
signal ui_click()
signal external_pod_jettisoned(item_id: String, item_name: String, mass_kg: float, world_pos: Vector2, impulse: Vector2)
signal drift_pod_retrieved(item_id: String, pod_uid: String)
signal tug_called(location_id: String, fee_credits: int)
signal surrender_offer(faction_id: String) # M3.5: Piraten-Surrender-Angebot (M4-Brücke für Kaperei)

# Career Progression, Swappable Engines, Crew Recruitment & Tutorial
signal engine_changed(engine_id: String)
signal crew_recruited(crew_def: Dictionary)
signal distress_rescued(event_id: String, reward_credits: int)
signal tutorial_step_completed(step_id: String)
signal star_system_changed(system_id: String, system_name: String)
signal planet_landed(planet_id: String, planet_name: String)

# v0.1.2: Fullscreen, Walkable Ship-to-Ship Boarding, Teleporter, Crew Stations, NPC Hailing & Story
signal display_mode_changed(mode_id: String)
signal npc_hailed(contact_id: String)
signal boarding_bridge_toggled(active: bool, target_name: String)
signal crew_station_assigned(unit_id: String, station_id: String)
signal story_progressed(stage: int, title: String)
signal crew_beamed(unit_id: String, to_boarded: bool, target_tile: Vector2i)
signal secret_sector_unlocked(system_id: String, system_name: String)
signal crew_story_hook_triggered(hook: Dictionary)
signal game_saved(slot_id: String, path: String)
signal game_loaded(slot_id: String)
signal custom_paint_changed(paint_cfg: Dictionary)
signal space_combat_event(kind: String, world_pos: Vector2, detail: String)
