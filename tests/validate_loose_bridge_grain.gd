extends SceneTree
## Only Material.019 on BRIDGE_BROKEN may receive the fallen-rail grain override.
func _initialize() -> void: call_deferred("validate")
func frame_image() -> Image:
	for frame in range(8): await process_frame
	RenderingServer.force_draw(false)
	return root.get_texture().get_image()
func validate() -> void:
	var index := ModularDungeonVisuals.bridge_loose_plank_surface()
	assert(index >= 0 and index != ModularDungeonVisuals.bridge_deck_surface(ModularDungeonVisuals.BRIDGE_BROKEN))
	var axis := ModularDungeonVisuals.bridge_loose_plank_axis()
	assert(is_equal_approx(axis.length(),1.0) and axis.y == 0 and absf(axis.z) > 0.9)
	var data := DungeonData.new()
	for z in range(-2,3): data.set_tile(Vector2i(0,z),DungeonData.TileType.CORRIDOR,1)
	var renderer := DungeonRenderer.new()
	renderer.dungeon_data = data
	renderer.normal_material = StandardMaterial3D.new()
	renderer.dim_material = StandardMaterial3D.new()
	renderer.other_elevation_material = StandardMaterial3D.new()
	root.add_child(renderer)
	for z in [-1,0,1]:
		renderer.upper_corridor_broken_bridge_ratio = 1.0 if z == 0 else 0.0
		renderer.create_bridge_tile(Vector2i(0,z))
	var loose: Dictionary = {}
	var before_faces: Array = []
	for visual in renderer.fog_visuals:
		before_faces.append(visual.mesh.mesh.get_faces())
		if visual.has("bridge_grain_axis"):
			assert(loose.is_empty())
			loose = visual
		visual.fog_state = 0
		visual["round_light"] = false
		renderer._apply_rounded_wall(visual)
	assert(not loose.is_empty() and loose.bridge_grain_axis == axis)
	for visual in renderer.fog_visuals:
		var material: ShaderMaterial = visual.mesh.get_surface_override_material(0)
		var actual: Variant = material.get_shader_parameter("pixel_local_grain_axis")
		if visual == loose: assert(actual == axis)
		else: assert(actual == null or actual == Vector3.RIGHT)
	# The same one-piece override survives the player-visibility fade variant.
	loose["round_occluded"] = true
	renderer._apply_rounded_wall(loose)
	assert(loose.mesh.get_surface_override_material(0).shader == PixelEnvironmentMaterial.FADE)
	assert(loose.mesh.get_surface_override_material(0).get_shader_parameter("pixel_local_grain_axis") == axis)
	loose["round_occluded"] = false
	if DisplayServer.get_name() != "headless":
		root.size = Vector2i(960,640)
		var camera := Camera3D.new()
		camera.fov = 23.1285
		camera.rotation_degrees.x = -35
		camera.position = Vector3(0,7.34536,10.4903)+Vector3(0,3.3,0)
		root.add_child(camera)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-48,-32,0)
		root.add_child(sun)
		var world := WorldEnvironment.new()
		world.environment = Environment.new()
		world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		world.environment.ambient_light_color = Color.WHITE
		world.environment.ambient_light_energy = 0.38
		root.add_child(world)
		for angle in [0.0,PI/2.0,PI]:
			renderer.rotation.y = angle
			var baseline: Image
			for enabled in [false,true]:
				loose.bridge_grain_axis = axis if enabled else Vector3.RIGHT
				renderer._apply_rounded_wall(loose)
				var picture := await frame_image()
				assert(picture.save_png("res://.godot/loose-bridge-grain-%s-%s.png" % [angle,enabled]) == OK)
				if not enabled:
					baseline = picture
					continue
				# Pixel changes must stay within the fallen piece's projected bounds.
				var bounds: AABB = loose.mesh.mesh.get_aabb()
				var rect := Rect2()
				for corner in range(8):
					var point: Vector3 = bounds.position+Vector3(bounds.size.x if corner&1 else 0.0,bounds.size.y if corner&2 else 0.0,bounds.size.z if corner&4 else 0.0)
					var screen := camera.unproject_position(loose.mesh.global_transform*point)
					rect = Rect2(screen,Vector2.ZERO) if corner == 0 else rect.expand(screen)
				rect = rect.grow(3)
				var changed := 0
				var outside := 0
				for y in range(picture.get_height()):
					for x in range(picture.get_width()):
						if picture.get_pixel(x,y) == baseline.get_pixel(x,y): continue
						changed += 1
						if not rect.has_point(Vector2(x,y)): outside += 1
				assert(changed > 5 and outside == 0,"Grain change escaped the loose rail fragment")
				print("LOOSE GRAIN angle=",angle," changed_pixels=",changed," outside_fragment=",outside)
	for visual_index in range(renderer.fog_visuals.size()):
		assert(before_faces[visual_index] == renderer.fog_visuals[visual_index].mesh.mesh.get_faces())
	renderer.free()
	print("PASS: fallen-rail grain follows its long axis, only one component marked, unchanged other pieces/geometry, rotation/flip and fading")
	quit()
