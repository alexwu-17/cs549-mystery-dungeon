extends SceneTree
const Snapshots = preload("res://tests/validate_terraces.gd")
class Fixture extends Node3D:
	var dungeon: DungeonData
	var dungeon_renderer: DungeonRenderer
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var fixture := Fixture.new()
	fixture.dungeon = DungeonData.new()
	fixture.dungeon_renderer = DungeonRenderer.new()
	fixture.dungeon_renderer.dungeon_data = fixture.dungeon
	root.add_child(fixture)
	fixture.add_child(fixture.dungeon_renderer)
	var data := fixture.dungeon
	for y in range(-4,5):
		for x in range(-4,5): data.set_tile(Vector2i(x,y),DungeonData.TileType.FLOOR,1 if x > 0 else 0)
	data.add_ramp(Vector2i(-2,0),Vector2i.RIGHT,0)
	data.update_fog(Vector2i(-4,-4))
	var snapshot := Snapshots.snapshot(data)
	var state: int = TestDungeonFactory.rng.state
	var mist := GroundMist.new()
	fixture.add_child(mist)
	mist.build(fixture,Rect2i(-6,-6,13,13))
	assert(mist.mesh.get_faces().size() == 6 and mist.mesh.get_surface_count() == 1)
	assert(mist.material.render_priority > TerrainVisibilityMaterial.FADE_RENDER_PRIORITY and mist.material.render_priority < 0)
	assert(mist.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	for tile: Vector2i in data.tiles:
		assert(mist.coverage.get_pixelv(tile-mist.bounds.position).r > 0.99,"Fog must cover both known and unknown floor")
		var value := mist.surface.get_pixelv(tile-mist.bounds.position)
		assert(is_equal_approx(value.r,fixture.dungeon_renderer.get_entity_world_position(tile).y))
		if data.ramp_tiles.has(tile): assert(is_equal_approx(value.g,1.0) and value.b == 0.0)
		else: assert(value.g == 0.0 and value.b == 0.0)
	var mask := mist.coverage.get_data()
	var uploads := mist.uploads
	var mesh_id := mist.mesh.get_instance_id()
	for i in range(4): mist.refresh(data)
	assert(mist.uploads == uploads and mist.mesh.get_instance_id() == mesh_id)
	assert(Snapshots.snapshot(data) == snapshot and state == TestDungeonFactory.rng.state)
	data.update_fog(Vector2i(4,4))
	mist.refresh(data)
	assert(mask == mist.coverage.get_data() and uploads == mist.uploads,"Discovery must not cut atmospheric fog into grid patches")
	fixture.free()
	print("PASS: continuous two-triangle mist, floor-wide known/unknown coverage, lower/upper/ramp field, static reuse, unchanged gameplay/RNG")
	quit()
