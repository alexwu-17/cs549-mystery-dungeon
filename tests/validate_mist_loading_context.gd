extends SceneTree
## Atmosphere must not cache heights from the previous/partly built floor.
class PlayerStub extends Node3D:
	var grid_position := Vector2i.ZERO
class Fixture extends Node3D:
	var dungeon: DungeonData
	var dungeon_renderer: DungeonRenderer
	var player: PlayerStub
	var loading_floor := true
	var game_mode := GameModeConfig.Mode.INFINITE
	var floor_number := 3
	var use_elevation_test := false

func _initialize() -> void: call_deferred("run")
func run() -> void:
	var main := Fixture.new()
	main.dungeon_renderer = DungeonRenderer.new()
	main.player = PlayerStub.new()
	var old := DungeonData.new()
	var fresh := DungeonData.new()
	for x in range(-2,3):
		old.set_tile(Vector2i(x,0),DungeonData.TileType.CORRIDOR,1 if x == 0 else 0)
		fresh.set_tile(Vector2i(x,0),DungeonData.TileType.CORRIDOR,1)
	fresh.map_bounds = Rect2i(-3,-3,7,7)
	main.dungeon_renderer.dungeon_data = old
	main.dungeon = fresh
	var atmosphere := SunlightAtmosphere.new()
	atmosphere.main = main
	atmosphere.ground_mist = GroundMist.new()
	atmosphere.mist_material = ShaderMaterial.new()
	atmosphere.mist_material.shader = SunlightAtmosphere.FOG_SHADER
	atmosphere.mesh_effect = MeshInstance3D.new()
	atmosphere.mist = FogVolume.new()
	atmosphere._update_context()
	if atmosphere.ground_mist.uploads != 0:
		var field: Image = atmosphere.ground_mist.surface
		var origin: Vector2i = atmosphere.ground_mist.bounds.position
		print("STALE MIST: old floor heights=",field.get_pixelv(Vector2i.ZERO-origin).r,", ",field.get_pixelv(Vector2i.RIGHT-origin).r,"; both new bridge tiles should be 3.1")
		push_error("Atmosphere baked and cached the new floor before its renderer was ready")
		quit(1)
		return
	# Even after structure is assigned, terrain/scenery stages are still pending.
	main.dungeon_renderer.dungeon_data = fresh
	atmosphere._update_context()
	assert(atmosphere.ground_mist.uploads == 0)
	main.loading_floor = false
	atmosphere._update_context()
	assert(atmosphere.ground_mist.uploads == 1)
	# Seasonal lowland strength is independent of base/finale mist opacity.
	atmosphere.ground_mist.material.set_shader_parameter("opacity",0.234)
	for floor_index in [1,3]:
		var next := DungeonData.new()
		for tile: Vector2i in fresh.tiles: next.set_tile(tile,DungeonData.TileType.CORRIDOR,1)
		next.map_bounds = fresh.map_bounds
		main.dungeon = next
		main.dungeon_renderer.dungeon_data = next
		main.dungeon_renderer.floor_number = floor_index
		main.floor_number = floor_index
		atmosphere._update_context()
		assert(is_equal_approx(atmosphere.ground_mist.material.get_shader_parameter("lowland_opacity_scale"),0.5 if floor_index == 1 else 1.0))
		assert(is_equal_approx(atmosphere.ground_mist.material.get_shader_parameter("opacity"),0.234))
	for tile: Vector2i in fresh.tiles:
		assert(is_equal_approx(atmosphere.ground_mist.surface.get_pixelv(tile-atmosphere.ground_mist.bounds.position).r,3.1))
	atmosphere._update_context()
	assert(atmosphere.ground_mist.uploads == 3) # Exactly one bake per completed floor.
	atmosphere.mesh_effect.free()
	atmosphere.mist.free()
	atmosphere.ground_mist.free()
	atmosphere.free()
	main.dungeon_renderer.free()
	main.player.free()
	main.free()
	print("PASS: mist waits for complete floors, correct bridge heights, one upload per floor, seasonal lowland scope")
	quit()
