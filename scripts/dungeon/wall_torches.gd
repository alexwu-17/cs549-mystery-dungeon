class_name WallTorches
extends Node3D
## Wall torches in rooms (the final floor's torch, flame and warm light) for
## floors with the "golden" mood. Rendering only: placed on existing room walls
## by a coordinate hash (never gameplay RNG). A torch shows once its tile is
## discovered; its flame and light burn only while its room is bright, so only
## the current room's few lights are on.

const TORCH: Mesh = preload("res://assets/environment/modular_dungeon/torch.obj")
## Roughly one torch per this many wall tiles along a wall.
const SPACING := 4
const MAX_PER_ROOM := 4
var torches: Array[Dictionary] = []


func build(renderer: DungeonRenderer, data: DungeonData) -> void:
	name = "WallTorches"
	var per_room: Dictionary = {}
	var used: Dictionary = {}
	for visual: Dictionary in renderer.fog_visuals:
		if not visual.get("wall", false): continue
		var tile: Vector2i = visual.tiles[0]
		var room := data.get_room_id(tile)
		if room < 0 or data.get_elevation(tile) != 0: continue
		# Which side of its tile the wall stands on, from the mesh's bounds.
		var mesh: MeshInstance3D = visual.mesh
		var box := mesh.global_transform * mesh.get_aabb()
		var offset := Vector2(box.get_center().x - tile.x, box.get_center().z - tile.y)
		if absf(offset.x) > 0.2 and absf(offset.y) > 0.2: continue # corner piece
		var side := Vector2i(signi(roundi(offset.x * 4.0)), 0) if absf(offset.x) > absf(offset.y) else Vector2i(0, signi(roundi(offset.y * 4.0)))
		# Walls whose inner face looks away from the camera (south) stay bare.
		if side == Vector2i.ZERO or side == Vector2i.DOWN: continue
		var along := tile.x if side.y != 0 else tile.y
		if posmod(along + posmod(renderer.floor_hash(Vector2i(room, side.x * 3 + side.y)), SPACING), SPACING) != 0: continue
		if int(per_room.get(room, 0)) >= MAX_PER_ROOM or used.has(tile): continue
		per_room[room] = int(per_room.get(room, 0)) + 1
		used[tile] = true
		var floor := renderer.get_entity_world_position(tile)
		var dir := Vector3(side.x, 0.0, side.y)
		_add(tile, floor + dir * 0.4 + Vector3.UP * minf(0.95, (box.end.y - floor.y) * 0.75), dir)


func _add(tile: Vector2i, anchor: Vector3, dir: Vector3) -> void:
	var torch := MeshInstance3D.new()
	torch.name = "WallTorch"
	torch.mesh = TORCH
	torch.position = anchor
	torch.scale = Vector3.ONE * 0.5
	torch.rotation.y = atan2(dir.x, dir.z) # Native +Z bracket faces the wall.
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.3, 0.16, 0.07)
	material.roughness = 0.9
	torch.material_override = material
	add_child(torch)
	var flame := AnimatedSprite3D.new()
	flame.name = "TorchFlame"
	flame.sprite_frames = FinalCorridorEnvironment._flame_frames()
	flame.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	flame.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	flame.shaded = false
	flame.pixel_size = 0.01
	flame.offset = Vector2(0, 34)
	flame.position = torch.transform * Vector3(0, 0.58, -0.05)
	add_child(flame)
	flame.play(&"burn")
	flame.frame = posmod(tile.x * 7 + tile.y * 13, 60)
	var light := OmniLight3D.new()
	light.name = "TorchLight"
	light.position = flame.position - dir * 0.25
	light.light_color = Color(1.0, 0.62, 0.28)
	light.light_energy = 1.4
	light.omni_range = 3.2
	light.shadow_enabled = false
	add_child(light)
	torches.append({"tile": tile, "torch": torch, "flame": flame, "light": light})


## Follows fog: torches appear once discovered, burn while their room is bright.
func update_fog(data: DungeonData) -> void:
	for t: Dictionary in torches:
		var lit := data.is_bright(t.tile)
		t.torch.visible = data.discovered_tiles.has(t.tile)
		t.flame.visible = lit
		t.light.visible = lit
