extends SceneTree
## Focused floor-only binding, geometry and fog regression; no full game fixture.
const Snapshots = preload("res://tests/validate_terraces.gd")
func _initialize() -> void: call_deferred("validate")
func validate() -> void:
	var renderer := DungeonRenderer.new()
	root.add_child(renderer)
	TestDungeonFactory.rng.seed = 7
	var data := TestDungeonFactory.create_test_dungeon()
	data.update_fog(data.player_spawn)
	var snapshot := Snapshots.snapshot(data)
	var rng_state: int = TestDungeonFactory.rng.state
	var original_faces := ModularDungeonVisuals.FLOOR.get_faces()
	var original_uv: PackedVector2Array = ModularDungeonVisuals.FLOOR.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	assert(DungeonFloorMaterial.COLOR.get_width() == 512 and DungeonFloorMaterial.NORMAL.get_width() == 512)
	assert(DungeonFloorMaterial.COLOR.get_image().has_mipmaps())
	var lighting: DungeonLighting
	if DisplayServer.get_name() != "headless":
		root.size = Vector2i(1280,720)
		var camera := Camera3D.new()
		root.add_child(camera)
		camera.fov = 23.1285
		var target := Vector3(data.player_spawn.x,data.get_elevation(data.player_spawn)*DungeonData.ELEVATION_HEIGHT,data.player_spawn.y)
		camera.position = target + Vector3(0,7.34536,10.4903)
		camera.rotation_degrees.x = -35
		var sun := DirectionalLight3D.new()
		sun.name = "DirectionalLight3D"
		sun.shadow_enabled = true
		root.add_child(sun)
		var world := WorldEnvironment.new()
		world.name = "WorldEnvironment"
		world.environment = Environment.new()
		root.add_child(world)
		lighting = DungeonLighting.new()
		lighting.selected_preset = 3
		lighting.debug_switch_enabled = false
		root.add_child(lighting)
	for floor_value in [1,3]:
		renderer.floor_number = floor_value
		if lighting != null: lighting.set_winter(floor_value == 3)
		var baseline: Array = []
		for enabled in [false,true]:
			renderer.floor_stone_material_enabled = enabled
			var started := Time.get_ticks_usec()
			assert(renderer.render_dungeon(data))
			renderer.apply_fog()
			var signature: Array = []
			var floor_count := 0
			var bridge_count := 0
			for visual in renderer.fog_visuals:
				var mesh: MeshInstance3D = visual.mesh
				signature.append([visual.purpose,mesh.transform,hash(mesh.mesh.get_faces())])
				var is_floor: bool = visual.get("stone_floor",false)
				if is_floor:
					floor_count += 1
					assert(enabled and not visual.wall and visual.purpose == "floor")
					assert(not EnvironmentGeometryPlan.any_bridge_tile(data,visual.tiles[0]))
				if visual.purpose == EnvironmentGeometryPlan.BRIDGE_RAIL: bridge_count += 1
				for surface in range(mesh.mesh.get_surface_count()):
					var material := mesh.get_surface_override_material(surface)
					if material is ShaderMaterial:
						assert((material.get_shader_parameter("floor_stone") == true) == is_floor)
						if is_floor: assert(material.get_shader_parameter("floor_color_texture") == DungeonFloorMaterial.COLOR)
					elif is_floor: assert(false,"Floor missing its shader material")
			if not enabled: baseline = signature
			else: assert(signature == baseline and floor_count > 20)
			assert(bridge_count > 0)
			assert(snapshot == Snapshots.snapshot(data) and rng_state == TestDungeonFactory.rng.state)
			print("FLOOR floor=",floor_value," enabled=",enabled," build_ms=",(Time.get_ticks_usec()-started)/1000.0," floor_surfaces=",floor_count," visuals=",signature.size())
			if DisplayServer.get_name() != "headless":
				for frame in range(20): await process_frame
				RenderingServer.force_draw(false)
				assert(root.get_texture().get_image().save_png("res://.godot/floor-material-integrated-%d-%s.png" % [floor_value,enabled]) == OK)
	assert(original_faces == ModularDungeonVisuals.FLOOR.get_faces())
	assert(original_uv == ModularDungeonVisuals.FLOOR.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV])
	# Verify color, fog center and fading survive material opt-in.
	var bright := StandardMaterial3D.new()
	bright.albedo_color = ModularDungeonVisuals.FLOOR_COLOR
	var dark: StandardMaterial3D = bright.duplicate()
	dark.albedo_color *= Color(0.22,0.22,0.22)
	var factory := TerrainVisibilityMaterial.new()
	var mat := factory.get_material(bright,dark,true,true,0.2,true)
	assert(mat.shader == TerrainVisibilityMaterial.FADE)
	assert(mat.get_shader_parameter("bright_color") == TerrainVisibilityMaterial.linear_color(bright.albedo_color))
	assert(mat.get_shader_parameter("shadow_color") == TerrainVisibilityMaterial.linear_color(dark.albedo_color))
	factory.update_center(Vector3(4,2,3))
	assert(mat.get_shader_parameter("visibility_center") == Vector2(4,3))
	assert(is_equal_approx(mat.get_shader_parameter("wall_opacity"),0.2))
	if DisplayServer.get_name() != "headless":
		for visual in renderer.fog_visuals:
			if visual.get("stone_floor",false):
				visual.mesh.material_override = mat
				break
		for frame in range(3): await process_frame
		RenderingServer.force_draw(false)
	renderer.free()
	print("PASS: floor-only stone material, original mesh/UVs/transforms, summer/winter, untouched bridges/cliffs, source palette/fog/fade, gameplay snapshot/RNG")
	quit()
