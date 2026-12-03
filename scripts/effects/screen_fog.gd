class_name ScreenFog
extends CanvasLayer
## Cosmetic scene-wide haze. No terrain fields, discovery masks or depth reads.
const SHADER = preload("res://shaders/screen_fog.gdshader")
var material := ShaderMaterial.new()

func _init() -> void:
	name = "ScreenFog"
	layer = 0
	material.shader = SHADER

func _ready() -> void:
	var veil := ColorRect.new()
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.material = material
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
