extends SceneTree
## Compare the optimized rejection paths with the original exhaustive work.
class ExhaustiveFoliage extends OutOfBoundsFoliage:
	func _scatter(scenery: OutOfBoundsScenery, cell: float, salt: int, rule: Callable, _maximum_roll: float = 1.0) -> void:
		var region := scenery.region
		for row in range(int(region.size.y / cell)):
			for column in range(int(region.size.x / cell)):
				var h := salt * 7919 + column * 92821 + row * 68917
				var x := region.position.x + (column + _rand(h, 1)) * cell
				var z := region.position.y + (row + _rand(h, 2)) * cell
				var d := scenery.map_distance(x, z)
				if d < NEAR or d > FAR: continue
				rule.call(x, z, h, d)

	func _make_ponds(scenery: OutOfBoundsScenery, seed_value: int, limit: int = 7, gap: float = 1.5) -> void:
		var candidates: Array = []
		var region := scenery.region
		for row in range(int(region.size.y / 0.8)):
			for column in range(int(region.size.x / 0.8)):
				var h := seed_value * 4241 + column * 92821 + row * 68917
				var c := Vector2(region.position.x + (column + _rand(h, 1)) * 0.8, region.position.y + (row + _rand(h, 2)) * 0.8)
				var d := scenery.map_distance(c.x, c.y)
				if d < 2.5 or d > 11.0: continue
				var r := 0.9 + 0.8 * _rand(h, 3)
				var ring := INF
				for k in range(40):
					var a := k / 40.0 * TAU
					ring = minf(ring, scenery.height_at(c.x + cos(a) * r, c.y + sin(a) * r))
				var level := ring - 0.04
				var depth := level - scenery.height_at(c.x, c.y)
				if depth > 0.08: candidates.append([depth, c, r, level])
		candidates.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		for candidate in candidates:
			if ponds.size() >= limit: break
			var clear := true
			for pond in ponds:
				if (pond[0] as Vector2).distance_to(candidate[1]) < pond[1] + candidate[2] + gap: clear = false
			if clear: ponds.append([candidate[1], candidate[2], candidate[3]])
		counts.ponds = ponds.size()

func _initialize() -> void: call_deferred("validate")

func validate() -> void:
	var renderer := DungeonRenderer.new()
	root.add_child(renderer)
	for seed_value in [5492026, 5492027]:
		TestDungeonFactory.rng.seed = seed_value
		var data := TestDungeonFactory.create_test_dungeon()
		assert(renderer.render_dungeon(data))
		var scenery := renderer.out_of_bounds_scenery
		# Include negative coordinates, grid boundaries and clamped outliers.
		for x in [-1000.0, -1.0, -0.25, 0.0, 0.5, 8.125, 1000.0]:
			for z in [-1000.0, -1.0, 0.0, 0.75, 12.125, 1000.0]:
				var cx := floori(x)
				var cz := floori(z)
				var a := scenery._cell_distance(Vector2i(cx, cz))
				var b := scenery._cell_distance(Vector2i(cx + 1, cz))
				var c := scenery._cell_distance(Vector2i(cx, cz + 1))
				var d := scenery._cell_distance(Vector2i(cx + 1, cz + 1))
				assert(scenery.map_distance(x, z) == maxf(0.0, lerpf(lerpf(a, b, x - cx), lerpf(c, d, x - cx), z - cz) - 0.5))
		var tiles := data.tiles.duplicate(true)
		var rng_state: int = TestDungeonFactory.rng.state
		for season in [OutOfBoundsFoliage.Season.SUMMER_SPRING, OutOfBoundsFoliage.Season.WINTER]:
			for density in [0.0, 1.0, 2.3]:
				var settings := {"trees": density, "bushes": density, "plants": density, "flowers": density, "grass": density, "wood": density}
				var reference := ExhaustiveFoliage.new()
				var optimized := OutOfBoundsFoliage.new()
				scenery.add_child(reference)
				scenery.add_child(optimized)
				await reference.populate(scenery, seed_value, season, settings)
				await optimized.populate(scenery, seed_value, season, settings)
				assert(reference.counts == optimized.counts)
				assert(reference.placements == optimized.placements and hash(reference.placements) == hash(optimized.placements), "foliage transforms/order/colors changed")
				assert(reference.ponds == optimized.ponds and reference.streams == optimized.streams)
				reference.free()
				optimized.free()
		assert(data.tiles == tiles and TestDungeonFactory.rng.state == rng_state)
	renderer.free()
	print("PASS: optimized foliage exactly matches exhaustive placement, colors, ponds and streams across two seeds, both seasons and zero/default/high density; distance sampling and gameplay RNG unchanged")
	quit()
