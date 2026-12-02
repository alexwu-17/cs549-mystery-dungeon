extends SceneTree
## Focused material-only rollback, placement, seasons and approved-floor regression.
const Snapshots = preload("res://tests/validate_terraces.gd")
func _initialize() -> void: call_deferred("validate")
func is_pixel(material: Material) -> bool:
	return material is ShaderMaterial and material.shader in [PixelEnvironmentMaterial.GENERIC,PixelEnvironmentMaterial.LIGHT,PixelEnvironmentMaterial.FADE,PixelEnvironmentMaterial.WINTER_BARK,PixelEnvironmentMaterial.OOB_STONE]
func material_signature(material: Material) -> Array:
	if material is StandardMaterial3D: return ["standard",material.albedo_color,material.albedo_texture,material.vertex_color_use_as_albedo]
	if material is ShaderMaterial:
		var values: Array = [material.shader.resource_path]
		for uniform in material.shader.get_shader_uniform_list():
			values.append([uniform.name,material.get_shader_parameter(uniform.name)])
		return values
	return []
func validate() -> void:
	var renderer := DungeonRenderer.new()
	root.add_child(renderer)
	TestDungeonFactory.rng.seed = 7
	var data := TestDungeonFactory.create_test_dungeon()
	data.update_fog(data.player_spawn)
	var snapshot := Snapshots.snapshot(data)
	var state: int = TestDungeonFactory.rng.state
	var camera: Camera3D
	var lighting: DungeonLighting
	if DisplayServer.get_name() != "headless":
		root.size = Vector2i(1280,720)
		RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
		camera = Camera3D.new()
		camera.fov = 23.1285
		camera.rotation_degrees.x = -35
		root.add_child(camera)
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
		var geometry: Array = []
		var placements: Array = []
		var original_materials: Array = []
		var floor_materials: Array = []
		for pass_index in range(3):
			var enabled := pass_index == 1
			renderer.pixel_environment_enabled = enabled
			var started := Time.get_ticks_usec()
			assert(renderer.render_dungeon(data))
			renderer.apply_fog()
			var actual_geometry: Array = []
			var actual_placements: Array = []
			var actual_materials: Array = []
			var actual_floors: Array = []
			var pixel_count := 0
			var bridge_count := 0
			var cliff_count := 0
			for visual in renderer.fog_visuals:
				var mesh: MeshInstance3D = visual.mesh
				actual_geometry.append([visual.purpose,mesh.transform,hash(mesh.mesh.get_faces())])
				for surface in range(mesh.mesh.get_surface_count()):
					var material := mesh.get_surface_override_material(surface)
					actual_materials.append(material_signature(material))
					if visual.get("stone_floor",false):
						assert(material.shader == TerrainVisibilityMaterial.LIGHT or material.shader == TerrainVisibilityMaterial.FADE)
						assert(material.get_shader_parameter("floor_color_texture") == DungeonFloorMaterial.COLOR)
						actual_floors.append(material_signature(material))
					if is_pixel(material):
						assert(enabled and not visual.get("stone_floor",false))
						pixel_count += 1
						if material.get_shader_parameter("asset_kind") == 4:
							bridge_count += 1
							var source: StandardMaterial3D = visual.materials[surface][visual.fog_state]
							assert(material.get_shader_parameter("use_vertex_tint") == source.vertex_color_use_as_albedo)
						else: cliff_count += 1
			var scenery := renderer.out_of_bounds_scenery
			for child in scenery.get_children():
				if child is OutOfBoundsFoliage:
					actual_placements.append([child.counts.duplicate(),hash(child.placements),hash(child.cliff_placements),hash(child.ponds),hash(child.streams)])
					for model: Mesh in child._meshes.values():
						for surface in range(model.get_surface_count()):
							var material := model.surface_get_material(surface)
							actual_materials.append(material_signature(material))
							if is_pixel(material):
								assert(enabled)
								pixel_count += 1
				if child is OutOfBoundsStones:
					actual_placements.append([child.counts.duplicate(),hash(child.placements)])
					for bucket in child.get_children():
						assert(is_pixel(bucket.material_override) == enabled)
						if enabled:
							assert(bucket.material_override.get_shader_parameter("macro_noise") == scenery.material.get_shader_parameter("macro_noise"))
							assert(bucket.material_override.get_shader_parameter("snow_amount") == scenery.material.get_shader_parameter("snow_amount"))
			if pass_index == 0:
				geometry = actual_geometry
				placements = actual_placements
				original_materials = actual_materials
				floor_materials = actual_floors
			else:
				assert(geometry == actual_geometry and placements == actual_placements)
				assert(floor_materials == actual_floors)
				if not enabled: assert(original_materials == actual_materials)
			if enabled: assert(pixel_count > 20 and bridge_count > 0 and cliff_count > 0)
			assert(snapshot == Snapshots.snapshot(data) and state == TestDungeonFactory.rng.state)
			print("PIXEL CHECK floor=",floor_value," enabled=",enabled," pixel_materials=",pixel_count," build_ms=",(Time.get_ticks_usec()-started)/1000.0)
			if camera != null and pass_index < 2:
				# Actual camera scale/pitch, with full-lit inspection state for objects.
				for visual in renderer.fog_visuals:
					visual.fog_state = 0
					visual["round_light"] = false
					renderer._apply_rounded_wall(visual)
				var targets: Dictionary = {}
				for visual in renderer.fog_visuals:
					if not visual.get("plan_id", "").is_empty() and not targets.has("cliff"):
						targets.cliff = visual.mesh.position
					if EnvironmentGeometryPlan.any_bridge_tile(data,visual.tiles[0]) and not targets.has("bridge"):
						targets.bridge = renderer.grid_to_world(visual.tiles[0],1)
				for child in scenery.get_children():
					if child is OutOfBoundsFoliage:
						for placement in child.placements:
							if placement[0] in ["trees","dead_trees"]:
								targets.tree = placement[2].origin+Vector3(0,1,0)
								break
				for label: String in targets:
					camera.position = targets[label]+Vector3(0,7.34536,10.4903)
					for frame in range(30): await process_frame
					var gpu: Array[float] = []
					var draws := 0
					for frame in range(120):
						await process_frame
						gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
						draws = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
					gpu.sort()
					print("PIXEL SCENE GPU floor=",floor_value," view=",label," enabled=",enabled," median_ms=",gpu[60]," p95_ms=",gpu[113]," draws=",draws)
					RenderingServer.force_draw(false)
					assert(root.get_texture().get_image().save_png("res://.godot/pixel-integrated-%d-%s-%s.png" % [floor_value,label,enabled]) == OK)
	# Draw the actual fading variant for both rock and wood on the GPU too.
	if camera != null:
		renderer.pixel_environment_enabled = true
		for visual in renderer.fog_visuals:
			if not visual.get("plan_id", "").is_empty() or visual.purpose == EnvironmentGeometryPlan.BRIDGE_RAIL:
				visual["round_occluded"] = true
				renderer._apply_rounded_wall(visual)
		for frame in range(4): await process_frame
		RenderingServer.force_draw(false)
	renderer.free()
	print("PASS: pixel environment off/on/off rollback, original geometry/placements/RNG/floors, seasonal materials and bridge vertex colors")
	quit()
