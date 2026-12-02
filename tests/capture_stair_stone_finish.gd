extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Run with normal rendering for stair finish inspection")
		quit(1)
		return
	root.size = Vector2i(1280,720)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	var camera := Camera3D.new()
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
	var lighting := DungeonLighting.new()
	lighting.selected_preset = 3
	lighting.debug_switch_enabled = false
	root.add_child(lighting)
	var factory := TerrainVisibilityMaterial.new()
	var beige := StandardMaterial3D.new()
	beige.albedo_color = ModularDungeonVisuals.FLOOR_COLOR
	var floors: Array[MeshInstance3D] = []
	for level in [0,1]:
		var floor_mesh := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(2,2)
		floor_mesh.mesh = plane
		floor_mesh.material_override = factory.get_material(beige,beige,false,false,0.2,true)
		root.add_child(floor_mesh)
		floors.append(floor_mesh)
	var stair := MeshInstance3D.new()
	root.add_child(stair)
	for direction: Vector2i in DungeonData.CARDINALS:
		stair.basis = Basis(Vector3.UP,-atan2(float(direction.y),float(direction.x)))
		stair.position.y = 0.1
		floors[0].position = Vector3(-direction.x,0.1,-direction.y)
		floors[1].position = Vector3(direction.x*4,3.1,direction.y*4)
		for enabled in [false,true]:
			stair.mesh = StairStoneVisuals.mesh(3) if enabled else ModularDungeonVisuals.ramp_mesh(3)
			for surface in range(stair.mesh.get_surface_count()):
				var source: StandardMaterial3D = stair.mesh.surface_get_material(surface)
				stair.set_surface_override_material(surface,factory.get_stair_material(source,source,false,false,0.2,surface == 0) if enabled else source)
			camera.position = Vector3(direction.x*1.5,1.5,direction.y*1.5)+Vector3(0,7.34536,10.4903)
			for frame in range(30): await process_frame
			var gpu: Array[float] = []
			var draws := 0
			for frame in range(90):
				await process_frame
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
				draws = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			gpu.sort()
			RenderingServer.force_draw(false)
			assert(root.get_texture().get_image().save_png("res://.godot/stair-finish-%s-%s.png" % [direction,enabled]) == OK)
			print("STAIR GPU direction=",direction," enabled=",enabled," median_ms=",gpu[45]," draws=",draws)
	lighting.set_winter(true)
	for frame in range(12): await process_frame
	RenderingServer.force_draw(false)
	assert(root.get_texture().get_image().save_png("res://.godot/stair-finish-winter.png") == OK)
	for surface in range(stair.mesh.get_surface_count()):
		var source: StandardMaterial3D = stair.mesh.surface_get_material(surface)
		stair.set_surface_override_material(surface,factory.get_stair_material(source,source,true,true,0.2,surface == 0))
	for frame in range(4): await process_frame
	RenderingServer.force_draw(false)
	print("PASS: four stair orientations, winter lighting and fading shader captures")
	quit()
