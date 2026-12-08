extends Node2D
## Native right-facing Walk frames, driven by the credits audio clock.
const Library = preload("res://scripts/effects/pokemon_sprite_library.gd")
var clip: Dictionary
var frame_index: int = 0
var reference_height: float = 1.0
var display_height: float = 110.0
var species_name: String
var width_ratio: float = 1.0
var clips: Dictionary
var action: String = "Walk"
var direction_row: int = 2
var profile: PokemonSpriteProfile


func configure(species: String) -> void:
	species_name = species
	profile = load("res://config/pokemon_" + species.to_lower() + ".tres")
	var names: Array = ["Walk", "Idle", "Pose"] if species in ["Turtwig", "Piplup", "Chimchar"] else ["Walk"]
	clips = Library.load_species(profile.directory, names)
	clip = clips.Walk
	# One common world-to-screen scale, preserving each game's pixel_size.
	# Equalizing silhouette height made short, wide species such as Bidoof huge.
	var baseline: Dictionary = Library.load_species("res://assets/sprites/pokemon/Chimchar", ["Walk"]).Walk
	var base_height: float = 1.0
	for frame in baseline.rows[2]:
		var bounds: Rect2i = frame.texture.get_meta("pokemon_opaque_rect")
		base_height = maxf(base_height, bounds.size.y)
	reference_height = base_height * 0.04 / profile.pixel_size
	for frame in clip.rows[2]:
		var bounds: Rect2i = frame.texture.get_meta("pokemon_opaque_rect")
		width_ratio = maxf(width_ratio, bounds.size.x / reference_height)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func set_walk(time: float, height: float) -> void:
	action = "Walk"
	direction_row = 2
	clip = clips.Walk
	_sample(time, height, true)


func set_front(time: float, height: float, posing: bool) -> void:
	action = "Pose" if posing else "Idle"
	direction_row = 0
	clip = clips[action]
	_sample(time, height, not posing)


func _sample(time: float, height: float, looping: bool) -> void:
	display_height = height
	var remainder: float = fposmod(time, clip.total) if looping else clampf(time, 0.0, clip.total - 0.00001)
	frame_index = 0
	while frame_index < clip.durations.size() - 1 and remainder >= float(clip.durations[frame_index]):
		remainder -= float(clip.durations[frame_index])
		frame_index += 1
	queue_redraw()


func _draw() -> void:
	if clip.is_empty():
		return
	var texture: Texture2D = clip.rows[direction_row][frame_index].texture
	var bounds: Rect2i = texture.get_meta("pokemon_opaque_rect")
	var factor: float = display_height / reference_height
	var origin := -Vector2(bounds.get_center().x, bounds.end.y) * factor
	draw_texture_rect(texture, Rect2(origin, texture.get_size() * factor), false)
