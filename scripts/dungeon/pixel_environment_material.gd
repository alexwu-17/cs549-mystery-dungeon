class_name PixelEnvironmentMaterial
extends RefCounted
## Optional presentation only. No changes to source meshes/materials or gameplay RNG.
const GENERIC = preload("res://shaders/pixel_asset.gdshader")
const LIGHT = preload("res://shaders/pixel_environment_light.gdshader")
const FADE = preload("res://shaders/pixel_environment_wall.gdshader")
const WINTER_BARK = preload("res://shaders/pixel_winter_bark.gdshader")
const OOB_STONE = preload("res://shaders/pixel_oob_stone.gdshader")
const BARK = preload("res://assets/environment/pixel_detail/bark.png")
const LEAVES = preload("res://assets/environment/pixel_detail/leaves.png")
const ROCK = preload("res://assets/environment/pixel_detail/rock.png")
const WOOD = preload("res://assets/environment/pixel_detail/wood.png")
static func configure(material: ShaderMaterial, kind: int) -> void:
	material.set_shader_parameter("asset_kind",kind)
	material.set_shader_parameter("asset_detail",[BARK,LEAVES,ROCK,WOOD][kind-1])
static func create(base: Color, kind: int, vertex := true, center := Vector3.ZERO) -> ShaderMaterial:
	var result := ShaderMaterial.new()
	result.shader = GENERIC
	result.set_shader_parameter("base_color",TerrainVisibilityMaterial.linear_color(base))
	result.set_shader_parameter("vertex_tint",vertex)
	result.set_shader_parameter("asset_local_center",center)
	configure(result,kind)
	return result
static func foliage_kind(file: String, surface_name: String) -> int:
	if file.begins_with("Grass") or file.begins_with("Plant") or file.begins_with("Flowers") or file.begins_with("Pine_") or file.begins_with("DeadTree"): return 0
	if file.begins_with("WoodLog") and surface_name == "Wood": return 4
	if surface_name == "Wood" or (file.begins_with("BirchTree") and surface_name == "White"): return 1
	if surface_name in ["Rock"]: return 3
	if surface_name in ["Green","DarkGreen"] and ("Tree" in file or "Bush" in file or "Willow" in file): return 2
	if surface_name in ["Green","DarkGreen"] and "Rock" in file: return 2
	return 0

static func winter_bark(original: ShaderMaterial, pine: bool) -> ShaderMaterial:
	var result: ShaderMaterial = original.duplicate()
	result.shader = WINTER_BARK
	result.set_shader_parameter("pixel_bark_base",Vector3(0.26462,0.09996,0.05684) if pine else Vector3(0.05415,0.04728,0.05288))
	configure(result,1)
	return result
static func oob_stone(original: ShaderMaterial) -> ShaderMaterial:
	var result: ShaderMaterial = original.duplicate()
	result.shader = OOB_STONE
	configure(result,3)
	return result
