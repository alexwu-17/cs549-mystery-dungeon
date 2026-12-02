class_name GroundMist
extends MeshInstance3D
## One continuous floor-owned atmosphere layer. No gameplay writes or runtime scans.
const SHADER = preload("res://shaders/ground_mist.gdshader")
var coverage: Image
var coverage_texture: ImageTexture
var bounds: Rect2i
var uploads: int = 0
var material := ShaderMaterial.new()
var surface: Image
var surface_texture: ImageTexture

func _init() -> void:
	name = "GroundMist"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material.shader = SHADER
	# After fading terrain (-2), before transparent sprites/effects (0 and up).
	material.render_priority = -1
	material_override = material

func build(main: Node3D, area: Rect2i) -> void:
	bounds = area
	coverage = Image.create(bounds.size.x,bounds.size.y,false,Image.FORMAT_L8)
	# Cosmetic atmosphere covers the floor independently of discovery tiles.
	# Feather only the outside of the floor-owned rectangle.
	for y in range(bounds.size.y):
		for x in range(bounds.size.x):
			var edge := minf(minf(x+0.5,bounds.size.x-x-0.5),minf(y+0.5,bounds.size.y-y-0.5))
			var amount := smoothstep(0.0,1.5,edge)
			coverage.set_pixel(x,y,Color(amount,amount,amount))
	coverage_texture = ImageTexture.create_from_image(coverage)
	material.set_shader_parameter("coverage_mask",coverage_texture)
	material.set_shader_parameter("mask_origin",Vector2(bounds.position))
	material.set_shader_parameter("mask_size",Vector2(bounds.size))
	# R = local ground height, G/B = ramp slope in X/Z. One texel per tile;
	# the shader evaluates the ramp continuously inside that tile.
	surface = Image.create(bounds.size.x,bounds.size.y,false,Image.FORMAT_RGBAF)
	var low := 0.0
	var high := 0.0
	var renderer: DungeonRenderer = main.dungeon_renderer
	for y in range(bounds.size.y):
		for x in range(bounds.size.x):
			var tile := bounds.position+Vector2i(x,y)
			var height := 0.1
			var slope := Vector2.ZERO
			if main.dungeon.is_walkable(tile):
				height = renderer.get_entity_world_position(tile).y
				if main.dungeon.ramp_tiles.has(tile):
					var ramp: Dictionary = main.dungeon.ramp_tiles[tile]
					var direction: Vector2i = main.dungeon.ramp_segments[ramp.segment].direction
					slope = Vector2(direction)*DungeonData.ELEVATION_HEIGHT/3.0
				elif main.dungeon.legacy_ramp and main.dungeon.get_tile(tile) == DungeonData.TileType.RAMP:
					slope = Vector2(DungeonData.ELEVATION_HEIGHT,0)
			elif is_instance_valid(renderer.out_of_bounds_scenery):
				height = renderer.out_of_bounds_scenery.height_at(tile.x,tile.y)
			elif is_instance_valid(renderer.cave_background) and renderer.cave_background.ground_surface != null and renderer.cave_background.ground_surface.cells.has(tile):
				height = renderer.cave_background.ground_surface.plateau_height(tile)
			surface.set_pixel(x,y,Color(height,slope.x,slope.y,1))
			low = minf(low,height)
			high = maxf(high,height)
	surface_texture = ImageTexture.create_from_image(surface)
	material.set_shader_parameter("surface_field",surface_texture)
	var quad := QuadMesh.new()
	quad.size = Vector2(2,2)
	mesh = quad
	# Clip-space vertices cover the view. World bounds keep normal frustum culling
	# valid while the camera follows the dungeon; no per-frame CPU updates.
	custom_aabb = AABB(Vector3(bounds.position.x-0.5,low-2,bounds.position.y-0.5),Vector3(bounds.size.x,high-low+5,bounds.size.y))
	uploads += 1

func refresh(_data: DungeonData) -> void:
	# Kept for SunlightAtmosphere's visibility refresh contract. Atmospheric fog
	# no longer changes by discovery tile, so the static field needs no upload.
	pass
