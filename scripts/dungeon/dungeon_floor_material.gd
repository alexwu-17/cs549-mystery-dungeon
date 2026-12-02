class_name DungeonFloorMaterial
extends RefCounted
## Shared, offline-baked maps. World XZ projection: 64 texels per gameplay tile.
const COLOR = preload("res://assets/environment/floors/limestone_color.png")
const NORMAL = preload("res://assets/environment/floors/limestone_normal.png")
static func configure(material: ShaderMaterial) -> void:
	material.set_shader_parameter("floor_stone", true)
	material.set_shader_parameter("floor_color_texture", COLOR)
	material.set_shader_parameter("floor_normal_texture", NORMAL)
	material.set_shader_parameter("roughness_value", 0.92)
	material.set_shader_parameter("specular_value", 0.15)
