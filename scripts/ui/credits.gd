extends Control
## Standalone preview: run scenes/ui/credits.tscn with F6.
## Sequence time zero follows the musical black-screen opening.
signal finished

const Walker = preload("res://scripts/ui/credits_walker.gd")
const PokemonWalker = preload("res://scripts/ui/credits_pokemon_walker.gd")
const POKEMON_CASTS = [
	["Stunky", "Glameow", "Mankey", "Vulpix", "Psyduck", "Tangela", "Bidoof", "Pikachu"],
	["Spiritomb", "Riolu", "Budew", "Gible", "Feebas", "Drapion"],
	["Turtwig", "Piplup", "Chimchar"],
]
const LEGACY_CAST = [
	preload("res://assets/credits/legacy_sprites/pixel_swordsman_sprite.png"),
	preload("res://assets/credits/legacy_sprites/pixel_skeleton_sprite.png"),
	preload("res://assets/credits/legacy_sprites/alien_sprite.png"),
]
const SECOND_CAST = [
	preload("res://assets/credits/legacy_sprites/sowrdsman_sprite.png"),
	preload("res://assets/credits/legacy_sprites/skeleton_sprite.png"),
	preload("res://assets/credits/legacy_sprites/minotaur_sprite.png"),
]

@export_range(0.0, 5.0) var black_lead_in: float = 0.0
@export_range(0.0, 10.0) var visual_delay: float = 1.0
@export_range(0.0, 5.0) var music_fade_in: float = 0.5
@export_multiline var credits_text: String = ""
@export var music_volume_db: float = 0.0
## Image bounds as a fraction of screen width and height.
@export_range(0.1, 0.7) var slide_screen_fraction: float = 0.42
@export_range(0.1, 2.0) var slide_fade_seconds: float = 0.9

var slide_views: Array[TextureRect] = []
var legacy_walkers: Array[Node2D] = []
var second_walkers: Array[Node2D] = []
var pokemon_groups: Array = []

var duration: float = 0.0
var elapsed: float = 0.0
var started: bool = false
var completed: bool = false
var ending: bool = false
var ending_elapsed: float = 0.0


func _ready() -> void:
	# Duplicate so preview settings never change the imported shared resource.
	$Music.stream = $Music.stream.duplicate()
	$Music.stream.loop = false
	duration = $Music.stream.get_length()
	$Content/Text.text = "[center]" + credits_text + "[/center]"
	$Content.hide()
	$Music.finished.connect(_begin_outro)
	# Authored image keys remain editable in the scene's AnimationPlayer.
	# Only the audio clock advances this player. Automatic processing can cross
	# a slide boundary ahead of the audio seek and then jump back every frame.
	$Timeline.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	$Timeline.get_animation("sequence").length = duration
	# Keep the authored texture keys as the editable schedule. Two presentation
	# views allow the outgoing and incoming images to coexist during a fade.
	$Content/BackgroundImages.hide()
	for slot in range(2):
		var view := TextureRect.new()
		view.name = "Slide%d" % slot
		view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		view.hide()
		$Content.add_child(view)
		$Content.move_child(view, 1 + slot)
		slide_views.append(view)
	for image in LEGACY_CAST:
		var walker := Walker.new()
		walker.configure(image)
		walker.hide()
		$Content/SpriteParade.add_child(walker)
		legacy_walkers.append(walker)
	for image in SECOND_CAST:
		var walker := Walker.new()
		walker.configure(image)
		walker.hide()
		$Content/SpriteParade.add_child(walker)
		second_walkers.append(walker)
	second_walkers[2].scale = Vector2(2.0, 2.0)
	legacy_walkers[2].scale = Vector2(2.0, 2.0)
	for cast in POKEMON_CASTS:
		var group: Array[Node2D] = []
		for species in cast:
			var walker := PokemonWalker.new()
			walker.configure(species)
			walker.hide()
			$Content/SpriteParade.add_child(walker)
			group.append(walker)
		pokemon_groups.append(group)


func _process(delta: float) -> void:
	if completed:
		return
	if ending:
		_advance_outro(delta)
		return
	elapsed += delta
	if not started:
		if elapsed < black_lead_in:
			return
		started = true
		elapsed = 0.0
		$Music.volume_db = -80.0 if music_fade_in > 0.0 else music_volume_db
		$Music.play()
		$Timeline.play("sequence")
		$Timeline.seek(0.0, true)
		_update_visuals(0.0)
		return
	# Audio is the clock for visuals; the song's finished signal owns completion.
	var song_time: float = maxf(0.0, $Music.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency())
	_update_visuals(song_time)
	var fade: float = 1.0 if music_fade_in <= 0.0 else clampf(song_time / music_fade_in, 0.0, 1.0)
	$Music.volume_db = music_volume_db + linear_to_db(maxf(fade, 0.0001))


func _update_visuals(song_time: float) -> void:
	$Content.visible = song_time >= visual_delay
	if song_time < visual_delay:
		return
	var visual_time: float = song_time - visual_delay
	$Timeline.seek(visual_time, true)
	_update_slides(visual_time)
	_update_parade(visual_time)
	_update_pokemon_parade(visual_time)
	$Content/Text.size.x = size.x / 3.0
	$Content/Text.position.x = size.x / 3.0
	var text_height: float = $Content/Text.get_content_height()
	$Content/Text.size.y = text_height
	var text_end: float = duration - 9.0
	$Content/Text.visible = song_time < text_end
	$Content/Text.position.y = lerpf(size.y, -text_height, clampf(visual_time / (text_end - visual_delay), 0.0, 1.0))
	$ThankYou.visible = song_time >= text_end
	$ThankYou.modulate.a = clampf((song_time - text_end) / 0.5, 0.0, 1.0)


func _update_slides(song_time: float) -> void:
	var sequence: Animation = $Timeline.get_animation("sequence")
	var count: int = sequence.track_get_key_count(0) - 1
	var image_end: float = sequence.track_get_key_time(0, count)
	for view in slide_views:
		view.hide()
	for index in range(count):
		var start: float = sequence.track_get_key_time(0, index)
		var next: float = sequence.track_get_key_time(0, index + 1)
		var fade: float = minf(slide_fade_seconds, (next - start) * 0.45)
		var end: float = minf(next + fade, image_end)
		if song_time < start or song_time >= end:
			continue
		var view: TextureRect = slide_views[index % 2]
		view.texture = sequence.track_get_key_value(0, index)
		# Reduce the former slide bounds by 30%, then fit wide images inside
		# their side column so the middle third stays completely clear.
		var image_size: Vector2 = view.texture.get_size()
		var bounds := Vector2(minf(size.x * slide_screen_fraction, size.x * 0.30), size.y * slide_screen_fraction)
		view.size = image_size * minf(bounds.x / image_size.x, bounds.y / image_size.y)
		var progress: float = clampf((song_time - start) / (end - start), 0.0, 1.0)
		var from_left: bool = index % 2 == 0
		var available: float = maxf(0.0, 1.0 / 3.0 - view.size.x / size.x - 0.012)
		var outer: float = minf(available * 0.3, 0.006 + 0.003 * (index % 3))
		var drift: float = minf(0.018, available - outer)
		var inset: float = outer + drift * progress
		var x: float = inset if from_left else 1.0 - view.size.x / size.x - inset
		var y: float = 0.06 + 0.065 * ((index * 3) % 5)
		view.position = size * Vector2(x, y)
		view.modulate.a = minf(smoothstep(0.0, fade, song_time - start), smoothstep(0.0, fade, end - song_time))
		view.show()


func _update_parade(song_time: float) -> void:
	var sequence: Animation = $Timeline.get_animation("sequence")
	# Let the first cast finish midway through first_3d_gameplay.
	var deadline: float = lerpf(sequence.track_get_key_time(0, 4), sequence.track_get_key_time(0, 5), 0.5)
	var spacing: float = sequence.track_get_key_time(0, 3) * 0.11
	var travel: float = deadline - spacing * 2.0 - 0.25
	var height: float = size.y * 0.12
	# Both casts use identical offscreen clearance and travel time, so their
	# speed is identical even when their textures have different proportions.
	var margin: float = height
	for walker in legacy_walkers + second_walkers:
		margin = maxf(margin, height * walker.scale.x * maxf(1.0, walker.source.size.x / walker.source.size.y))
	_update_walker_group(legacy_walkers, song_time, spacing, travel, margin)
	var second_start: float = sequence.track_get_key_time(0, 5)
	_update_walker_group(second_walkers, song_time - second_start, spacing, travel, margin)


func _update_walker_group(walkers: Array[Node2D], song_time: float, spacing: float, travel: float, margin: float) -> void:
	var height: float = size.y * 0.12
	for index in range(walkers.size()):
		var walker: Node2D = walkers[index]
		var local_time: float = song_time - spacing * index
		walker.visible = local_time >= 0.0 and local_time < travel
		if not walker.visible:
			continue
		walker.position = Vector2(lerpf(-margin, size.x + margin, local_time / travel), 160.0 - size.y * 0.025)
		walker.set_walk(local_time * 0.65, height)


func _update_pokemon_parade(visual_time: float) -> void:
	var sequence: Animation = $Timeline.get_animation("sequence")
	# The first two phases include their named last slide. Starters enter as
	# final_1 fades out, then gather at center for the remainder of the song.
	var boundaries := [12, 16, 20, 23]
	var spacing: float = 1.0
	var travel: float = INF
	for phase in range(3):
		var window: float = sequence.track_get_key_time(0, boundaries[phase + 1]) - sequence.track_get_key_time(0, boundaries[phase])
		travel = minf(travel, window - spacing * (pokemon_groups[phase].size() - 1) - 0.25)
	var height: float = size.y * 0.105
	var margin: float = height
	for group in pokemon_groups:
		for walker in group:
			# Retain the existing offscreen route so resizing Drapion does not
			# change the parade speed or starter arrival/pose timing.
			var size_multiplier: float = 2.0 if walker.species_name == "Drapion" else 1.0
			margin = maxf(margin, walker.width_ratio * height * size_multiplier)
	var speed: float = (size.x + margin * 2.0) / travel
	# visual_time excludes the opening delay; the finale cue follows the song.
	var pose_start: float = duration - visual_delay - 5.0
	for phase in range(3):
		var start: float = sequence.track_get_key_time(0, boundaries[phase])
		if phase == 2:
			start = sequence.track_get_key_time(0, 21)
		for index in range(pokemon_groups[phase].size()):
			var walker: Node2D = pokemon_groups[phase][index]
			var local_time: float = visual_time - start - spacing * index
			walker.visible = local_time >= 0.0 and (phase == 2 or local_time < travel)
			if walker.visible:
				var motion_time: float = local_time
				if phase == 2:
					var target: float = size.x * 0.5 + (1 - index) * height * 1.5
					motion_time = minf(local_time, (target + margin) / speed)
				walker.position = Vector2(-margin + speed * motion_time, 160.0 - size.y * 0.025)
				walker.set_walk(motion_time, height)
				if phase == 2 and motion_time < local_time:
					var posing: bool = visual_time >= pose_start
					walker.set_front(visual_time - pose_start if posing else local_time - motion_time, height, posing)


func _begin_outro() -> void:
	if completed or ending:
		return
	_update_visuals(duration)
	ending = true
	ending_elapsed = 0.0
	$FadeToBlack.show()
	$FadeToBlack.color.a = 0.0


func _advance_outro(delta: float) -> void:
	ending_elapsed += delta
	$FadeToBlack.color.a = clampf(ending_elapsed / 0.5, 0.0, 1.0)
	# Half-second fade after the song, then one full second of solid black.
	if ending_elapsed >= 1.5:
		_finish()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_finish()


func _finish() -> void:
	if completed:
		return
	completed = true
	$Music.stop()
	$Timeline.stop()
	$Content.hide()
	$ThankYou.hide()
	$FadeToBlack.show()
	$FadeToBlack.color.a = 1.0
	finished.emit()
