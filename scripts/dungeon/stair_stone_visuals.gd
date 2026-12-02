class_name StairStoneVisuals
extends RefCounted
## Cached render-only stair finish. Original imported assets and gameplay stay intact.
const LIGHT = preload("res://shaders/stair_stone_light.gdshader")
const FADE = preload("res://shaders/stair_stone_wall.gdshader")
const COBBLES = preload("res://assets/environment/stairs/cobblestone_detail.png")
const ROCK_SCALE := 0.42
const BOTTOM := -0.16
const TREAD_COLOR := Color("#8F897C")
static var _meshes: Dictionary = {}
static var _moss_meshes: Dictionary = {}
static var _tread_material: StandardMaterial3D
static var _rock_material: StandardMaterial3D
static func tread_top(step: int, count: int) -> float:
	if step < 0: return BOTTOM
	if step == count*4-1: return DungeonData.ELEVATION_HEIGHT-0.02
	return (step+1)*DungeonData.ELEVATION_HEIGHT/(count*4.0)-minf(0.06*DungeonData.ELEVATION_HEIGHT/count,0.04)
static func ceiling(step: int, count: int) -> float:
	# Meet the actual existing backing top, without entering the walking surface.
	return tread_top(step,count)
static func edge(step: int, _count: int) -> float:
	return step*0.25
static func riser(tool: SurfaceTool, tri: Array[Vector3], normal: Vector3, count: int) -> void:
	var q := clampi(roundi(tri[0].x/0.25),0,count*4)
	# Everything below the preceding tread is internal backing, not a visible
	# riser. Removing it prevents thin fins protruding through the rock facade.
	var bottom := tread_top(q-1,count) if q > 0 and q < count*4 else ceiling(0 if q == 0 else count*4-1,count)
	emit(tool,clipped(tri,1,bottom,false),normal,Color.WHITE)
static func tread_edge(point: Vector3, count: int) -> Vector3:
	# Keep the central walking surface, but ease puffy/chipped outer lips down
	# into the same boundary met by the rock crown. The original asset is intact.
	if absf(point.z) <= 0.38: return point
	var weight := smoothstep(0.38,0.5,absf(point.z))
	var step := clampi(floori((point.x-0.000001)/0.25),0,count*4-1)
	if point.y > tread_top(step,count): point.y = lerpf(point.y,tread_top(step,count),weight)
	return point
static func clipped(poly: Array[Vector3], axis: int, value: float, less: bool) -> Array[Vector3]:
	var result: Array[Vector3] = []
	if poly.is_empty(): return result
	var previous := poly[-1]
	var pd := (previous[axis]-value)*(1.0 if less else -1.0)
	for current in poly:
		var cd := (current[axis]-value)*(1.0 if less else -1.0)
		if (pd <= 0) != (cd <= 0): result.append(previous.lerp(current,pd/(pd-cd)))
		if cd <= 0: result.append(current)
		previous = current
		pd = cd
	return result
static func emit(tool: SurfaceTool, poly: Array[Vector3], normal: Vector3, color: Color) -> void:
	for i in range(1,poly.size()-1):
		if (poly[i]-poly[0]).cross(poly[i+1]-poly[0]).length_squared() > 0.0000000001:
			RockCliffs.triangle(tool,poly[0],poly[i],poly[i+1],normal,color)
static func mesh(count: int, seal_seams: bool = true, moss: bool = false) -> ArrayMesh:
	var base := bare_mesh(count,seal_seams)
	if not moss or not seal_seams: return base
	if _moss_meshes.has(count): return _moss_meshes[count]
	var noise := FastNoiseLite.new()
	noise.seed = 5491717
	noise.frequency = 4.2
	noise.fractal_octaves = 2
	var result := ArrayMesh.new()
	for surface in range(base.get_surface_count()):
		var arrays := base.surface_get_arrays(surface).duplicate(true)
		if surface == 1:
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			for index in range(points.size()):
				var point := points[index]
				var color := colors[index]
				var low := 1.0-smoothstep(0.18,1.4,point.y-BOTTOM)
				var patch := smoothstep(-0.28,0.22,noise.get_noise_3dv(point))*low*pow(1.0-color.a,2.0)
				var green := Color(0.54,0.96,0.32,color.a)
				var tinted := color.lerp(green,patch*0.85)
				tinted.a = color.a
				colors[index] = tinted
			arrays[Mesh.ARRAY_COLOR] = colors
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		result.surface_set_material(surface,base.surface_get_material(surface))
	result.set_meta("stair_stone_finish",true)
	result.set_meta("stair_moss",true)
	_moss_meshes[count] = result
	return result
static func bare_mesh(count: int, seal_seams: bool = true) -> ArrayMesh:
	var key := Vector2i(count,int(seal_seams))
	if _meshes.has(key): return _meshes[key]
	var original := ModularDungeonVisuals.ramp_mesh(count,seal_seams)
	if not seal_seams: return original
	var shell := SurfaceTool.new()
	shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Keep the central tread surfaces and visible risers. Shape outer lips
	# into the stone boundary and remove buried support plates.
	for surface in range(original.get_surface_count()):
		var arrays := original.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var size := indices.size() if not indices.is_empty() else vertices.size()
		for i in range(0,size,3):
			var ids := [indices[i],indices[i+1],indices[i+2]] if not indices.is_empty() else [i,i+1,i+2]
			var tri: Array[Vector3] = [vertices[ids[0]],vertices[ids[1]],vertices[ids[2]]]
			var shaped := false
			if surface < original.get_surface_count()-1:
				for vertex in range(3):
					var point := tread_edge(tri[vertex],count)
					shaped = shaped or not point.is_equal_approx(tri[vertex])
					tri[vertex] = point
			var n := normals[ids[0]]
			if seal_seams and surface == original.get_surface_count()-1:
				# Backing tops seal chips. Retain only the visible part of
				# each riser, never its full-height internal plate.
				if absf(n.x) > 0.99:
					riser(shell,tri,n,count)
				elif n.y > 0.99:
					for id: int in ids:
						shell.set_color(Color.WHITE)
						shell.set_normal(normals[id])
						shell.add_vertex(vertices[id])
				continue
			var side := is_equal_approx(absf(tri[0].z),0.5) and is_equal_approx(tri[0].z,tri[1].z) and is_equal_approx(tri[0].z,tri[2].z)
			var end := is_equal_approx(tri[0].x,tri[1].x) and is_equal_approx(tri[0].x,tri[2].x)
			if end:
				riser(shell,tri,n,count)
				continue
			if not side and not end:
				if shaped:
					emit(shell,tri,n,Color.WHITE)
					continue
				for id: int in ids:
					shell.set_color(Color.WHITE)
					shell.set_normal(normals[id])
					shell.add_vertex(vertices[id])
				continue
			for step in range(count*4):
				var poly := clipped(tri,0,edge(step,count),false)
				poly = clipped(poly,0,edge(step+1,count),true)
				poly = clipped(poly,1,tread_top(step,count),false)
				emit(shell,poly,n,Color.WHITE)
	var rocks := SurfaceTool.new()
	rocks.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Recessed core seals the joints. Everything stays inside the stair footprint.
	for step in range(count*4):
		var block := BoxMesh.new()
		var top := ceiling(step,count)
		var x0 := edge(step,count)+(0.15 if step == 0 else 0.0)
		var x1 := edge(step+1,count)-(0.15 if step == count*4-1 else 0.0)
		block.size = Vector3(x1-x0,top-BOTTOM,0.70)
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.append_from(block,0,Transform3D(Basis.IDENTITY,Vector3((x0+x1)*0.5,(top+BOTTOM)*0.5,0)))
		var core := tool.commit()
		var faces := core.get_faces()
		for i in range(0,faces.size(),3):
			var n := (faces[i+1]-faces[i]).cross(faces[i+2]-faces[i]).normalized()
			emit(rocks,[faces[i],faces[i+1],faces[i+2]],n,Color(0.19,0.20,0.20,0.0))
	for side in [-1.0,1.0]:
		add_face(rocks,Vector3(0,BOTTOM,side*0.5),Vector3.RIGHT,Vector3(0,0,side),float(count),3.0-BOTTOM,count,5500+int(side)*17)
	for end in [0,count]:
		var top := ceiling(0 if end == 0 else count*4-1,count)
		add_face(rocks,Vector3(end,BOTTOM,-0.5),Vector3.BACK,Vector3(-1 if end == 0 else 1,0,0),1.0,top-BOTTOM,count,5600+end)
	if _tread_material == null:
		_tread_material = StandardMaterial3D.new()
		_tread_material.albedo_color = TREAD_COLOR
		_tread_material.roughness = 0.95
		_rock_material = RockCliffs.material()
		_rock_material.albedo_color = TREAD_COLOR
	shell.set_material(_tread_material)
	rocks.set_material(_rock_material)
	var result := shell.commit()
	rocks.commit(result)
	result.set_meta("stair_stone_finish",true)
	_meshes[key] = result
	return result
static func add_face(tool: SurfaceTool, origin: Vector3, along: Vector3, outward: Vector3, width: float, height: float, count: int, seed_value: int) -> void:
	var raw := SurfaceTool.new()
	raw.begin(Mesh.PRIMITIVE_TRIANGLES)
	RockCliffs.face(raw,Vector3.ZERO,along,outward,width/ROCK_SCALE,height/ROCK_SCALE,seed_value)
	var arrays := raw.commit().surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for i in range(0,vertices.size(),3):
		var tri: Array[Vector3] = [origin+vertices[i]*ROCK_SCALE,origin+vertices[i+1]*ROCK_SCALE,origin+vertices[i+2]*ROCK_SCALE]
		for step in range(count*4):
			var poly := clipped(tri,0,edge(step,count),false)
			poly = clipped(poly,0,edge(step+1,count),true)
			poly = clipped(poly,1,ceiling(step,count),true)
			# Bring the recessed stone crown flush to the tread perimeter. Also
			# meet each exposed riser corner, but never introduce vertical seams
			# at internal step boundaries below the preceding tread height.
			var joined: Array[Vector3] = []
			for point in poly:
				var below_top := maxf(0.0,ceiling(step,count)-point.y)
				var recess := smoothstep(0.0,0.18,below_top)
				if point.y > tread_top(step-1,count):
					recess = minf(recess,smoothstep(0.0,0.08,point.x-edge(step,count)))
				var plane := origin.dot(outward)
				var inset := maxf(0.0,plane-point.dot(outward))
				point += outward*inset*(1.0-recess)
				joined.append(point)
			var c := colors[i]
			var tint := Color(clampf(c.r/0.48,0.90,1.08),clampf(c.g/0.48,0.90,1.08),clampf(c.b/0.48,0.90,1.08))
			# The blend is interpolated across facets, not a separate cap mesh.
			for fan in range(1,joined.size()-1):
				var points: Array[Vector3] = [joined[0],joined[fan],joined[fan+1]]
				var n := (points[1]-points[0]).cross(points[2]-points[0]).normalized()
				if n.length_squared() < 0.0001: continue
				if n.dot(normals[i]) < 0:
					points.reverse()
					n = -n
				# Godot front faces are clockwise, opposite the normal cross product.
				points.reverse()
				for point in points:
					var blend := 1.0-smoothstep(0.0,0.22,maxf(0.0,ceiling(step,count)-point.y))
					var color := tint.lerp(Color.WHITE,blend)
					color.a = blend
					tool.set_color(color)
					tool.set_normal(n)
					tool.add_vertex(point)
