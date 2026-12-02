extends SceneTree
## Exact pre-optimization segment searches and stone population as references.
class LegacyStones extends OutOfBoundsStones:
	func populate_reference(scenery: OutOfBoundsScenery, seed_value: int, settings: Dictionary = {}) -> void:
		name = "OutOfBoundsStones"
		set_meta("geometry_purpose", "out_of_bounds_scenery")
		_settings.merge(settings, true)
		if _settings.get("pixel_assets",false): _pixel_material = PixelEnvironmentMaterial.oob_stone(scenery.material)
		var cluster := FastNoiseLite.new()
		cluster.seed = seed_value + 5
		cluster.frequency = 0.28
		var meshes: Array[ArrayMesh] = []
		for v in range(VARIANTS):
			meshes.append(rock_mesh(seed_value * 13 + v * 101))
			# Farthest vertex from the origin: the highest any rotation can reach.
			var reach := 0.0
			for vertex in meshes[v].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]: reach = maxf(reach, vertex.length())
			_tops.append(reach)
		var buckets: Array = []
		for v in range(VARIANTS): buckets.append([])
		var region := scenery.region
		var columns := int(region.size.x / CELL)
		var rows := int(region.size.y / CELL)
		var density := maxf(0.0, float(_settings.density))
		var scale := maxf(0.1, float(_settings.size))
		for row in range(rows):
			if background_build != null and not await background_build.checkpoint(): return
			for column in range(columns):
				var h := seed_value * 7919 + column * 92821 + row * 68917
				var x := region.position.x + (column + _rand(h, 1)) * CELL
				var z := region.position.y + (row + _rand(h, 2)) * CELL
				var distance := scenery.map_distance(x, z)
				if distance < NEAR or distance > FAR: continue
				var normal := _normal(scenery, x, z)
				var steep := 1.0 - normal.y
				var gather := clampf((cluster.get_noise_2d(x, z) + 1.0) * 0.5, 0.0, 1.0)
				# Scree collects at the foot of the plateau rim, about a tile out.
				var foot := 1.0 - smoothstep(0.4, 1.6, absf(distance - 1.0))
				var chance := 0.03 + 0.5 * gather * smoothstep(0.08, 0.4, steep) + 0.22 * foot * gather
				chance *= (1.0 - smoothstep(5.0, FAR, distance)) * density
				if _rand(h, 3) >= chance: continue
				var size := (0.14 + 0.32 * pow(_rand(h, 4), 2.0)) * scale
				_place(scenery, buckets, x, z, size, normal, h)
				counts.boulders += 1
				for k in range(2 + int(_rand(h, 5) * 4.0)):
					var angle := _rand(h, 10 + k) * TAU
					var reach := size * (1.1 + 1.6 * _rand(h, 20 + k))
					var px := x + cos(angle) * reach
					var pz := z + sin(angle) * reach
					if scenery.map_distance(px, pz) < NEAR * 0.8: continue
					_place(scenery, buckets, px, pz, (0.035 + 0.06 * _rand(h, 30 + k)) * scale, _normal(scenery, px, pz), h + k * 31)
					counts.rubble += 1

func _initialize() -> void: call_deferred("run")
func legacy_nearest(x: float,z: float,edges: Dictionary) -> float:
	var cell := Vector2i(floori(x+0.5),floori(z+0.5))
	var nearest := INF
	for dz in range(-1,2):
		for dx in range(-1,2):
			var tile := cell+Vector2i(dx,dz)
			for direction: Vector2i in edges.get(tile,[]):
				var across := absf(x-(tile.x+direction.x*0.5)) if direction.x != 0 else absf(z-(tile.y+direction.y*0.5))
				var along := maxf(0.0,absf(z-tile.y)-0.5) if direction.x != 0 else maxf(0.0,absf(x-tile.x)-0.5)
				nearest = minf(nearest,sqrt(across*across+along*along))
	return nearest
func legacy_drift(s: OutOfBoundsScenery,x: float,z: float) -> float:
	var cell := Vector2i(floori(x+0.5),floori(z+0.5))
	if s._walkable_tiles.has(cell) or not s.map_rect.grow(1.5).has_point(Vector2(x,z)): return 0.0
	var nearest := legacy_nearest(x,z,s._cliff_edge_lookup)
	var stair := legacy_nearest(x,z,s._stair_edge_lookup) if s.winter_stair_drifts else INF
	var drift := 0.0
	if nearest < 1.1 and (s.winter_cliff_drifts or s.summer_cliff_banks):
		var variation := 0.42+0.2*(s._rolling.get_noise_2d(x*3.0,z*3.0)+1.0)*0.5
		drift = variation*(1.0-smoothstep(0.0,1.1,nearest))
	if s.winter_stair_drifts and stair < 0.9:
		var lumps := (s._rolling.get_noise_2d(x*4.0,z*4.0)+1.0)*0.5
		var reach := 0.65+0.22*lumps
		drift = maxf(drift,(0.12+0.08*lumps)*(1.0-smoothstep(0.0,reach,stair)))
	return drift
func run() -> void:
	var renderer := DungeonRenderer.new()
	root.add_child(renderer)
	for seed_value in [7,5492027]:
		TestDungeonFactory.rng.seed = seed_value
		var data := TestDungeonFactory.create_test_dungeon()
		var rng_state: int = TestDungeonFactory.rng.state
		for floor_value in [1,3]:
			renderer.floor_number = floor_value
			assert(renderer.render_dungeon(data))
			var scenery := renderer.out_of_bounds_scenery
			var sampled := 0
			# Offset sampling covers fractional coordinates, segment ends and cell boundaries.
			for y in range(-4,76):
				for x in range(-4,100):
					var px := x*0.5+0.137
					var pz := y*0.5+0.271
					var expected := legacy_nearest(px,pz,scenery._lower_edges) if scenery.map_rect.grow(1.5).has_point(Vector2(px,pz)) else INF
					assert(scenery._lower_edge_distance(px,pz) == expected)
					assert(scenery._cliff_snow_drift(px,pz) == legacy_drift(scenery,px,pz))
					sampled += 1
			for density in [0.0,1.0,2.3]:
				var optimized := OutOfBoundsStones.new()
				var legacy := LegacyStones.new()
				var settings := {"density":density}
				await optimized.populate(scenery,seed_value,settings)
				await legacy.populate_reference(scenery,seed_value,settings)
				assert(optimized.placements == legacy.placements)
				assert(optimized.counts == legacy.counts)
				optimized.free()
				legacy.free()
			assert(TestDungeonFactory.rng.state == rng_state)
			print("Exact nature match: seed=",seed_value," floor=",floor_value," samples=",sampled," stone densities=0/1/2.3")
	renderer.free()
	print("PASS: indexed bank/snow segments and early stone rejection preserve exact samples, placements, colors, counts and RNG")
	quit()
