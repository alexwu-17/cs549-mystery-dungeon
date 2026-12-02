extends SceneTree
## Run normally (Forward+) to compare on-demand/prepared stair transitions.
## Records a local sample, including the largest idle-preparation frame gap.

func _initialize() -> void: call_deferred("run")

func run() -> void:
	root.size = Vector2i(1920, 1080)
	var rows: Array = []
	for enabled in [false, true]:
		TestDungeonFactory.rng.seed = 5492026
		var main = load("res://scenes/main/main.tscn").instantiate()
		main.get_node("LightingPresets").selected_preset = 3
		main.regular_enemies_enabled = false
		main.force_animated_loading = true
		main.next_floor_preparation_enabled = enabled
		root.add_child(main)
		while main.player.transition_locked: await process_frame
		for destination in [2, 3]:
			var max_gap := 0.0
			var gaps: Array = []
			var preparation_started := Time.get_ticks_usec()
			if enabled:
				var last := Time.get_ticks_usec()
				var deadline := last + 30000000
				while not is_instance_valid(main.next_floor_preparation) or not main.next_floor_preparation.is_prepared:
					await process_frame
					var now := Time.get_ticks_usec()
					max_gap = maxf(max_gap, (now - last) / 1000.0)
					if (now - last) / 1000.0 > 35.0:
						var prep = main.next_floor_preparation
						gaps.append({"gap_ms": (now - last) / 1000.0, "after_ms": (now - preparation_started) / 1000.0, "stage": prep.budget.stage if is_instance_valid(prep) and prep.budget != null else "startup", "process_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0})
					last = now
					assert(now < deadline, "preparation did not complete")
			var started := Time.get_ticks_usec()
			main._begin_floor_introduction(true)
			while main.player.transition_locked: await process_frame
			var row := {"prepared": enabled, "floor": destination, "used_cache": main._used_prepared_floor, "total_ms": (Time.get_ticks_usec() - started) / 1000.0, "preparation_max_frame_gap_ms": max_gap, "preparation_elapsed_ms": (started - preparation_started) / 1000.0, "large_gaps": gaps, "cpu_memory_bytes": OS.get_static_memory_usage()}
			assert(main._used_prepared_floor == enabled)
			rows.append(row)
			print("PREPARED_TRANSITION_PROFILE: ", JSON.stringify(row))
			if enabled and destination == 3 and DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://.godot/prepared-floor-3.png")
		main.free()
		await process_frame
	FileAccess.open("res://.godot/prepared-floor-transitions.json", FileAccess.WRITE).store_string(JSON.stringify(rows, "\t"))
	print("PASS: prepared and ordinary floor transitions completed")
	quit()
