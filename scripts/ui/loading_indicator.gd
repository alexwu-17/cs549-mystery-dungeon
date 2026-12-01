class_name LoadingIndicator
extends Control
## Loading screen shown on the floor introduction's black overlay while a floor
## is generated: Pikachu's head looking around (the eight poses of its Head
## animation, cycled), "Loading" with animated dots, a progress bar and the
## current stage. Main drives it through start(), set_progress() and stop();
## it animates whenever the main thread gets a frame (between load stages).
## Presentation only: no gameplay, input or generation effect.

const HEAD := preload("res://assets/sprites/pokemon/Pikachu/Head-Anim.png")
const FRAME_SIZE := Vector2i(24, 48)
const POSES := 8
## Seconds per head pose (real time, independent of Engine.time_scale).
const POSE_SECONDS := 0.11
const HEAD_SCALE := 5.0
const BAR_SIZE := Vector2(320, 8)

var _frames: Array[AtlasTexture] = []
var _head: TextureRect
var _title: Label
var _stage: Label
var _bar_fill: ColorRect
var _target := 0.0
var _shown := 0.0
var _started_msec := 0


func _ready() -> void:
	name = "LoadingIndicator"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# One crop for every pose: the union of their opaque pixels, so the head
	# turns in place instead of jumping around.
	var image := HEAD.get_image()
	var crop := Rect2i()
	for pose in range(POSES):
		var used := image.get_region(Rect2i(0, pose * FRAME_SIZE.y, FRAME_SIZE.x, FRAME_SIZE.y)).get_used_rect()
		crop = used if crop.size == Vector2i.ZERO else crop.merge(used)
	for pose in range(POSES):
		var frame := AtlasTexture.new()
		frame.atlas = HEAD
		frame.region = Rect2(crop.position + Vector2i(0, pose * FRAME_SIZE.y), crop.size)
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
	_head.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_head.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_head.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_head.custom_minimum_size = Vector2(crop.size) * HEAD_SCALE
	_head.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_head)
	_title = _label(28, Color(1, 1, 1))
	column.add_child(_title)
	var bar := ColorRect.new()
	bar.color = Color(1, 1, 1, 0.18)
	bar.custom_minimum_size = BAR_SIZE
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(bar)
	_bar_fill = ColorRect.new()
	_bar_fill.color = Color(0.98, 0.84, 0.25)
	_bar_fill.size = Vector2(0, BAR_SIZE.y)
	bar.add_child(_bar_fill)
	_stage = _label(16, Color(1, 1, 1, 0.65))
	column.add_child(_stage)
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


func start(stage: String = "Generating the dungeon") -> void:
	_target = 0.0
	_shown = 0.0
	_started_msec = Time.get_ticks_msec()
	_stage.text = stage
	show()
	set_process(true)
	_process(0.0)


## Moves the bar toward `fraction` (0-1). A negative fraction nudges it a little
## further within the current stage; an empty stage keeps the current text.
func set_progress(stage: String, fraction: float) -> void:
	if not stage.is_empty(): _stage.text = stage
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
	_head.texture = _frames[int(seconds / POSE_SECONDS) % POSES]
	_title.text = "Loading" + ".".repeat(int(seconds / 0.35) % 4)
	# Ease the bar toward its target; frames can be far apart while loading.
	_shown = lerpf(_shown, _target, 0.5) if absf(_target - _shown) > 0.002 else _target
	_bar_fill.size = Vector2(BAR_SIZE.x * _shown, BAR_SIZE.y)
