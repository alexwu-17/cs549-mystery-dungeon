extends Node2D
## Whole-sprite hopping motion for the legacy single-image characters.
var texture: Texture2D
var source: Rect2
var display_height: float = 130.0
var phase: float = 0.0


func configure(image: Texture2D) -> void:
	texture = image
	# Read once during setup, never during animation.
	var pixels: Image = image.get_image()
	pixels.convert(Image.FORMAT_RGBA8)
	var bytes: PackedByteArray = pixels.get_data()
	var left: int = pixels.get_width()
	var top: int = pixels.get_height()
	var right: int = -1
	var bottom: int = -1
	# Ignore faint background-removal residue when finding the actual feet.
	for y in range(pixels.get_height()):
		for x in range(pixels.get_width()):
			if bytes[(y * pixels.get_width() + x) * 4 + 3] > 127:
				left = mini(left, x)
				top = mini(top, y)
				right = maxi(right, x)
				bottom = maxi(bottom, y)
	source = Rect2(left, top, right - left + 1, bottom - top + 1)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func set_walk(time: float, height: float) -> void:
	display_height = height
	phase = time * TAU * 2.0
	queue_redraw()


func _draw() -> void:
	if texture == null or source.size.y <= 0.0:
		return
	var factor: float = display_height / source.size.y
	var width: float = source.size.x * factor
	var bob: float = -absf(sin(phase)) * display_height * 0.025
	draw_texture_rect_region(texture, Rect2(Vector2(-width * 0.5, -display_height + bob), Vector2(width, display_height)), source)
