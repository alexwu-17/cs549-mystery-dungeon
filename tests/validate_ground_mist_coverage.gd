extends SceneTree
## GPU regression: alpha terrain must not erase ground mist in tile-shaped strips.
const Snapshots = preload("res://tests/validate_terraces.gd")
class Fixture extends Node3D:
	var dungeon: DungeonData
	var dungeon_renderer: DungeonRenderer
func _initialize() -> void: call_deferred("run")
func capture() -> Image:
	for frame in range(8): await process_frame
	RenderingServer.force_draw(false)
	return root.get_texture().get_image()
func run() -> void:
	var factory := TerrainVisibilityMaterial.new()
	var source := StandardMaterial3D.new()
	source.albedo_color = Color(0.19,0.19,0.19)
	var fade := factory.get_material(source,source,false,true,1.0)
	var pixel_fade := factory.get_pixel_material(source,source,false,true,1.0,3)
	assert(fade.render_priority == TerrainVisibilityMaterial.FADE_RENDER_PRIORITY)
	assert(pixel_fade.render_priority == fade.render_priority)
	assert(fade.render_priority < 0)
	if DisplayServer.get_name() == "headless":
		print("PASS: fading terrain priority; run normally for mist/sprite GPU regression")
		quit()
		return
	root.size = Vector2i(960,640)
	var camera := Camera3D.new()
	camera.fov = 23.1285
	camera.position = Vector3(0,7.34536,10.4903)
	camera.rotation_degrees.x = -35
	root.add_child(camera)
	var fixture := Fixture.new()
	fixture.dungeon = DungeonData.new()
	fixture.dungeon_renderer = DungeonRenderer.new()
	fixture.dungeon_renderer.dungeon_data = fixture.dungeon
	root.add_child(fixture)
	fixture.add_child(fixture.dungeon_renderer)
	var opaque := factory.get_material(source,source,false,false,1.0)
	for y in range(-5,6):
		for x in range(-5,6):
			var tile := Vector2i(x,y)
			fixture.dungeon.set_tile(tile,DungeonData.TileType.FLOOR)
			var mesh := MeshInstance3D.new()
			var plane := PlaneMesh.new()
			plane.size = Vector2.ONE
			mesh.mesh = plane
			mesh.position = Vector3(x,.1,y)
			mesh.material_override = fade if x == 0 else opaque
			fixture.add_child(mesh)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 1.0
	root.add_child(world)
	fixture.dungeon.rooms = [Rect2i(-5,-5,11,11)]
	fixture.dungeon.room_elevations = [0]
	fixture.dungeon.update_fog(Vector2i.ZERO)
	var snapshot := Snapshots.snapshot(fixture.dungeon)
	var mist := GroundMist.new()
	fixture.add_child(mist)
	mist.build(fixture,Rect2i(-5,-5,11,11))
	mist.refresh(fixture.dungeon)
	var uploads := mist.uploads
	mist.material.set_shader_parameter("preview_time",0.0)
	mist.material.set_shader_parameter("opacity",0.65)
	var sprite := Sprite3D.new()
	var image := Image.create(8,8,false,Image.FORMAT_RGBA8)
	image.fill(Color(0.1,0.8,0.1,1.0))
	sprite.texture = ImageTexture.create_from_image(image)
	sprite.pixel_size = 0.1
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = false
	sprite.position = Vector3(2,1,1)
	fixture.add_child(sprite)
	mist.hide()
	var baseline := await capture()
	baseline.save_png("res://.godot/mist-sort-none.png")
	mist.show()
	var legacy_holes := 0
	var fixed_covered := 0
	for priority in [0,TerrainVisibilityMaterial.FADE_RENDER_PRIORITY]:
		fade.render_priority = priority
		var picture := await capture()
		picture.save_png("res://.godot/mist-sort-%d.png" % priority)
		for z in [-1.0,0.0,1.0,2.0]:
			var p := Vector2i(camera.unproject_position(Vector3(0,.1,z)))
			var original := baseline.get_pixelv(p)
			var pixel := picture.get_pixelv(p)
			var delta := pixel.r-original.r
			print("MIST SORT terrain_priority=",priority," z=",z," delta=",delta)
			if z >= 1:
				if priority == 0 and absf(delta) < 0.005: legacy_holes += 1
				if priority < 0 and delta > 0.05: fixed_covered += 1
		var head := Vector2i(camera.unproject_position(sprite.position+camera.global_basis.y*0.25))
		assert(picture.get_pixelv(head).is_equal_approx(baseline.get_pixelv(head)),"Mist must remain behind depth-prepass sprite heads")
	# Ranged actions temporarily disable sprite alpha prepass; preserve ordering there too.
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	var transparent_sprite := await capture()
	var transparent_head := Vector2i(camera.unproject_position(sprite.position+camera.global_basis.y*0.25))
	assert(transparent_sprite.get_pixelv(transparent_head).is_equal_approx(baseline.get_pixelv(transparent_head)),"Mist must not overwrite a transparent caster sprite")
	assert(legacy_holes == 2 and fixed_covered == 2,"Expected two reproduced fog holes and coverage after the fix")
	# Change the inspection ground into two elevations connected by a ramp.
	for child in fixture.get_children():
		if child is MeshInstance3D and child != mist:
			child.position.y = 3.1 if child.position.x >= 1 else 0.1
	for tile: Vector2i in fixture.dungeon.tiles:
		fixture.dungeon.set_tile(tile,DungeonData.TileType.FLOOR,1 if tile.x >= 1 else 0)
	fixture.dungeon.add_ramp(Vector2i(-2,0),Vector2i.RIGHT,0)
	mist.build(fixture,Rect2i(-5,-5,11,11))
	mist.material.set_shader_parameter("opacity",0.65)
	for elevation in [0,1]:
		camera.position.y = 7.34536+elevation*3.0
		mist.hide()
		var without := await capture()
		mist.show()
		var with_fog := await capture()
		for x in ([-2.0] if elevation == 0 else [2.0]):
			var floor_pixel := Vector2i(camera.unproject_position(Vector3(x,elevation*3.0+0.1,1.0)))
			assert(with_fog.get_pixelv(floor_pixel).r-without.get_pixelv(floor_pixel).r > 0.05,"Fog missing on an elevation")
		assert(with_fog.save_png("res://.godot/mist-continuous-elevation-%d.png" % elevation) == OK)
	# Rebuilding replaces fields once; visibility refresh still performs no upload.
	uploads = mist.uploads
	snapshot = Snapshots.snapshot(fixture.dungeon)
	mist.refresh(fixture.dungeon)
	assert(mist.uploads == uploads and Snapshots.snapshot(fixture.dungeon) == snapshot)
	print("PASS: continuous mist across alpha terrain and elevations, preserved normal/transparent sprites, logical fog and idle upload count")
	quit()
