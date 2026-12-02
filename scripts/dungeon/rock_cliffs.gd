class_name RockCliffs
extends RefCounted
## Faceted solids on clipped Voronoi patches, combined by connected support.
## All relief recedes inside the existing footprint. No textures or gameplay RNG.
static func random_value(key: int, salt: int) -> float:
	var h := posmod(key * 92821 + salt * 68917, 2147483647)
	h = posmod((h ^ (h >> 13)) * 1274126177, 2147483647)
	return float(h % 65536) / 65535.0

static func sections(records: Array[Dictionary], data: DungeonData) -> Array[Dictionary]:
	var pending: Dictionary = {}
	for record in records: pending[record.cell] = record
	var result: Array[Dictionary] = []
	while not pending.is_empty():
		var first: Dictionary = pending.values()[0]
		var queue: Array[Vector2i] = [first.cell]
		var cells: Array[Vector2i] = []
		var columns: Dictionary = {}
		var bounds: AABB = first.bounds
		pending.erase(first.cell)
		var head := 0
		while head < queue.size():
			var cell := queue[head]
			head += 1
			cells.append(cell)
			var column := EnvironmentGeometryPlan.box_record(first.purpose, cell, cell, first.bounds.position.y, first.bounds.end.y)
			columns[cell] = column.bounds
			bounds = bounds.merge(column.bounds)
			for direction: Vector2i in DungeonData.CARDINALS:
				var next := cell + direction
				if not pending.has(next): continue
				var candidate: Dictionary = pending[next]
				# Corridor supports retain per-tile discovery/fog ownership.
				if first.purpose == EnvironmentGeometryPlan.WALKWAY: continue
				if candidate.purpose != first.purpose or data.get_room_id(next) != data.get_room_id(first.cell): continue
				if not is_equal_approx(candidate.bounds.position.y, first.bounds.position.y) or not is_equal_approx(candidate.bounds.end.y, first.bounds.end.y): continue
				pending.erase(next)
				queue.append(next)
		var section: Dictionary = first.duplicate(true)
		section.bounds = bounds
		section["cells"] = cells
		section["columns"] = columns
		result.append(section)
	return result

static func prepare(elements: Array, data: DungeonData = null) -> void:
	var clearance: Dictionary = {}
	if data != null:
		for tile: Vector2i in data.tiles:
			if data.is_walkable(tile): clearance[tile] = true
	var all_columns: Dictionary = {}
	for record in elements:
		if record.has("columns"): all_columns.merge(record.columns)
	for record in elements:
		if record.has("columns"):
			record["rock_neighbors"] = all_columns
			record["rock_clearance"] = clearance

static func material() -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = Color.WHITE
	result.vertex_color_use_as_albedo = true
	result.vertex_color_is_srgb = true
	result.roughness = 0.95
	result.set_meta("rock_vertex_tint", true)
	return result

static func triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3, color: Color) -> void:
	tool.set_color(color)
	CaveRockSlopes.emit(tool, a, b, c, normal)

static func quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, color: Color) -> void:
	triangle(tool, a, b, c, normal, color)
	triangle(tool, a, c, d, normal, color)

static func clip(poly: PackedVector2Array, normal: Vector2, limit: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	if poly.is_empty(): return result
	var previous := poly[poly.size()-1]
	var pd := previous.dot(normal) - limit
	for current in poly:
		var cd := current.dot(normal) - limit
		if (cd <= 0.0) != (pd <= 0.0): result.append(previous.lerp(current, pd / (pd - cd)))
		if cd <= 0.0: result.append(current)
		previous = current
		pd = cd
	return result

static func face(tool: SurfaceTool, origin: Vector3, u: Vector3, normal: Vector3, width: float, height: float, key: int, plant_sites: Array = [], moss: FastNoiseLite = null, base_height: float = 0.0) -> int:
	var sites: Array[Vector2] = []
	var nx := maxi(1, ceili(width / 0.95))
	var ny := maxi(2, ceili(height / 0.8))
	for row in range(ny):
		for column in range(nx):
			var id := row * nx + column
			sites.append(Vector2((column + 0.16 + random_value(key, id*5)*0.68) * width/nx, (row + 0.12 + random_value(key,id*5+1)*0.76) * height/ny))
	var count := 0
	for i in range(sites.size()):
		var site := sites[i]
		var poly := PackedVector2Array([Vector2.ZERO, Vector2(width,0),Vector2(width,height),Vector2(0,height)])
		for j in range(sites.size()):
			if i == j: continue
			var other := sites[j]
			# Far lattice sites cannot bound this cell; avoid expensive clipping.
			if absf(other.x-site.x) > width/nx*2.5 or absf(other.y-site.y) > height/ny*2.5: continue
			poly = clip(poly, other-site, (other.length_squared()-site.length_squared())*0.5)
			if poly.is_empty(): break
		if poly.size() < 3: continue
		var center := Vector2.ZERO
		for point in poly: center += point / poly.size()
		var outer := PackedVector3Array()
		var crown := PackedVector3Array()
		var key_stone := key + i*137
		var depth := 0.015 + random_value(key_stone,1)*0.14
		var bevel := 0.57 + random_value(key_stone,2)*0.2
		var tone := 0.39 + random_value(key_stone,3)*0.18
		var color := Color(tone*1.02,tone,tone*0.96)
		for point in poly:
			var rim := point.lerp(center,0.025)
			var top := center + (rim-center)*bevel
			outer.append(origin + u*rim.x + Vector3.UP*rim.y - normal*(0.23+random_value(key_stone,4)*0.1))
			crown.append(origin + u*top.x + Vector3.UP*top.y - normal*depth)
		var highest := 0
		for index in range(1,crown.size()):
			if crown[index].y > crown[highest].y: highest = index
		if crown[highest].y - origin.y > 0.12 and crown[highest].y - origin.y < 0.85:
			plant_sites.append([crown[highest]+normal*0.018,normal,key_stone])
		var peak := origin + u*center.x + Vector3.UP*center.y - normal*maxf(0.0,depth-0.055)
		for edge in range(poly.size()):
			var next := (edge+1)%poly.size()
			rock_triangle(tool,outer[edge],outer[next],crown[next],normal,color,moss,base_height,origin.dot(normal))
			rock_triangle(tool,outer[edge],crown[next],crown[edge],normal,color,moss,base_height,origin.dot(normal))

			rock_triangle(tool,crown[edge],crown[next],peak,normal,color,moss,base_height,origin.dot(normal))
			# Rear closure is supplied by the recessed core.
		count += 1
	return count

static func mesh(record: Dictionary, visual_seed: int, mossy: bool = false, wrap_corners: bool = true, upper_expansion: float = 0.0) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var center: Vector3 = record.bounds.get_center()
	var neighbors: Dictionary = record.get("rock_neighbors", record.columns)
	var runs: Dictionary = {}
	var dark := Color(0.19,0.20,0.20)
	for cell: Vector2i in record.columns:
		var bounds: AABB = record.columns[cell]
		var points: Array[Vector3] = []
		for corner: Vector2i in CliffFoundation.CORNERS:
			points.append(Vector3(cell.x+corner.x-0.5,bounds.end.y,cell.y+corner.y-0.5)-center)
		quad(tool,points[0],points[1],points[2],points[3],Vector3.UP,dark)
		var lo := Vector3(cell.x-0.5,bounds.position.y,cell.y-0.5)-center
		var hi := Vector3(cell.x+0.5,bounds.end.y,cell.y+0.5)-center
		if not neighbors.has(cell+Vector2i.LEFT): lo.x += 0.38
		if not neighbors.has(cell+Vector2i.RIGHT): hi.x -= 0.38
		if not neighbors.has(cell+Vector2i.UP): lo.z += 0.38
		if not neighbors.has(cell+Vector2i.DOWN): hi.z -= 0.38
		for edge in range(4):
			var a := Vector3([lo.x,hi.x,hi.x,lo.x][edge],lo.y,[lo.z,lo.z,hi.z,hi.z][edge])
			var next := (edge+1)%4
			var b := Vector3([lo.x,hi.x,hi.x,lo.x][next],lo.y,[lo.z,lo.z,hi.z,hi.z][next])
			quad(tool,a,b,Vector3(b.x,hi.y,b.z),Vector3(a.x,hi.y,a.z),Vector3([0,1,0,-1][edge],0,[-1,0,1,0][edge]),dark)
		quad(tool,Vector3(lo.x,lo.y,lo.z),Vector3(hi.x,lo.y,lo.z),Vector3(hi.x,lo.y,hi.z),Vector3(lo.x,lo.y,hi.z),Vector3.DOWN,dark)
		for direction: Vector2i in DungeonData.CARDINALS:
			if neighbors.has(cell+direction): continue
			var axis := cell.x if direction.x != 0 else cell.y
			var along := cell.y if direction.x != 0 else cell.x
			var run_key := Vector3i(direction.x,direction.y,axis)
			if not runs.has(run_key): runs[run_key] = []
			runs[run_key].append(along)
	# Each maximal straight boundary run has one irregular stone field; no
	# per-tile seams or courses. A recessed dark core seals all crevices.
	var stones := 0
	var plant_sites: Array = []
	var moss: FastNoiseLite
	if mossy:
		moss = FastNoiseLite.new()
		moss.seed = visual_seed+1717
		moss.frequency = 5.5
		moss.fractal_octaves = 2
	for run_key: Vector3i in ({} if wrap_corners else runs):
		var values: Array = runs[run_key]
		values.sort()
		var start: int = values[0]
		for index in range(1,values.size()+1):
			if index < values.size() and values[index] == values[index-1]+1: continue
			var length: float = values[index-1]-start+1
			var normal := Vector3(run_key.x,0,run_key.y)
			var u := Vector3.BACK if run_key.x != 0 else Vector3.RIGHT
			var origin := Vector3(run_key.z+run_key.x*0.5,record.bounds.position.y,start-0.5) if run_key.x != 0 else Vector3(start-0.5,record.bounds.position.y,run_key.z+run_key.y*0.5)
			origin -= center
			var h: float = record.bounds.size.y
			var key := visual_seed*31 + run_key.x*73856093 + run_key.y*19349663 + run_key.z*83492791 + start*7919
			stones += face(tool,origin,u,normal,length,h,key,plant_sites,moss,-record.bounds.size.y*0.5)
			if index < values.size(): start = values[index]
	if wrap_corners:
		stones += wrap_faces(tool,record,neighbors,visual_seed,moss,plant_sites)
	var result := tool.commit()
	result.surface_set_material(0,material())
	result.set_meta("wrapped_corners",wrap_corners)
	result.set_meta("stone_count",stones)
	result.set_meta("plant_sites",plant_sites)
	result.set_meta("mossy_base",mossy)
	return upper_shoulder(result,record,upper_expansion,visual_seed) if upper_expansion > 0.0 else result


## Moss is rough, coloured stone surface geometry, not a decal or flat overlay.
## Only low facets are tessellated; shared positions use the same noise field.
static func rock_triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward: Vector3, color: Color, moss: FastNoiseLite, bottom: float, plane: float) -> void:
	if moss == null or minf(a.y,minf(b.y,c.y))-bottom >= 1.8:
		triangle(tool,a,b,c,outward,color)
		return
	var ab := (a+b)*0.5
	var bc := (b+c)*0.5
	var ca := (c+a)*0.5
	for tri in [[a,ab,ca],[ab,b,bc],[ca,bc,c],[ab,bc,ca]]:
		var normal: Vector3 = (tri[1]-tri[0]).cross(tri[2]-tri[0]).normalized()
		if normal.dot(outward) < 0.0: normal = -normal
		var points: Array[Vector3] = []
		var colors: Array[Color] = []
		for point: Vector3 in tri:
			var low := 1.0-smoothstep(0.65,1.8,point.y-bottom)
			var patch := smoothstep(-0.35,0.15,moss.get_noise_3dv(point))*low
			var fine := moss.get_noise_3dv(point*2.7)*0.5+0.5
			var moss_color := Color(0.18,0.36,0.09).lerp(Color(0.32,0.46,0.14),fine)
			var lift := minf(patch*(0.008+fine*0.02),maxf(0.0,plane-point.dot(outward)-0.001))
			points.append(point+outward*lift)
			colors.append(color.lerp(moss_color,patch*0.9))
		var n := (points[1]-points[0]).cross(points[2]-points[0]).normalized()
		if n.dot(outward) < 0.0:
			points.reverse()
			colors.reverse()
			n = -n
		# Clockwise winding with hard normals for the small raised moss facets.
		for index in [0,2,1]:
			tool.set_normal(n)
			tool.set_color(colors[index])
			tool.add_vertex(points[index])


## Unwrap the complete perimeter into one stone field, then fold its polygons
## around every turn. A stone crossing a corner keeps its colour and relief.
static func boundary_loops(columns: Dictionary) -> Array:
	var pending: Dictionary = {}
	for cell: Vector2i in columns:
		for index in range(4):
			var direction: Vector2i = [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT][index]
			if columns.has(cell+direction): continue
			var a: Vector2i = cell+CliffFoundation.CORNERS[index]
			var b: Vector2i = cell+CliffFoundation.CORNERS[(index+1)%4]
			if not pending.has(a): pending[a] = []
			pending[a].append({"a":a,"b":b,"cell":cell,"normal":direction})
	var loops: Array = []
	while not pending.is_empty():
		var start: Vector2i = pending.keys()[0]
		var cursor := start
		var incoming := Vector2i.ZERO
		var loop: Array = []
		while pending.has(cursor):
			var options: Array = pending[cursor]
			var pick := 0
			if options.size() > 1 and incoming != Vector2i.ZERO:
				var best := 5
				var turns := [Vector2i(-incoming.y,incoming.x),incoming,Vector2i(incoming.y,-incoming.x),-incoming]
				for index in range(options.size()):
					var rank: int = turns.find(options[index].b-options[index].a)
					if rank < best:
						best = rank
						pick = index
			var edge: Dictionary = options.pop_at(pick)
			if options.is_empty(): pending.erase(cursor)
			loop.append(edge)
			incoming = edge.b-edge.a
			cursor = edge.b
			if cursor == start: break
		# Put the unavoidable unwrap seam on a straight run, never at a turn.
		for index in range(loop.size()):
			if loop[index].normal == loop[posmod(index-1,loop.size())].normal:
				loop = loop.slice(index)+loop.slice(0,index)
				break
		loops.append(loop)
	return loops

static func clip_x(poly: Array[Vector3], boundary: float, keep_right: bool) -> Array[Vector3]:
	var result: Array[Vector3] = []
	if poly.is_empty(): return result
	var previous: Vector3 = poly.back()
	var pd: float = (previous.x-boundary)*(1.0 if keep_right else -1.0)
	for current in poly:
		var cd := (current.x-boundary)*(1.0 if keep_right else -1.0)
		if (cd >= 0.0) != (pd >= 0.0): result.append(previous.lerp(current,pd/(pd-cd)))
		if cd >= 0.0: result.append(current)
		previous = current
		pd = cd
	return result

static func fold_point(point: Vector3, index: int, loop: Array, record: Dictionary) -> Vector3:
	var edge: Dictionary = loop[index]
	var n := Vector3(edge.normal.x,0,edge.normal.y)
	var previous: Vector2i = loop[posmod(index-1,loop.size())].normal
	var following: Vector2i = loop[(index+1)%loop.size()].normal
	var na := Vector3(previous.x,0,previous.y)
	var nb := Vector3(following.x,0,following.y)
	var miter_a := (n+na)/maxf(0.01,1.0+n.dot(na))
	var miter_b := (n+nb)/maxf(0.01,1.0+n.dot(nb))
	var a: Vector3 = Vector3(edge.a.x-0.5,record.bounds.position.y,edge.a.y-0.5)-record.bounds.get_center()
	var b: Vector3 = Vector3(edge.b.x-0.5,record.bounds.position.y,edge.b.y-0.5)-record.bounds.get_center()
	var along := clampf(point.x-index,0.0,1.0)
	return (a+miter_a*point.z).lerp(b+miter_b*point.z,along)+Vector3.UP*point.y

static func wrap_faces(tool: SurfaceTool, record: Dictionary, neighbors: Dictionary, key: int, moss: FastNoiseLite, plant_sites: Array) -> int:
	var stones := 0
	for loop: Array in boundary_loops(record.columns):
		var flat := SurfaceTool.new()
		flat.begin(Mesh.PRIMITIVE_TRIANGLES)
		var anchors: Array = []
		var seed_value: int = key*31+loop[0].a.x*73856093+loop[0].a.y*19349663
		stones += face(flat,Vector3.ZERO,Vector3.RIGHT,Vector3.BACK,float(loop.size()),record.bounds.size.y,seed_value,anchors)
		var arrays := flat.commit().surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for offset in range(0,vertices.size(),3):
			var tri: Array[Vector3] = [vertices[offset],vertices[offset+1],vertices[offset+2]]
			var low := maxi(0,floori(minf(tri[0].x,minf(tri[1].x,tri[2].x))))
			var high := mini(loop.size()-1,floori(maxf(tri[0].x,maxf(tri[1].x,tri[2].x))))
			for index in range(low,high+1):
				var edge: Dictionary = loop[index]
				if neighbors.has(edge.cell+edge.normal): continue
				var clipped := clip_x(clip_x(tri,index,true),index+1,false)
				if clipped.size() < 3: continue
				var normal := Vector3(edge.normal.x,0,edge.normal.y)
				var plane_point: Vector3 = Vector3(edge.a.x-0.5,0,edge.a.y-0.5)-record.bounds.get_center()
				for fan in range(1,clipped.size()-1):
					var a := fold_point(clipped[0],index,loop,record)
					var b := fold_point(clipped[fan],index,loop,record)
					var c := fold_point(clipped[fan+1],index,loop,record)
					if (b-a).cross(c-a).length_squared() < 0.0000000001: continue
					rock_triangle(tool,a,b,c,normal,colors[offset],moss,-record.bounds.size.y*0.5,plane_point.dot(normal))
		for anchor in anchors:
			var point: Vector3 = anchor[0]
			var index := clampi(floori(point.x),0,loop.size()-1)
			var edge: Dictionary = loop[index]
			if neighbors.has(edge.cell+edge.normal): continue
			plant_sites.append([fold_point(point,index,loop,record),Vector3(edge.normal.x,0,edge.normal.y),anchor[2]])
	return stones


## Only the upper rocks widen. The lower 1.8 tiles and all vegetation anchors
## stay exactly in place, leaving the existing terrain banks undisturbed.
static func expansion_offset(point: Vector3, record: Dictionary, edges: Dictionary, width: float) -> Vector3:
	var world: Vector3 = point+record.bounds.get_center()
	var cell := Vector2i(floori(world.x+0.5),floori(world.z+0.5))
	var offset := Vector3.ZERO
	for dz in range(-1,2):
		for dx in range(-1,2):
			var tile := cell+Vector2i(dx,dz)
			for normal: Vector2i in edges.get(tile,[]):
				var across := absf(world.x-(tile.x+normal.x*0.5)) if normal.x != 0 else absf(world.z-(tile.y+normal.y*0.5))
				var along := maxf(0.0,absf(world.z-tile.y)-0.5) if normal.x != 0 else maxf(0.0,absf(world.x-tile.x)-0.5)
				var weight := 1.0-smoothstep(0.36,0.62,sqrt(across*across+along*along))
				# Max per axis prevents double expansion at adjacent tile edges.
				if absf(normal.x*weight) > absf(offset.x): offset.x = normal.x*weight
				if absf(normal.y*weight) > absf(offset.z): offset.z = normal.y*weight
	var shifted: Vector3 = world+offset*width
	var destination := Vector2i(floori(shifted.x+0.5),floori(shifted.z+0.5))
	if record.get("rock_clearance",{}).has(destination) and not record.columns.has(destination): return Vector3.ZERO
	return offset*width

static func upper_shoulder(source: ArrayMesh, record: Dictionary, width: float, key: int) -> ArrayMesh:
	var edges: Dictionary = {}
	var clearance: Dictionary = record.get("rock_clearance",{})
	for cell: Vector2i in record.columns:
		for normal: Vector2i in DungeonData.CARDINALS:
			if record.rock_neighbors.has(cell+normal) or clearance.has(cell+normal): continue
			if not edges.has(cell): edges[cell] = []
			edges[cell].append(normal)
	if edges.is_empty(): return source
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var arrays := source.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var bottom: float = -record.bounds.size.y*0.5
	var offsets: Dictionary = {}
	for index in range(0,vertices.size(),3):
		# The original flat core cap would otherwise become an overhanging
		# plate. The floor and the irregular shoulder close the top instead.
		if normals[index].y > 0.99 and vertices[index].y > record.bounds.size.y*0.5-0.0001 and vertices[index+1].y > record.bounds.size.y*0.5-0.0001 and vertices[index+2].y > record.bounds.size.y*0.5-0.0001: continue
		var points: Array[Vector3] = []
		for offset in range(3):
			var point := vertices[index+offset]
			var blend := smoothstep(1.8,record.bounds.size.y,point.y-bottom)
			if blend > 0.0:
				if not offsets.has(point): offsets[point] = expansion_offset(point,record,edges,width)
				var shift: Vector3 = offsets[point]
				if shift.length_squared() > 0.0 and colors[index+offset].r > 0.3:
					var crest: float = floor_rim_height()-0.001-record.bounds.get_center().y
					point.y = lerpf(point.y,crest,smoothstep(record.bounds.size.y-0.6,record.bounds.size.y,point.y-bottom))
				point += shift*blend
			points.append(point)
		var normal := (points[1]-points[0]).cross(points[2]-points[0]).normalized()
		# Source winding is clockwise; preserve its outward lighting normal.
		normal = -normal
		for offset in range(3):
			tool.set_color(colors[index+offset])
			tool.set_normal(normal)
			tool.add_vertex(points[offset])
		# Close the tops of individual upper rocks into the tile rim. These
		# inherit each rock's shape/colour instead of forming a uniform border.
		for edge in range(3):
			# The recessed dark core must never become a cap on top of the
			# walkable rim; only actual rock faces may join its underside.
			if colors[index].r < 0.3: continue
			var next := (edge+1)%3
			var a := vertices[index+edge]
			var b := vertices[index+next]
			if minf(a.y,b.y)-bottom < record.bounds.size.y-0.055: continue
			if absf(a.y-b.y) > 0.035: continue
			var oa := expansion_offset(a,record,edges,width)
			var ob := expansion_offset(b,record,edges,width)
			if oa.length_squared() < 0.0001 or ob.length_squared() < 0.0001: continue
			var front_a := points[edge]
			var front_b := points[next]
			var back_a := a+oa.normalized()*0.10
			var back_b := b+ob.normalized()*0.10
			var rim_height: float = EnvironmentGeometryPlan.floor_bottom()+0.04-record.bounds.get_center().y
			back_a.y = rim_height
			back_b.y = rim_height
			# Ease the natural rock colour toward the floor at the inner lip.
			var front_color: Color = colors[index+edge]
			var back_color := front_color.lerp(ModularDungeonVisuals.FLOOR_COLOR,0.55)
			var cap_points: Array[Vector3] = [front_a,front_b,back_b,back_a]
			for tri in [[0,1,2],[0,2,3]]:
				var normal_cap: Vector3 = (cap_points[tri[1]]-cap_points[tri[0]]).cross(cap_points[tri[2]]-cap_points[tri[0]]).normalized()
				if normal_cap.y < 0.0:
					tri.reverse()
					normal_cap = -normal_cap
				for vertex: int in [tri[0],tri[2],tri[1]]:
					tool.set_normal(normal_cap)
					tool.set_color(back_color if vertex >= 2 else front_color)
					tool.add_vertex(cap_points[vertex])

	# Continuous underlap seals the join between individual rock tops. It
	# remains BELOW the lowest authored floor edge, so the floor owns the top.
	var seal_y: float = floor_rim_height()-record.bounds.get_center().y
	for loop: Array in boundary_loops(record.columns):
		for index in range(loop.size()):
			var edge: Dictionary = loop[index]
			if not edges.get(edge.cell,[]).has(edge.normal): continue
			var rings: Array = []
			for along in [0.0,1.0]:
				var anchor := fold_point(Vector3(index+along,0.0,0.0),index,loop,record)
				var inner := fold_point(Vector3(index+along,0.0,-0.12),index,loop,record)
				var outer := anchor+expansion_offset(anchor,record,edges,width*0.35)
				var near := fold_point(Vector3(index+along,0.0,-0.008),index,loop,record)
				inner.y = seal_y-0.018
				near.y = seal_y-0.018
				anchor.y = seal_y
				outer.y = seal_y-0.03
				var ring: Array[Vector3] = [inner,near,anchor,outer]
				for vertex in range(ring.size()):
					var world: Vector3 = ring[vertex]+record.bounds.get_center()
					var cell := Vector2i(floori(world.x+0.5),floori(world.z+0.5))
					if vertex == 0 or clearance.has(cell) and not record.columns.has(cell):
						world.x = clampf(world.x,edge.cell.x-0.4999,edge.cell.x+0.4999)
						world.z = clampf(world.z,edge.cell.y-0.4999,edge.cell.y+0.4999)
						ring[vertex] = world-record.bounds.get_center()
				rings.append(ring)
			for band in range(3):
				quad(tool,rings[0][band],rings[1][band],rings[1][band+1],rings[0][band+1],Vector3.UP,ModularDungeonVisuals.FLOOR_COLOR)
	var result := tool.commit()
	result.surface_set_material(0,source.surface_get_material(0))
	for name in source.get_meta_list(): result.set_meta(name,source.get_meta(name))
	result.set_meta("upper_expansion",width)
	return result

static func expansion_envelope(record: Dictionary, width: float) -> AABB:
	var bounds: AABB = record.bounds
	bounds.position.x -= width
	bounds.position.z -= width
	bounds.size.x += width*2.0
	bounds.size.z += width*2.0
	bounds.size.y = floor_rim_height()-bounds.position.y
	return bounds


static var _floor_rim_height: float = -INF
## The imported floor has bevels: its perimeter is below its 3.1 stone peaks.
## Join at that real perimeter height, not at the maximum texture/detail height.
static func floor_rim_height() -> float:
	if _floor_rim_height == -INF:
		var edge_top := -INF
		for vertex: Vector3 in ModularDungeonVisuals.FLOOR.get_faces():
			if absf(vertex.x) >= 0.9999 or absf(vertex.z) >= 0.9999:
				edge_top = maxf(edge_top,vertex.y)
		_floor_rim_height = DungeonData.ELEVATION_HEIGHT+0.1+(edge_top-ModularDungeonVisuals.FLOOR_TOP)*ModularDungeonVisuals.SOURCE_SCALE
	return _floor_rim_height
