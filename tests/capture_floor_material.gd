extends SceneTree
## Normal Forward+ A/B inspection at gameplay FOV/pitch and isolated GPU timings.
## Run with --disable-vsync; outputs and logs are local .godot artifacts.
func _initialize() -> void: call_deferred("run")
func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Use the normal renderer for floor captures and GPU timings.")
		quit(1)
		return
	root.size = Vector2i(1280,720)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 23.1285
	camera.position = Vector3(0,7.34536,10.4903)
	camera.rotation_degrees.x = -35
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees = Vector3(-48,-32,0)
	sun.light_color = Color(1,0.96,0.86)
	sun.light_energy = 1.05
	var env := WorldEnvironment.new()
	root.add_child(env)
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.12,0.13,0.15)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8,0.9,0.8)
	env.environment.ambient_light_energy = 0.38
	var material_source := StandardMaterial3D.new()
	material_source.albedo_color = ModularDungeonVisuals.FLOOR_COLOR
	var factory := TerrainVisibilityMaterial.new()
	var meshes: Array[MeshInstance3D] = []
	var source := ModularDungeonVisuals.FLOOR
	var arrays := source.surface_get_arrays(0)
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	print("FLOOR source bounds=",source.get_aabb()," vertices=",arrays[Mesh.ARRAY_VERTEX].size()," UV count=",uv.size()," texture=",source.surface_get_material(0).albedo_texture)
	for y in range(-5,6):
		for x in range(-6,7):
			var mesh := MeshInstance3D.new()
			mesh.mesh = source
			mesh.scale = Vector3.ONE*0.5
			mesh.rotation.y = float(posmod(x*17+y*11,4))*PI/2
			mesh.position = Vector3(x,0.1-ModularDungeonVisuals.FLOOR_TOP*.5,y)
			root.add_child(mesh)
			meshes.append(mesh)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	for enabled in [false,true,true,false]:
		var material: Material = factory.get_material(material_source,material_source,false,false,0.2,true) if enabled else material_source
		for mesh in meshes: mesh.material_override = material
		for frame in range(30): await process_frame
		var gpu: Array[float] = []
		var draws := 0
		for frame in range(120):
			await process_frame
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
			draws = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		gpu.sort()
		print("MATERIAL GPU enabled=",enabled," median_ms=",gpu[gpu.size()/2]," p95_ms=",gpu[113]," draw_calls=",draws)
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_png("res://.godot/floor-material-prototype-%s.png" % enabled)
	print("PASS: representative floor material drawn with original mesh and natural lighting")
	quit()
