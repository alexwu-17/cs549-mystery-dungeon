extends SceneTree
const Snapshots = preload("res://tests/validate_terraces.gd")
func _initialize() -> void: call_deferred("validate")
func foliage(renderer: DungeonRenderer) -> OutOfBoundsFoliage:
	for child in renderer.out_of_bounds_scenery.get_children():
		if child is OutOfBoundsFoliage: return child
	return null
func validate() -> void:
	TestDungeonFactory.rng.seed = 7
	var data := TestDungeonFactory.create_test_dungeon()
	data.update_fog(data.player_spawn)
	var before := Snapshots.snapshot(data)
	var state: int = TestDungeonFactory.rng.state
	var renderer := DungeonRenderer.new()
	root.add_child(renderer)
	assert(renderer.render_dungeon(data))
	var plants := foliage(renderer)
	assert(plants != null and plants.cliff_placements.size() > 20)
	var crevices := 0
	var normal_placements: Array = []
	var indices: Dictionary = {}
	for entry in plants.cliff_placements:
		indices[entry.placement_index] = true
		assert(entry.kind in ["grass","plants","flowers"])
		assert(entry.height > 0.1 and entry.height < 0.4)
		var p: Vector3 = entry.position
		assert(p.y+entry.height < 1.2)
		if entry.crevice:
			crevices += 1
			assert(p.y > 0.0 and p.y < 0.9)
		else:
			assert(not data.is_walkable(Vector2i(floori(p.x+0.5),floori(p.z+0.5))))
			assert(is_equal_approx(p.y,renderer.out_of_bounds_scenery.height_at(p.x,p.z)-0.015))
	for index in range(plants.placements.size()):
		if not indices.has(index): normal_placements.append(plants.placements[index])
	assert(crevices > 0)
	var signature: Array = plants.cliff_placements.duplicate(true)
	assert(renderer.render_dungeon(data))
	assert(foliage(renderer).cliff_placements == signature)
	renderer.cliff_base_flora_enabled = false
	assert(renderer.render_dungeon(data))
	assert(foliage(renderer).cliff_placements.is_empty())
	assert(foliage(renderer).placements == normal_placements)
	renderer.cliff_base_flora_enabled = true
	renderer.floor_number = 3
	assert(renderer.render_dungeon(data))
	assert(foliage(renderer).cliff_placements.is_empty())
	for placement in foliage(renderer).placements: assert(placement[0] not in ["grass","plants","flowers"])
	assert(before == Snapshots.snapshot(data) and TestDungeonFactory.rng.state == state)
	print("PASS: cliff flora ground/ledge placement, counts=",signature.size()," crevices=",crevices,"; deterministic, summer-only, reversible, ordinary scatter/topology/RNG unchanged")
	quit()
