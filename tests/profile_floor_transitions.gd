extends SceneTree
## Four real floor loads at 1080p. Uses the production loading screen and locks.

func _initialize() -> void: call_deferred("run")

func run() -> void:
	root.size = Vector2i(1920, 1080)
	var main: Node = load("res://scenes/main/demo_main.tscn").instantiate()
	var exported := {}
	for property in main.get_property_list():
		if property.usage & PROPERTY_USAGE_EDITOR and property.name != "script":
			exported[property.name] = main.get(property.name)
	main.set_script(load("res://tests/floor_loading_profile_main.gd"))
	for key in exported: main.set(key, exported[key])
	main.get_node("Player").species_data = load("res://config/species/chimchar.tres")
	main.get_node("Player/VisualController").profile = load("res://config/pokemon_chimchar.tres")
	main.force_animated_loading = true
	var rows: Array = []
	for index in range(4):
		TestDungeonFactory.rng.seed = 5492026 + index % 2
		var started := Time.get_ticks_usec()
		if index == 0: root.add_child(main)
		else: main._begin_floor_introduction(true)
		while main.player.transition_locked:
			assert(Time.get_ticks_usec() - started < 60000000, "floor load timed out")
			await process_frame
		var row := {"floor": main.floor_number, "total_ms": (Time.get_ticks_usec() - started) / 1000.0, "stages": main.stages.duplicate(true), "actor_timings": main.actor_timings.duplicate()}
		rows.append(row)
		print("TRANSITION_PROFILE: ", JSON.stringify(row))
	var file := FileAccess.open("res://.godot/floor_transitions_profile.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(rows, "\t"))
	main.free()
	print("PASS: four real floor transitions completed and released input")
	quit()
