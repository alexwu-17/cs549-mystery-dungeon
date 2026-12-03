class_name Snowfall
extends CanvasLayer
## Light falling snow over the screen on winter floors: one full-screen shader
## (shaders/snowfall.gdshader), under the HUD and the floor fade. Presentation
## only; no gameplay, input or per-frame CPU work. Settings come from
## DungeonRenderer ("Winter snowfall") and apply live.

const SHADER := preload("res://shaders/snowfall.gdshader")
var _rect: ColorRect
var _material: ShaderMaterial


func _init() -> void:
	name = "Snowfall"
	layer = 0
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_rect = ColorRect.new()
	_rect.name = "Flakes"
	_rect.material = _material
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)


## World point that was at the centre of the screen last frame.
var _anchor := Vector3.INF
var _scroll := Vector2.ZERO


## Keeps the snow anchored to the world: measures where last frame's centre
## point now appears on screen and scrolls the flakes by the same amount.
func _process(_delta: float) -> void:
	if not visible: return
	var camera := get_viewport().get_camera_3d()
	if camera == null: return
	var size := get_viewport().get_visible_rect().size
	if size.y <= 0.0: return
	var centre := size * 0.5
	if _anchor != Vector3.INF and not camera.is_position_behind(_anchor):
		var moved := camera.unproject_position(_anchor) - centre
		# Ignore jumps (new floor, teleport): those are not camera motion.
		if moved.length() < size.y * 0.5:
			_scroll += moved * (1080.0 / size.y)
			_material.set_shader_parameter("scroll", _scroll)
	# The presentation camera keeps the followed sprite at `follow_distance`
	# straight ahead, at the centre of the screen.
	var distance: float = camera.get("follow_distance") if camera.get("follow_distance") != null else 12.8
	_anchor = camera.project_ray_origin(centre) + camera.project_ray_normal(centre) * distance


## Reuses this world-anchored screen overlay for another effect (summer pollen
## and fireflies): its shader takes the same `scroll` uniform.
func set_overlay_shader(shader: Shader, node_name: String) -> void:
	name = node_name
	_rect.name = node_name + "Layer"
	_material.shader = shader


func apply(settings: Dictionary) -> void:
	for parameter: String in settings:
		_material.set_shader_parameter(parameter, settings[parameter])


func shader_material() -> ShaderMaterial:
	return _material
