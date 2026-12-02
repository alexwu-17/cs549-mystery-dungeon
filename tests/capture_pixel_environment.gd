extends SceneTree
## Representative geometry at the production camera FOV/pitch/distance.
func _initialize() -> void: call_deferred("run")
func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Run without --headless to inspect material pixels and GPU timing")
		quit(1)
		return
	root.size = Vector2i(1280,720)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 23.1285
	camera.position = Vector3(0,7.34536,10.4903)+Vector3(0,0.8,0)
	camera.rotation_degrees.x = -35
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
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	var factory := TerrainVisibilityMaterial.new()
	# Approved floor material as a neutral inspection ground (fixture only).
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(12,12)
	ground.mesh = plane
	var beige := StandardMaterial3D.new()
	beige.albedo_color = ModularDungeonVisuals.FLOOR_COLOR
	ground.material_override = factory.get_material(beige,beige,false,false,0.2,true)
	root.add_child(ground)
	for label in ["tree","stone","bridge"]:
		var item := MeshInstance3D.new()
		var file := "CommonTree_1" if label == "tree" else "Rock_Moss_3"
		var source: Mesh = load(OutOfBoundsFoliage.DIR % file) if label != "bridge" else BridgePlanks.deck(7,7,0.2,0.1)
		item.mesh = source
		var height := 2.5 if label == "tree" else 1.1
		item.scale = Vector3.ONE*(height/source.get_aabb().size.y) if label != "bridge" else Vector3.ONE*0.5
		item.position.y = -source.get_aabb().position.y*item.scale.y+0.01
		root.add_child(item)
		var baseline: Array[Material] = []
		var styled: Array[Material] = []
		for surface in range(source.get_surface_count()):
			var authored: StandardMaterial3D = source.surface_get_material(surface)
			var original := StandardMaterial3D.new()
			original.vertex_color_use_as_albedo = true
			original.roughness = 0.9
			var base := authored.albedo_color.linear_to_srgb() if label != "bridge" else Color(0.212231,0.124772,0.082283).linear_to_srgb()
			original.albedo_color = base
			baseline.append(original)
			var kind := PixelEnvironmentMaterial.foliage_kind(file,authored.resource_name) if label != "bridge" else 4
			styled.append(PixelEnvironmentMaterial.create(base,kind,true,source.get_aabb().get_center()) if kind > 0 else original)
		var arrays := source.surface_get_arrays(0)
		print("ASSET ",label," surfaces=",source.get_surface_count()," UV=",arrays[Mesh.ARRAY_TEX_UV] != null," vertices=",arrays[Mesh.ARRAY_VERTEX].size())
		for enabled in [false,true,true,false]:
			var materials := styled if enabled else baseline
			for surface in range(materials.size()): item.set_surface_override_material(surface,materials[surface])
			for frame in range(30): await process_frame
			var gpu: Array[float] = []
			var draws := 0
			for frame in range(120):
				await process_frame
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
				draws = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			gpu.sort()
			print("PIXEL GPU ",label," enabled=",enabled," median_ms=",gpu[60]," p95_ms=",gpu[113]," draws=",draws)
			RenderingServer.force_draw(false)
			assert(root.get_texture().get_image().save_png("res://.godot/pixel-poc-%s-%s.png" % [label,enabled]) == OK)
		item.free()
	print("PASS: representative tree/stone/bridge pixel material captures")
	quit()
