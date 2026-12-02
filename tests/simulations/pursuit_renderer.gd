extends DungeonRenderer
## Skip presentation construction only; retain authoritative world/elevation helpers.
func render_dungeon(data: DungeonData, _preserve_terrain: bool = false, _structure_only: bool = false) -> bool:
	dungeon_data = data
	return true
func apply_fog(_reference_elevation: int = 0) -> void: pass
func update_occlusion(_camera: Camera3D,_tile: Vector2i,_points: Array[Vector3],_neighborhood: bool = false) -> void: pass
