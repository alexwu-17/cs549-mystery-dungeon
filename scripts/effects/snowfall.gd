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


func apply(settings: Dictionary) -> void:
	for parameter: String in settings:
		_material.set_shader_parameter(parameter, settings[parameter])


func shader_material() -> ShaderMaterial:
	return _material
