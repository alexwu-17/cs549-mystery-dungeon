extends SceneTree
## Out-of-bounds foliage: seasons per floor (summer kinds and meadow paint,
## winter snow, none), placement band and rim height, shade following the
## terrain, determinism, settings and rendering-only.
const Helper = preload("res://tests/round_test_helper.gd")

func _initialize() -> void: call_deferred("validate")


func foliage_of(renderer: DungeonRenderer) -> OutOfBoundsFoliage:
	if renderer.out_of_bounds_scenery == null: return null
	for child in renderer.out_of_bounds_scenery.get_children():
		if child is OutOfBoundsFoliage: return child
	return null


func signature(foliage: OutOfBoundsFoliage) -> Array:
	return [foliage.counts.duplicate(), foliage.placements[0], foliage.placements[foliage.placements.size() - 1]]


func render(renderer: DungeonRenderer, data: DungeonData, floor_number: int) -> OutOfBoundsFoliage:
	renderer.floor_number = floor_number
	assert(renderer.render_dungeon(data))
	return foliage_of(renderer)


func validate() -> void:
	TestDungeonFactory.rng.seed = 7
	var main = load("res://scenes/main/main.tscn").instantiate()
	main.regular_enemies_enabled = false
	root.add_child(main)
	Helper.complete_introduction(main)
	var renderer: DungeonRenderer = main.dungeon_renderer
	var data: DungeonData = main.dungeon
	var tiles: Dictionary = data.tiles.duplicate()
	var state: int = TestDungeonFactory.rng.state
	# Floor 1 (Main sets the floor number): summer foliage and meadow paint.
	assert(renderer.floor_number == 1 and renderer.floor_season() == OutOfBoundsFoliage.Season.SUMMER_SPRING)
	var foliage := foliage_of(renderer)
	var scenery := renderer.out_of_bounds_scenery
	assert(foliage != null and scenery.diagnostics.foliage == foliage.counts)
	for kind in ["trees", "bushes", "plants", "flowers", "grass"]: assert(foliage.counts[kind] > 50)
	assert(foliage.counts.logs > 0 and foliage.counts.stumps > 0)
	assert(scenery.material.get_shader_parameter("grass_amount") == 1.0 and scenery.material.get_shader_parameter("snow_amount") == 0.0)
	var instances := 0
	# Water (ponds, streams, ice) are plain meshes; count the MultiMesh instances.
	for node in foliage.get_children():
		if node is MultiMeshInstance3D: instances += node.multimesh.instance_count
	assert(instances == foliage.placements.size())
	for placement in foliage.placements:
		var t: Transform3D = placement[2]
		var distance := scenery.map_distance(t.origin.x, t.origin.z)
		assert(distance >= OutOfBoundsFoliage.NEAR - 0.001 and distance <= OutOfBoundsFoliage.FAR + 0.5)
		# Near the rim nothing (trees: barely anything) rises above map level.
		if distance < 3.0 and placement[0] != "grass" and placement[0] != "logs":
			var top: float = t.origin.y + 0.04 + foliage._mesh(placement[1]).get_aabb().end.y * t.basis.get_scale().y
			assert(top <= scenery.ground_level + (0.25 if placement[0] == "trees" else 0.0) + 0.01)
	# Stones never take the meadow paint.
	for child in scenery.get_children():
		if child is OutOfBoundsStones:
			for stone in child.placements: assert(stone[1].a == 0.0)
	# Foliage follows the terrain shade (it changes with the player's elevation).
	scenery.apply_shade(Color(0.3, 0.4, 0.5))
	var shade := scenery.current_shade()
	assert(foliage._grass_materials[0].get_shader_parameter("shade").is_equal_approx(Color(shade.r, shade.g, shade.b)))
	var entry: Array = foliage._materials[0]
	assert(entry[0].albedo_color.is_equal_approx(Color(entry[1].r * shade.r, entry[1].g * shade.g, entry[1].b * shade.b, 1.0)))
	# Same floor, same foliage; rendering never touches gameplay data or generation RNG.
	var first := signature(foliage)
	assert(signature(render(renderer, data, 1)) == first)
	assert(data.tiles == tiles and TestDungeonFactory.rng.state == state)
	# Floors 1-2 summer, 3-4 winter, 5-6 none, then the list repeats.
	assert(render(renderer, data, 2).season == OutOfBoundsFoliage.Season.SUMMER_SPRING)
	# Winter: the team's dead trees and pines, snowy stumps/logs, frozen ponds, no
	# plants/flowers/grass/bushes; snow instead of meadow paint; tree heights in range.
	foliage = render(renderer, data, 3)
	scenery = renderer.out_of_bounds_scenery
	assert(foliage.season == OutOfBoundsFoliage.Season.WINTER and foliage.counts.dead_trees > 30 and foliage.counts.pines > 30)
	for kind in ["trees", "bushes", "plants", "flowers", "grass"]: assert(foliage.counts[kind] == 0)
	for placement in foliage.placements:
		assert(placement[0] in ["dead_trees", "pines", "stumps", "logs"])
		if placement[0] == "stumps" or placement[0] == "logs": assert("Snow" in placement[1])
		if placement[0] == "dead_trees" or placement[0] == "pines":
			var height: float = foliage._mesh(placement[1]).get_aabb().size.y * placement[2].basis.get_scale().y
			assert(height >= renderer.winter_tree_min_height - 0.01 and height <= renderer.winter_tree_max_height + 0.01)
	assert(foliage.counts.ponds > 0 and renderer.snowfall != null and renderer.snowfall.visible)
	assert(scenery.material.get_shader_parameter("grass_amount") == 0.0 and scenery.material.get_shader_parameter("snow_amount") == 0.85)
	assert(render(renderer, data, 4).season == OutOfBoundsFoliage.Season.WINTER)
	# None: bare terrain, no snowfall; floor 7 repeats the list (summer).
	assert(render(renderer, data, 5) == null and render(renderer, data, 6) == null)
	assert(renderer.out_of_bounds_scenery.material.get_shader_parameter("grass_amount") in [null, 0.0])
	assert(not (is_instance_valid(renderer.snowfall) and renderer.snowfall.visible))
	assert(render(renderer, data, 7).season == OutOfBoundsFoliage.Season.SUMMER_SPRING)
	# Settings: density 0 removes a kind; disabled removes the node.
	renderer.out_of_bounds_grass_density = 0.0
	foliage = render(renderer, data, 1)
	assert(foliage.counts.grass == 0 and foliage.counts.trees > 50)
	renderer.out_of_bounds_grass_density = 1.0
	renderer.out_of_bounds_foliage_enabled = false
	assert(render(renderer, data, 1) == null)
	renderer.out_of_bounds_foliage_enabled = true
	assert(data.tiles == tiles and TestDungeonFactory.rng.state == state)
	print("PASS: out-of-bounds foliage follows the floor seasons (summer kinds and meadow paint, winter dead trees/pines in their height range with frozen ponds, snow and snowfall, none), stays in its band and under map level near the rim, follows the terrain shade, is deterministic, follows its settings and leaves gameplay data untouched")
	quit()
