extends Node
## Global typed EventBus for loose coupling across all FREEPORT VECTOR systems.

# Navigation & Game Flow
signal captain_created(profile: Dictionary)
signal livery_changed(livery_id: String)
signal controls_config_changed(config: Dictionary)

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

# Toast / Log Feed
signal log_message(category: String, text: String)
