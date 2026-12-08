extends SceneTree


func _initialize() -> void:
	call_deferred("validate")


func validate() -> void:
	var entry = load("res://scenes/ui/demo_start.tscn").instantiate()
	root.add_child(entry)
	entry.show_credits()
	var credits = entry.credits
	credits.set_process(false)
	assert(credits.get_node("Content/Text") is RichTextLabel)
	assert(credits.get_node("Content/Text").bbcode_enabled)
	assert(credits.get_node("Content/Text").fit_content)
	assert(not credits.get_node("Content/Text").scroll_active)
	assert(not entry.menu.visible and not entry.get_node("MenuMusic").playing)
	assert(not credits.get_node("Content").visible)
	assert(not credits.get_node("Music").playing)
	assert(is_zero_approx(credits.black_lead_in))
	assert(is_equal_approx(credits.music_fade_in, 0.5))
	assert(credits.duration > 1.0)
	assert(not credits.get_node("Music").stream.loop)
	assert(is_equal_approx(credits.get_node("Timeline").get_animation("sequence").length, credits.duration))
	var timeline: AnimationPlayer = credits.get_node("Timeline")
	var sequence: Animation = timeline.get_animation("sequence")
	assert(timeline.callback_mode_process == AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL)
	# Seek must sample the image at that time, including when the audio clock
	# makes a small backward correction near a slide boundary.
	var boundary: float = sequence.track_get_key_time(0, 1)
	for song_time in [boundary + 0.01, boundary - 0.01, boundary - 0.005, boundary + 0.01]:
		timeline.play("sequence")
		timeline.seek(song_time, true)
		var expected_index: int = 0 if song_time < boundary else 1
		assert(credits.get_node("Content/BackgroundImages").texture == sequence.track_get_key_value(0, expected_index))
	# A rendered frame must not advance past the audio-selected slide itself.
	timeline.seek(boundary - 0.005, true)
	await process_frame
	await process_frame
	assert(credits.get_node("Content/BackgroundImages").texture == sequence.track_get_key_value(0, 0))
	assert(sequence.track_get_key_count(0) == 24) # 23 slides and a blank ending.
	credits.size = Vector2(1920, 1080)
	var phase_boundaries := [12, 16, 20, 23]
	var pokemon_distance: float = -1.0
	for phase in range(3):
		var start: float = sequence.track_get_key_time(0, 21 if phase == 2 else phase_boundaries[phase])
		var end: float = sequence.track_get_key_time(0, phase_boundaries[phase + 1])
		credits._update_pokemon_parade(start - 0.01)
		for walker in credits.pokemon_groups[phase]:
			assert(not walker.visible)
		credits._update_pokemon_parade(start + (4.0 if phase == 2 else 8.0))
		var positions: Array[float] = []
		for walker in credits.pokemon_groups[phase]:
			assert(walker.visible)
			assert(is_equal_approx(walker.position.y, 133.0))
			assert(walker.clip.rows[2].size() > 1)
			positions.append(walker.position.x)
		credits._update_pokemon_parade(start + (5.0 if phase == 2 else 9.0))
		for index in range(positions.size()):
			var delta_x: float = credits.pokemon_groups[phase][index].position.x - positions[index]
			if pokemon_distance < 0.0:
				pokemon_distance = delta_x
			assert(is_equal_approx(delta_x, pokemon_distance))
		credits._update_pokemon_parade(end - 0.01)
		for walker in credits.pokemon_groups[phase]:
			assert(walker.visible if phase == 2 else not walker.visible)
	assert(credits.pokemon_groups[1][0].species_name == "Spiritomb")
	assert(credits.pokemon_groups[1][5].species_name == "Drapion")
	assert(credits.pokemon_groups[2][0].species_name == "Turtwig")
	assert(credits.pokemon_groups[2][1].species_name == "Piplup")
	assert(credits.pokemon_groups[2][2].species_name == "Chimchar")
	credits._update_pokemon_parade(sequence.track_get_key_time(0, 16) + 8.0)
	assert(is_equal_approx(credits.pokemon_groups[1][5].display_height, credits.pokemon_groups[1][0].display_height))
	credits._update_pokemon_parade(115.0)
	for walker in credits.pokemon_groups[2]:
		assert(walker.direction_row == 0 and walker.action == "Idle")
	var pose_cue: float = credits.duration - credits.visual_delay - 5.0
	credits._update_pokemon_parade(pose_cue - 0.001)
	for walker in credits.pokemon_groups[2]:
		assert(walker.action == "Idle")
	credits._update_pokemon_parade(pose_cue)
	for walker in credits.pokemon_groups[2]:
		assert(walker.action == "Pose" and walker.frame_index == 0)
	var stopped_positions: Array[Vector2] = []
	for walker in credits.pokemon_groups[2]:
		stopped_positions.append(walker.position)
	credits._update_pokemon_parade(119.0)
	for index in range(3):
		assert(credits.pokemon_groups[2][index].position.is_equal_approx(stopped_positions[index]))
		assert(credits.pokemon_groups[2][index].direction_row == 0)
		assert(credits.pokemon_groups[2][index].action == "Pose")
		assert(credits.pokemon_groups[2][index].clips.has("Pose"))
	# Pixel scale ratios match the actual gameplay profiles, not silhouette height.
	var reference_units: float = -1.0
	for group in credits.pokemon_groups:
		for walker in group:
			var units: float = 1.0 / walker.reference_height / walker.profile.pixel_size
			if reference_units < 0.0:
				reference_units = units
			assert(is_equal_approx(units, reference_units))
	assert(is_equal_approx(stopped_positions[1].x, 960.0))
	assert(credits.legacy_walkers[2].source.end.y == 1041.0)

	assert(credits.legacy_walkers.size() == 3)
	credits._update_parade(0.5)
	assert(credits.legacy_walkers[0].visible and not credits.legacy_walkers[1].visible)
	credits._update_parade(5.0)
	assert(credits.legacy_walkers[2].scale == credits.legacy_walkers[0].scale * 2.0)
	var first_positions: Array[float] = []
	for walker in credits.legacy_walkers:
		first_positions.append(walker.position.x)
	credits._update_parade(6.0)
	var first_distance: float = credits.legacy_walkers[0].position.x - first_positions[0]
	for index in range(3):
		assert(is_equal_approx(credits.legacy_walkers[index].position.x - first_positions[index], first_distance))
	assert(credits.legacy_walkers[0].position.x > credits.legacy_walkers[1].position.x)
	assert(credits.legacy_walkers[1].position.x > credits.legacy_walkers[2].position.x)
	for walker in credits.legacy_walkers:
		assert(walker.visible and walker.source.size.y > 0.0)
	credits._update_parade(sequence.track_get_key_time(0, 4) + 0.1)
	assert(credits.legacy_walkers[2].visible)
	credits._update_parade(sequence.track_get_key_time(0, 3) - 0.1)
	var second_start: float = sequence.track_get_key_time(0, 5)
	assert(credits.second_walkers.size() == 3)
	for walker in credits.second_walkers:
		assert(not walker.visible)
	credits._update_parade(second_start + 5.0)
	var second_positions: Array[float] = []
	for walker in credits.second_walkers:
		second_positions.append(walker.position.x)
	credits._update_parade(second_start + 6.0)
	var second_distance: float = credits.second_walkers[0].position.x - second_positions[0]
	assert(is_equal_approx(second_distance, first_distance))
	for index in range(3):
		assert(is_equal_approx(credits.second_walkers[index].position.x - second_positions[index], second_distance))
	for walker in credits.second_walkers:
		assert(walker.visible and walker.source.size.y > 0.0)
	assert(credits.second_walkers[0].position.x > credits.second_walkers[1].position.x)
	assert(credits.second_walkers[1].position.x > credits.second_walkers[2].position.x)
	assert(credits.second_walkers[2].scale == credits.second_walkers[0].scale * 2.0)
	assert(credits.second_walkers[2].scale == credits.second_walkers[1].scale * 2.0)
	# Both groups finish after the same elapsed crossing duration.
	var first_finish: float = lerpf(sequence.track_get_key_time(0, 4), sequence.track_get_key_time(0, 5), 0.5)
	credits._update_parade(first_finish)
	for walker in credits.legacy_walkers:
		assert(not walker.visible)
	for walker in credits.second_walkers:
		assert(not walker.visible)
	credits._update_parade(second_start + first_finish)
	for walker in credits.second_walkers:
		assert(not walker.visible)
	credits._update_slides(1.0)
	var first: TextureRect = credits.slide_views[0]
	assert(first.visible and first.size.x <= 1920.0 * 0.30 + 0.001 and first.size.y <= 1080.0 * 0.42 + 0.001)
	# Every slide stays out of the middle third throughout its glide and fades.
	for index in range(23):
		var slide_start: float = sequence.track_get_key_time(0, index)
		var slide_end: float = sequence.track_get_key_time(0, index + 1)
		for fraction in [0.01, 0.5, 0.99]:
			credits._update_slides(lerpf(slide_start, slide_end, fraction))
			for view in credits.slide_views:
				if view.visible:
					assert(view.position.x + view.size.x <= 640.01 or view.position.x >= 1279.99)
	credits._update_slides(1.0)
	var first_position: Vector2 = first.position
	credits._update_slides(2.0)
	assert(first.position.x > first_position.x)
	credits._update_slides(boundary + 0.3)
	assert(credits.slide_views[0].visible and credits.slide_views[1].visible)
	assert(credits.slide_views[0].modulate.a < 1.0 and credits.slide_views[1].modulate.a < 1.0)
	var second_position: Vector2 = credits.slide_views[1].position
	credits._update_slides(boundary + 1.0)
	assert(credits.slide_views[1].position.x < second_position.x)
	assert(not is_equal_approx(first_position.y, second_position.y))
	credits._update_slides(credits.duration - 9.99)
	assert(not credits.slide_views[0].visible and not credits.slide_views[1].visible)
	timeline.play("sequence")
	for index in range(23):
		timeline.seek(sequence.track_get_key_time(0, index) + 0.001, true)
		assert(credits.get_node("Content/BackgroundImages").texture == sequence.track_get_key_value(0, index))
	assert(sequence.track_get_key_value(0, 6).resource_path.ends_with("blender_assets_1.png"))
	assert(sequence.track_get_key_value(0, 7).resource_path.ends_with("blender_assets_2.png"))
	assert(sequence.track_get_key_value(0, 8).resource_path.ends_with("integrating_3d_assets.png"))
	timeline.seek(credits.duration - 10.0 + 0.001, true)
	assert(credits.get_node("Content/BackgroundImages").texture == null)
	timeline.stop()
	credits._process(0.0)
	assert(credits.started and credits.get_node("Music").playing)
	assert(not credits.get_node("Content").visible)
	assert(credits.get_node("Music").volume_db < -60.0)
	credits._update_visuals(0.99)
	assert(not credits.get_node("Content").visible)
	assert(credits.get_node("Music").playing)
	credits._update_visuals(2.0)
	assert(credits.get_node("Content").visible)
	assert(credits.slide_views[0].visible)
	assert(credits.slide_views[0].texture.resource_path.ends_with("mockup_image.png"))
	credits._update_visuals(credits.duration - 8.99)
	assert(not credits.slide_views[0].visible and not credits.slide_views[1].visible)
	assert(not credits.get_node("Content/Text").visible)
	assert(credits.get_node("ThankYou").visible)
	assert(not "Thank You for Playing!" in credits.get_node("Content/Text").text)
	credits._update_visuals(credits.duration - 9.1)
	assert(credits.get_node("Content/Text").visible and not credits.get_node("ThankYou").visible)
	credits._update_visuals(credits.duration - 8.75)
	assert(is_equal_approx(credits.get_node("ThankYou").modulate.a, 0.5))
	credits._update_visuals(credits.duration - 8.5)
	assert(is_equal_approx(credits.get_node("ThankYou").modulate.a, 1.0))
	print("Credits soundtrack duration: %.3f seconds (1-second black opening with music)" % credits.duration)
	# Real audio playback, accelerated to exercise its natural completion signal.
	credits.get_node("Music").seek(credits.duration - 0.15)
	var deadline: int = Time.get_ticks_msec() + 5000
	while not credits.ending and Time.get_ticks_msec() < deadline:
		await process_frame
	assert(credits.ending and not credits.completed)
	credits._advance_outro(0.25)
	assert(is_equal_approx(credits.get_node("FadeToBlack").color.a, 0.5))
	credits._advance_outro(0.25)
	assert(is_equal_approx(credits.get_node("FadeToBlack").color.a, 1.0))
	credits._advance_outro(0.99)
	assert(not credits.completed and entry.credits != null)
	credits._advance_outro(0.011)
	assert(entry.credits == null)
	assert(entry.menu.visible and entry.get_node("MenuMusic").playing)
	# Escape also works during the initial blackout, and another entry starts fresh.
	entry.show_credits()
	var cancel := InputEventAction.new()
	cancel.action = &"ui_cancel"
	cancel.pressed = true
	entry.credits._unhandled_input(cancel)
	assert(entry.credits == null and entry.menu.visible)
	entry.free()
	await process_frame
	print("PASS: Credits blackout, fade start, soundtrack duration, natural completion, cancellation and menu restoration")
	quit()
