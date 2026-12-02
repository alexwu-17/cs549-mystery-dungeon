class_name LoadingIndicator
extends Control
## Loading screen shown on the floor introduction's black overlay while a floor
## is generated: running Pikachu, a progress bar and the floor being loaded ("Floor 3",
## "Floor 5 - Cavern Depths", "Tutorial"). It replaces the floor title card.
## Main drives it through start(), set_progress() and stop(); it animates
## whenever the main thread gets a frame (between load stages).
## Presentation only: no gameplay, input or generation effect.

const RUNNING := preload("res://assets/ui/loading/pikachu_running.png")
const EYE_SHADER := preload("res://shaders/loading_pikachu.gdshader")
const FRAME_SIZE := Vector2i(450, 321)
const POSES := 4
## Twice the GIF's original speed, in real time independently of Engine.time_scale.
const POSE_SECONDS := 0.035
const RUNNING_SCALE := 0.5
## Exact enclosed transparent eye highlights in each source GIF frame.
const EYE_RECTS := [Rect2i(371,197,6,6), Rect2i(382,163,6,6), Rect2i(399,146,6,6), Rect2i(382,191,6,6)]
const BAR_SIZE := Vector2(320, 8)

var _frames: Array[AtlasTexture] = []
var _head: TextureRect
var _eye_material: ShaderMaterial
var _pose := -1
var _caption: Label
var _bar_fill: ColorRect
var _target := 0.0
var _shown := 0.0
var _started_msec := 0


func _ready() -> void:
	name = "LoadingIndicator"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Keep the GIF's shared canvas/origin: per-frame tight crops would make the
	# run cycle jump around. Godot imports the unpacked atlas, not the GIF.
	for pose in range(POSES):
		var frame := AtlasTexture.new()
		frame.atlas = RUNNING
		frame.region = Rect2(Vector2i(pose * FRAME_SIZE.x, 0), FRAME_SIZE)
		_frames.append(frame)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 14)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.add_child(column)
	_head = TextureRect.new()
	_head.texture = _frames[0]
	_eye_material = ShaderMaterial.new()
	_eye_material.shader = EYE_SHADER
	_head.material = _eye_material
	_head.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_head.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_head.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_head.custom_minimum_size = (Vector2(FRAME_SIZE) * RUNNING_SCALE).round()
	_head.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_head)
	var bar := ColorRect.new()
	bar.color = Color(1, 1, 1, 0.18)
	bar.custom_minimum_size = BAR_SIZE
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(bar)
	_bar_fill = ColorRect.new()
	_bar_fill.color = Color(0.98, 0.84, 0.25)
	_bar_fill.size = Vector2(0, BAR_SIZE.y)
	bar.add_child(_bar_fill)
	_caption = _label(22, Color(1, 1, 1, 0.9))
	column.add_child(_caption)
	hide()
	set_process(false)


func _label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	label.add_theme_constant_override("outline_size", 4)
	return label


## Shows the screen with `caption` (the floor being loaded) under the bar.
func start(caption: String) -> void:
	_target = 0.0
	_shown = 0.0
	_started_msec = Time.get_ticks_msec()
	_pose = -1
	_caption.text = caption
	show()
	set_process(true)
	_process(0.0)


## Moves the bar toward `fraction` (0-1); a negative fraction nudges it a little
## further within the current stage. `stage` names the load step for callers
## and debugging; it is not displayed.
func set_progress(_stage: String, fraction: float) -> void:
	_target = clampf(fraction, _target, 1.0) if fraction >= 0.0 else minf(_target + 0.03, 0.95)
	_process(0.0)


func stop() -> void:
	hide()
	set_process(false)


## Seconds since start(), in real time.
func elapsed() -> float:
	return (Time.get_ticks_msec() - _started_msec) / 1000.0


func progress() -> float:
	return _target


func _process(_delta: float) -> void:
	var seconds := elapsed()
	_set_pose(int(seconds / POSE_SECONDS) % POSES)
	# Ease the bar toward its target; frames can be far apart while loading.
	_shown = lerpf(_shown, _target, 0.5) if absf(_target - _shown) > 0.002 else _target
	_bar_fill.size = Vector2(BAR_SIZE.x * _shown, BAR_SIZE.y)


func _set_pose(pose: int) -> void:
	if pose == _pose: return
	_pose = pose
	_head.texture = _frames[pose]
	var eye: Rect2i = EYE_RECTS[pose]
	eye.position.x += pose * FRAME_SIZE.x
	_eye_material.set_shader_parameter("eye_white_rect",Vector4(eye.position.x,eye.position.y,eye.end.x,eye.end.y))
