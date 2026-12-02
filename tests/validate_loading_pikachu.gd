extends SceneTree
func _initialize() -> void: call_deferred("run")
func capture() -> Image:
	for frame in range(4): await process_frame
	RenderingServer.force_draw(false)
	return root.get_texture().get_image()
func run() -> void:
	assert(LoadingIndicator.POSES == 4 and is_equal_approx(LoadingIndicator.POSE_SECONDS,0.035))
	var background := ColorRect.new()
	background.color = Color.BLACK
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(background)
	var indicator := LoadingIndicator.new()
	root.add_child(indicator)
	indicator.start("Floor 3")
	indicator.set_process(false)
	assert(indicator._caption.text == "Floor 3")
	assert(indicator._head.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST)
	for pose in range(LoadingIndicator.POSES):
		indicator._set_pose(pose)
		var frame: AtlasTexture = indicator._head.texture
		assert(frame.region == Rect2(pose*450,0,450,321))
		var eye: Rect2i = LoadingIndicator.EYE_RECTS[pose]
		assert(LoadingIndicator.RUNNING.get_image().get_pixelv(eye.position+Vector2i(pose*450,0)).a == 0.0)
		if DisplayServer.get_name() != "headless":
			var picture := await capture()
			var widget := indicator._head
			var scale := minf(widget.size.x/450.0,widget.size.y/321.0)
			var origin := widget.global_position+(widget.size-Vector2(450,321)*scale)*0.5
			var eye_pixel := Vector2i(origin+(Vector2(eye.position)+Vector2(3,3))*scale)
			var white := picture.get_pixelv(eye_pixel)
			assert(white.r > 0.95 and white.g > 0.95 and white.b > 0.95,"Every frame must restore the white eye highlight")
			assert(picture.get_pixelv(Vector2i(origin+Vector2(2,2))).r < 0.01,"Exterior must stay transparent")
			picture.save_png("res://.godot/loading-running-%d.png" % pose)
			if pose == 3:
				indicator.modulate.a = 0.5
				var faded := await capture()
				assert(faded.get_pixelv(eye_pixel).r < 0.85,"White eye must follow the loading-screen fade")
	indicator.stop()
	assert(not indicator.visible and not indicator.is_processing())
	indicator.free()
	background.free()
	print("PASS: running GIF atlas, timing, four white eye highlights, transparency and fade")
	quit()
