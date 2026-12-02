extends SceneTree
## Focused arena material scope and bridge fog-state regression.
class Fixture extends Node3D:
	var dungeon: DungeonData
	var dungeon_renderer: DungeonRenderer
	var presentation_camera: Camera3D
	var game_mode := GameModeConfig.Mode.DEMO
	var floor_number: int = 6
	var use_elevation_test: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var camera := Camera3D.new()
	camera.position = Vector3(13,13,28)
	camera.rotation_degrees.x = -35
	camera.fov = 23.1285
	root.add_child(camera)
	var light := DirectionalLight3D.new()
	light.name = "DirectionalLight3D"
	light.shadow_enabled = true
	light.rotation_degrees = Vector3(-48,-32,0)
	root.add_child(light)
	var environment := WorldEnvironment.new()
	environment.name = "WorldEnvironment"
	environment.environment = Environment.new()
	root.add_child(environment)
	var lighting := DungeonLighting.new()
	lighting.selected_preset = 3
	root.add_child(lighting)
	var renderer := DungeonRenderer.new()
	root.add_child(renderer)
	for floor_index in [5,6]:
		renderer.floor_number = floor_index
		var data := DemoArenaFactory.create_arena() if floor_index == 5 else FinalFloorFactory.create_floor()
		assert(renderer.render_dungeon(data,true))
		data.update_fog(data.player_spawn)
		camera.position = renderer.get_entity_world_position(data.player_spawn)+Vector3(0,8.04536,10.4903)
		renderer.apply_fog()
		var surrounds := 0
		var authored_fill := 0
		var floors := 0
		for visual in renderer.fog_visuals:
			if floor_index == 5 and (visual.wall or visual.get("filler",false)):
				for states: Array in visual.materials:
					for source: StandardMaterial3D in states:
						assert(source.albedo_texture == CaveStoneMaterial.detail())
						assert(source.uv1_world_triplanar and source.normal_enabled)
						assert(source.uv1_scale == Vector3.ONE * 0.6)
				surrounds += 1
				if visual.get("filler",false):
					assert(visual.mesh.mesh.get_faces().size() == ModularDungeonVisuals.FLOOR.get_faces().size()+36,"Every outer tile must include the actual Blender relief")
					for states: Array in visual.materials:
						for source: StandardMaterial3D in states:
							assert(source.albedo_color == ModularDungeonVisuals.WALL_COLOR,"Outer caps must match Floor 6's stone palette")
					authored_fill += 1
			if not visual.wall and not visual.get("filler",false) and visual.get("purpose","") == "floor":
				assert(visual.get("stone_floor",false) == (floor_index == 5))
				floors += 1
		assert(floors > 0 and (floor_index != 5 or surrounds > 0))
		assert(floor_index != 5 or authored_fill > 100)
		if DisplayServer.get_name() != "headless":
			for frame in range(10): await process_frame
			RenderingServer.force_draw(false)
			root.get_texture().get_image().save_png("res://.godot/arena-material-%d.png" % floor_index)
		print("Arena ",floor_index,": ",floors," floors, ",surrounds," stone surround visuals")
	# The purple reveal restores the historical cave-stone maps, while keeping
	# the new beige limestone floor shader disabled.
	var fixture := Fixture.new()
	fixture.dungeon = FinalFloorFactory.create_spiritomb_arena()
	fixture.dungeon_renderer = renderer
	assert(renderer.render_dungeon(fixture.dungeon,true))
	fixture.presentation_camera = Camera3D.new()
	fixture.add_child(fixture.presentation_camera)
	var world := WorldEnvironment.new()
	world.name = "WorldEnvironment"
	world.environment = Environment.new()
	fixture.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.name = "DirectionalLight3D"
	fixture.add_child(sun)
	var atmosphere := SunlightAtmosphere.new()
	atmosphere.name = "SunlightAtmosphere"
	fixture.add_child(atmosphere)
	atmosphere.main = fixture
	atmosphere.mesh_effect = MeshInstance3D.new()
	atmosphere.mist = FogVolume.new()
	atmosphere.receiver_tile = FinalFloorFactory.SPIRITOMB_CENTER
	atmosphere.placement_safe = true
	atmosphere._room_id = 0
	fixture.dungeon.bright_tiles[atmosphere.receiver_tile] = true
	atmosphere._update_visible()
	assert(not atmosphere.mesh_effect.visible)
	fixture.floor_number = 5
	atmosphere._update_visible()
	assert(atmosphere.mesh_effect.visible) # Other boss floor retains shafts.
	var surround := FinalCorridorEnvironment.new()
	var style := SpiritombRoomStyle.new()
	style.apply(fixture,surround)
	fixture.dungeon.update_fog(fixture.dungeon.player_spawn)
	renderer.apply_fog()
	for visual in renderer.fog_visuals:
		if visual.wall or visual.get("filler",false): continue
		assert(not visual.get("stone_floor",false))
		for states: Array in visual.materials:
			for material: StandardMaterial3D in states:
				assert(material.albedo_texture == CaveStoneMaterial.detail())
				assert(material.normal_enabled and material.normal_texture == CaveStoneMaterial.normal_texture)
				assert(material.roughness_texture == CaveStoneMaterial.roughness_texture)
				assert(material.uv1_world_triplanar and material.uv1_scale == Vector3.ONE*0.6)
				assert(is_equal_approx(material.normal_scale,0.3))
				assert(is_equal_approx(material.roughness,0.92))
	if DisplayServer.get_name() != "headless":
		camera.environment = fixture.presentation_camera.environment
		camera.position = Vector3(13,0.8,10)+Vector3(0,7.34536,10.4903)*1.5
		light.hide()
		for frame in range(10): await process_frame
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png("res://.godot/spiritomb-restored-stone.png")
	style.free()
	surround.free()
	atmosphere.mesh_effect.free()
	atmosphere.mist.free()
	fixture.free()
	renderer.free()
	camera.free()
	light.free()
	lighting.free()
	environment.free()
	print("PASS: arena materials and final boss shaft scope")
	quit()
