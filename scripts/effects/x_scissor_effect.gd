class_name XScissorEffect
extends Node3D
## Cross two existing PixelFX-derived Scratch swipes over the threatened area.
const TEXTURE: Texture2D = preload("res://assets/effects/pixelfx/scratch_hit.png")
const DURATION := 0.25
var animation: Tween
var swipes: Array[Sprite3D] = []

static func play(boss: Node3D, renderer: DungeonRenderer, origin: Vector2i, direction: Vector2i, speed: float) -> XScissorEffect:
	var effect := XScissorEffect.new()
	boss.add_child(effect)
	effect.global_position = renderer.get_entity_world_position(origin + direction * 2) + Vector3.UP * 0.6
	effect.global_basis = Basis.IDENTITY
	for mirrored in [false, true]:
		var sprite := Sprite3D.new()
		sprite.texture = TEXTURE
		sprite.hframes = 7
		sprite.vframes = 7
		sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sprite.shaded = false
		sprite.no_depth_test = true
		sprite.render_priority = 12
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sprite.pixel_size = DungeonData.TILE_SIZE * 3.0 / 64.0
		sprite.flip_h = mirrored
		effect.add_child(sprite)
		effect.swipes.append(sprite)
	effect.animation = effect.create_tween()
	effect.animation.set_speed_scale(maxf(0.01, speed))
	effect.animation.tween_method(effect._sample, 0.0, 47.0, DURATION)
	effect.animation.tween_callback(effect.queue_free)
	return effect

func _sample(frame: float) -> void:
	for sprite in swipes:
		sprite.frame = mini(47, int(frame))
