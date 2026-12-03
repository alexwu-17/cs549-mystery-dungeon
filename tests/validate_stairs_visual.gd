extends SceneTree

const Helper = preload("res://tests/round_test_helper.gd")

func _initialize() -> void:
	call_deferred("validate")

func check_visual(renderer: DungeonRenderer, tile: Vector2i) -> void:
	var marker: MeshInstance3D
	for visual in renderer.fog_visuals:
		if visual.stairs and visual.tiles.has(tile):
			marker = visual.mesh
	assert(marker != null)
	if renderer.solid_exit_stairs_enabled:
		assert(marker.name == "SolidExitStairs")
		assert(marker.basis == Basis.IDENTITY)
		assert(marker.mesh == renderer.EXIT_STAIRS.mesh())
		var bounds := marker.mesh.get_aabb()
		assert(bounds.size.x <= DungeonData.TILE_SIZE and bounds.size.z <= DungeonData.TILE_SIZE)
		assert(bounds.position.y < -0.23 and bounds.end.y > 0.15)
		assert(is_equal_approx(renderer.EXIT_STAIRS.TREAD_DROP, 0.064))
		var vertices: PackedVector3Array = marker.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var right_contact := false
		var bottom_tread := false
		var front_frame := false
		for vertex in vertices:
			if vertex.x >= 0.33 and is_equal_approx(vertex.y, 0.121): right_contact = true
			if is_equal_approx(vertex.y, -0.071): bottom_tread = true
			if vertex.z > 0.38 and is_equal_approx(vertex.y, 0.17): front_frame = true
		assert(right_contact and bottom_tread and front_frame)
		# The floor surround must not fill the opening and hide lower steps.
		var surfaces := 0
		for visual in renderer.fog_visuals:
			if not visual.get("exit_stairs_surround", false) or not visual.tiles.has(tile): continue
			var floor_mesh: MeshInstance3D = visual.mesh
			assert(floor_mesh.scale == Vector3.ONE * ModularDungeonVisuals.SOURCE_SCALE)
			assert(is_equal_approx(floor_mesh.position.y, renderer.dungeon_data.get_elevation(tile) * DungeonData.ELEVATION_HEIGHT + DungeonRenderer.FLOOR_THICKNESS / 2.0 - ModularDungeonVisuals.FLOOR_TOP * ModularDungeonVisuals.SOURCE_SCALE))
			var faces := floor_mesh.mesh.get_faces()
			for face in range(0, faces.size(), 3):
				var center := (faces[face] + faces[face+1] + faces[face+2]) / 3.0
				assert(absf(center.x) >= 0.699 or absf(center.z) >= 0.659)
			surfaces += 1
		assert(surfaces == ModularDungeonVisuals.FLOOR.get_surface_count())
		assert(is_equal_approx(marker.position.y, renderer.dungeon_data.get_elevation(tile) * DungeonData.ELEVATION_HEIGHT + DungeonRenderer.FLOOR_THICKNESS / 2.0 + 0.003))
		var original := marker.global_transform
		var camera := Camera3D.new()
		renderer.add_child(camera)
		for offset in [Vector3(0, 7, 10), Vector3(4, 7, 10), Vector3(-4, 7, 10)]:
			camera.position = marker.position + offset
			camera.look_at(marker.global_position)
			assert(marker.global_transform == original)
		camera.free()
		renderer.apply_fog()
		var room := renderer.dungeon_data.get_room_id(tile)
		var revealed := renderer.dungeon_data.is_bright(tile) and (room < 0 or room == renderer.dungeon_data.get_room_id(renderer.dungeon_data.visibility_origin))
		assert(marker.visible == revealed)
		var covers := 0
		for visual in renderer.fog_visuals:
			if not visual.tiles.has(tile): continue
			if visual.get("exit_stairs_cover", false):
				assert(visual.mesh.visible == not revealed)
				assert(visual.mesh.mesh.get_faces() == ModularDungeonVisuals.surface_mesh(ModularDungeonVisuals.FLOOR, covers).get_faces())
				covers += 1
			if visual.get("exit_stairs_surround", false): assert(visual.mesh.visible == revealed)
		assert(covers == ModularDungeonVisuals.FLOOR.get_surface_count())
		return
	var mount: Node3D = marker.get_node("StairsPlaceholder")
	var sprite: Sprite3D = mount.get_node("Illustration")
	assert(sprite.texture.get_size() == Vector2(200, 163))
	assert(sprite.texture.get_image().detect_alpha() != Image.ALPHA_NONE)
	assert(sprite.billboard == BaseMaterial3D.BILLBOARD_DISABLED)
	assert(sprite.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST)
	assert(sprite.alpha_cut == SpriteBase3D.ALPHA_CUT_DISABLED and not sprite.shaded)
	assert(sprite.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	assert(mount.scale == Vector3.ONE * DungeonData.TILE_SIZE)
	assert(is_equal_approx(sprite.pixel_size * 200, 0.8))
	var foot_pixel_y := sprite.get_item_rect().end.y - 154.0
	assert(is_zero_approx(foot_pixel_y))
	assert(is_equal_approx(mount.global_position.y, marker.global_position.y + marker.mesh.size.y / 2.0 + 0.005))
	marker.hide()
	assert(not sprite.is_visible_in_tree())
	marker.show()
	assert(sprite.is_visible_in_tree())
	renderer.apply_fog()
	var room := renderer.dungeon_data.get_room_id(tile)
	assert(sprite.is_visible_in_tree() == (renderer.dungeon_data.is_bright(tile) and (room < 0 or room == renderer.dungeon_data.get_room_id(renderer.dungeon_data.visibility_origin))))

func validate() -> void:
	# The cut tile must retain every original perimeter vertex at its exact
	# height, with the same UVs, so it cannot form a raised replacement slab.
	var surround: ArrayMesh = DungeonRenderer.EXIT_STAIRS.surround()
	for surface in range(ModularDungeonVisuals.FLOOR.get_surface_count()):
		var original := ModularDungeonVisuals.FLOOR.surface_get_arrays(surface)
		var cut := surround.surface_get_arrays(surface)
		var retained := {}
		for index in range(cut[Mesh.ARRAY_VERTEX].size()):
			var vertex: Vector3 = cut[Mesh.ARRAY_VERTEX][index]
			if not retained.has(vertex): retained[vertex] = []
			retained[vertex].append(cut[Mesh.ARRAY_TEX_UV][index])
		for index in range(original[Mesh.ARRAY_VERTEX].size()):
			var vertex: Vector3 = original[Mesh.ARRAY_VERTEX][index]
			if absf(vertex.x) < 0.999 and absf(vertex.z) < 0.999: continue
			assert(retained.has(vertex))
			var matching_uv := false
			for uv: Vector2 in retained[vertex]:
				if uv.is_equal_approx(original[Mesh.ARRAY_TEX_UV][index]): matching_uv = true
			assert(matching_uv)
	var renderer := DungeonRenderer.new()
	root.add_child(renderer)
	for elevation in [-1, 0, 1]:
		var data := DungeonData.new()
		var tile := Vector2i(2, 2)
		data.set_tile(tile, DungeonData.TileType.STAIRS, elevation)
		renderer.render_dungeon(data)
		check_visual(renderer, tile)
		data.update_fog(tile)
		renderer.apply_fog()
		check_visual(renderer, tile)
	# Doorway brightness must not reveal stairs until the room is entered;
	# leaving a previously visited room restores the indistinguishable floor.
	var room_data := DungeonData.new()
	room_data.rooms = [Rect2i(2, 2, 3, 3), Rect2i(7, 2, 3, 3)]
	for room: Rect2i in room_data.rooms:
		for y in range(room.position.y, room.end.y):
			for x in range(room.position.x, room.end.x): room_data.set_tile(Vector2i(x, y), DungeonData.TileType.FLOOR)
	room_data.set_tile(Vector2i(1, 3), DungeonData.TileType.CORRIDOR)
	var stairs_tile := Vector2i(2, 3)
	room_data.set_tile(stairs_tile, DungeonData.TileType.STAIRS)
	renderer.render_dungeon(room_data)
	for origin in [Vector2i(8, 3), Vector2i(1, 3), Vector2i(3, 3), Vector2i(1, 3), Vector2i(8, 3)]:
		room_data.update_fog(origin)
		renderer.apply_fog()
		check_visual(renderer, stairs_tile)
	# Restore the isolated fixture for the original-sprite fallback assertions.
	var legacy_data := DungeonData.new()
	legacy_data.set_tile(Vector2i(2, 2), DungeonData.TileType.STAIRS)
	legacy_data.update_fog(Vector2i(2, 2))
	# The opt-out keeps the original scene, transforms and visibility path.
	renderer.solid_exit_stairs_enabled = false
	renderer.render_dungeon(legacy_data)
	check_visual(renderer, Vector2i(2, 2))
	renderer.free()
	for mode in ["main", "demo_main", "limit_testing_main"]:
		var main = load("res://scenes/main/%s.tscn" % mode).instantiate()
		main.animated_loading = false
		root.add_child(main)
		Helper.complete_introduction(main)
		check_visual(main.dungeon_renderer, main.dungeon.stairs_position)
		main.queue_free()
		await process_frame
	print("PASS: solid stairs footprint/anchor, camera independence, elevations, fog, legacy fallback and procedural modes")
	quit()
