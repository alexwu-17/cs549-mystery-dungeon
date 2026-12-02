extends "res://scripts/core/main.gd"
var stages: Array = []
var last_tick: int
var actor_timings: Dictionary = {}
func load_test_floor() -> void:
	stages.clear()
	actor_timings.clear()
	last_tick = Time.get_ticks_usec()
	await super()
	stages.append({"through": "actors_and_fog", "ms": (Time.get_ticks_usec() - last_tick) / 1000.0})
func _loading_progress(stage: String, fraction: float) -> void:
	stages.append({"through": stage, "ms": (Time.get_ticks_usec() - last_tick) / 1000.0})
	last_tick = Time.get_ticks_usec()
	await super(stage, fraction)

func spawn_test_enemies() -> void:
	# Keep species selection identical between before/after runs as well as maps.
	enemy_spawn_rng.seed = 74219 + floor_number
	var started := Time.get_ticks_usec()
	super()
	actor_timings.enemies_ms = (Time.get_ticks_usec() - started) / 1000.0

func refresh_fog() -> void:
	var started := Time.get_ticks_usec()
	super()
	actor_timings.fog_ms = (Time.get_ticks_usec() - started) / 1000.0
