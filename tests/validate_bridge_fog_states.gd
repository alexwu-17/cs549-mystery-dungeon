extends SceneTree
## Exercise lit/dark and fading bridge materials as the visibility origin moves.
class Fixture extends Node3D:
	var dungeon: DungeonData
	var dungeon_renderer: DungeonRenderer
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var data := DungeonData.new()
	for x in range(-6,7): data.set_tile(Vector2i(x,0),DungeonData.TileType.CORRIDOR,1)
	var renderer := DungeonRenderer.new()
	root.add_child(renderer)
	renderer.dungeon_data = data
	renderer.normal_material = StandardMaterial3D.new()
	renderer.dim_material = StandardMaterial3D.new()
	renderer.dim_material.albedo_color = Color(0.15,0.15,0.15)
	renderer.other_elevation_material = StandardMaterial3D.new()
	renderer.other_elevation_material.albedo_color = renderer.other_elevation_fog_color
	renderer.upper_corridor_broken_bridge_ratio = 0.5
	for x in range(-5,6): renderer.create_bridge_tile(Vector2i(x,0))
	assert(renderer.fog_visuals.size() > 11)
	var camera := Camera3D.new()
	camera.fov = 35
	camera.position = Vector3(0,9,10)
	camera.rotation_degrees.x = -35
	root.add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48,-32,0)
	var winter: DungeonLightingPreset = load("res://config/lighting/winter_hd2d.tres")
	sun.light_color = winter.sun_color
	sun.light_energy = winter.sun_energy
	root.add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = winter.ambient_color
	world.environment.ambient_light_energy = winter.ambient_energy
	root.add_child(world)
	var fixture := Fixture.new()
	fixture.dungeon = data
	fixture.dungeon_renderer = renderer
	root.add_child(fixture)
	var mist := GroundMist.new()
	fixture.add_child(mist)
	mist.build(fixture,Rect2i(-9,-5,18,10))
	mist.material.set_shader_parameter("preview_time",0.0)
	var bindings := 0
	for x in [-3,0,3,0,-3]:
		var tile := Vector2i(x,0)
		data.update_fog(tile)
		renderer.update_visibility_center(renderer.get_entity_world_position(tile))
		renderer.apply_fog(1)
		for fading in [true,false]:
			for visual in renderer.fog_visuals:
				visual["round_occluded"] = fading
				renderer.apply_occlusion_state(visual)
				renderer._apply_rounded_wall(visual)
				var expected_state := 0 if data.is_bright(visual.owner) else 1
				assert(visual.fog_state == expected_state)
				var source: StandardMaterial3D = visual.materials[0][expected_state]
				var actual: ShaderMaterial = visual.mesh.get_surface_override_material(0)
				assert(actual.get_shader_parameter("bright_color").is_equal_approx(TerrainVisibilityMaterial.linear_color(source.albedo_color)))
				assert(actual.get_shader_parameter("visibility_center") == Vector2(x,0))
				assert(actual.shader == (PixelEnvironmentMaterial.FADE if fading else PixelEnvironmentMaterial.LIGHT))
				assert(visual.mesh.transparency == 0.0)
				bindings += 1
			if DisplayServer.get_name() != "headless":
				for frame in range(8): await process_frame
	if DisplayServer.get_name() != "headless":
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png("res://.godot/bridge-fog-states.png")
	renderer.free()
	camera.free()
	sun.free()
	world.free()
	fixture.free()
	print("PASS: ",bindings," bridge fog/fade bindings across repeated moves")
	quit()
