extends SceneTree
const Snapshots = preload("res://tests/validate_terraces.gd")
func _initialize() -> void: call_deferred("validate")
func top(faces: PackedVector3Array, x: float, z: float) -> float:
	var result := -INF
	for i in range(0,faces.size(),3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(x,5,z),Vector3.DOWN,faces[i],faces[i+1],faces[i+2])
		if hit != null: result = maxf(result,hit.y)
	return result
func validate() -> void:
	for count in [1,3]:
		var original := ModularDungeonVisuals.ramp_mesh(count)
		var before := original.get_faces()
		var started := Time.get_ticks_usec()
		var result := StairStoneVisuals.mesh(count)
		print("STAIR BUILD count=",count," ms=",(Time.get_ticks_usec()-started)/1000.0," triangles=",result.get_faces().size()/3," original=",before.size()/3)
		assert(result == StairStoneVisuals.mesh(count) and result.get_surface_count() == 2)
		assert(StairStoneVisuals.mesh(count,false) == ModularDungeonVisuals.ramp_mesh(count,false))
		assert(result.get_aabb().is_equal_approx(original.get_aabb()))
		assert(original.get_faces() == before)
		var support: PackedVector3Array = result.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
		for point in support:
			assert(point.x >= -0.00001 and point.x <= count+0.00001 and absf(point.z) <= 0.50001)
			var step := clampi(floori((point.x-0.000001)/0.25),0,count*4-1)
			# At shared riser planes either adjacent band is allowed.
			if absf(point.x-StairStoneVisuals.edge(step+1,count)) < 0.0001: step = mini(step+1,count*4-1)
			assert(point.y <= StairStoneVisuals.ceiling(step,count)+0.0001)
		# No full-height X-facing backing plates may reach the exterior.
		var shell_points: PackedVector3Array = result.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var checked_risers := 0
		for i in range(0,shell_points.size(),3):
			var a := shell_points[i]
			var b := shell_points[i+1]
			var c := shell_points[i+2]
			if not is_equal_approx(a.x,b.x) or not is_equal_approx(a.x,c.x): continue
			var q := clampi(roundi(a.x/0.25),0,count*4)
			if q == 0 or q == count*4: continue
			assert(minf(a.y,minf(b.y,c.y)) >= StairStoneVisuals.tread_top(q-1,count)-0.0001,"Internal backing fin exposed on stair side")
			checked_risers += 1
		assert(checked_risers > count*4)
		var colors: PackedColorArray = result.surface_get_arrays(1)[Mesh.ARRAY_COLOR]
		var welded := 0
		for vertex in range(support.size()):
			if colors[vertex].a < 0.99999: continue
			var point := support[vertex]
			assert(absf(absf(point.z)-0.5) < 0.0001 or absf(point.x) < 0.0001 or absf(point.x-count) < 0.0001,"Rock crown does not meet tread perimeter")
			welded += 1
		assert(welded > 20)
		for step in range(count*4):
			var x := step*0.25+0.125
			for z in [-0.35,0.0,0.35]:
				var a := top(before,x,z)
				var b := top(result.get_faces(),x,z)
				assert(is_equal_approx(a,b),"Walking surface changed")
		# The old backing's full-width vertical risers must survive at section
		# joins. A ray along X must hit the connective masonry, not a void.
		for join in range(1,count):
			var joined := false
			var shell_faces := result.surface_get_arrays(0)
			var points: PackedVector3Array = shell_faces[Mesh.ARRAY_VERTEX]
			var join_height: float = join*3.0/count+0.05
			for i in range(0,points.size(),3):
				var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(join-0.08,join_height,0.43),Vector3.RIGHT,points[i],points[i+1],points[i+2])
				if hit != null and absf(hit.x-join) < 0.001: joined = true
			assert(joined,"Gap at a repeated stair-section join")
	assert(StairStoneVisuals.TREAD_COLOR.get_luminance() < ModularDungeonVisuals.FLOOR_COLOR.get_luminance())
	var renderer := DungeonRenderer.new()
	root.add_child(renderer)
	for direction: Vector2i in DungeonData.CARDINALS:
		var data := DungeonData.new()
		data.add_ramp(Vector2i.ZERO,direction,0)
		var snapshot := Snapshots.snapshot(data)
		var state: int = TestDungeonFactory.rng.state
		for enabled in [true,false]:
			renderer.stair_stone_finish_enabled = enabled
			assert(renderer.render_dungeon(data))
			var found := false
			for visual in renderer.fog_visuals:
				if visual.purpose != "ramp": continue
				found = true
				assert(visual.mesh.mesh == (StairStoneVisuals.mesh(3,true,renderer.stair_moss_active()) if enabled else ModularDungeonVisuals.ramp_mesh(3)))
				if enabled:
					assert(visual.materials[0][0].albedo_color == StairStoneVisuals.TREAD_COLOR)
					assert(visual.materials[1][0].has_meta("rock_vertex_tint"))
					assert(visual.materials[1][0].albedo_color == StairStoneVisuals.TREAD_COLOR)
			assert(found and snapshot == Snapshots.snapshot(data) and state == TestDungeonFactory.rng.state)
	var factory := TerrainVisibilityMaterial.new()
	var source := StandardMaterial3D.new()
	var fade := factory.get_stair_material(source,source,true,true,0.2,true)
	assert(fade.render_priority == TerrainVisibilityMaterial.FADE_RENDER_PRIORITY)
	assert(fade.get_shader_parameter("asset_detail") == StairStoneVisuals.COBBLES)
	renderer.free()
	print("PASS: no exposed backing fins, welded/blended tread perimeter, stair rock envelope/clearance, unchanged tread heights and source meshes, darker cobbles, four orientations, fog/fade, cache/rollback and gameplay/RNG")
	quit()
