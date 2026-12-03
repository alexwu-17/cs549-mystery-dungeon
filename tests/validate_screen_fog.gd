extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(320, 180)
	var background := ColorRect.new()
	background.color = Color(0.04, 0.04, 0.04)
	background.size = Vector2(320, 180)
	root.add_child(background)
	var bright := ColorRect.new()
	bright.color = Color(0.85, 0.85, 0.85)
	bright.position = Vector2(160, 0)
	bright.size = Vector2(160, 180)
	root.add_child(bright)
	var fog := preload("res://scripts/effects/screen_fog.gd").new()
	root.add_child(fog)
	fog.material.set_shader_parameter("preview_time", 0.0)
	var hud := CanvasLayer.new()
	hud.layer = 1
	root.add_child(hud)
	var badge := ColorRect.new()
	badge.color = Color.RED
	badge.size = Vector2(30, 30)
	hud.add_child(badge)
	fog.hide()
	await process_frame
	await RenderingServer.frame_post_draw
	var original := root.get_texture().get_image()
	fog.show()
	await process_frame
	await RenderingServer.frame_post_draw
	var overlay := root.get_texture().get_image()
	var dark_change := 0.0
	var least_change := 1.0
	var cloud_pixel := Vector2i.ZERO
	for y in range(40, 180, 8):
		for x in range(8, 160, 8):
			var change := overlay.get_pixel(x, y).r - original.get_pixel(x, y).r
			least_change = minf(least_change, change)
			if change > dark_change:
				dark_change = change
				cloud_pixel = Vector2i(x, y)
	var bright_change := absf(overlay.get_pixel(240, 90).r - original.get_pixel(240, 90).r)
	assert(dark_change > 0.025, "Dark surfaces need visible haze")
	assert(dark_change < 0.09, "Cloud peaks must remain below half the preceding fog strength")
	assert(least_change < 0.005, "Clear gaps must separate cloud patches")
	assert(bright_change < 0.01, "Bright surfaces must retain their colour")
	assert(overlay.get_pixel(10, 10) == original.get_pixel(10, 10), "HUD must remain clear")
	fog.material.set_shader_parameter("seasonal_opacity_scale", 1.3)
	await process_frame
	await RenderingServer.frame_post_draw
	var winter_lift := root.get_texture().get_image().get_pixelv(cloud_pixel).r - original.get_pixelv(cloud_pixel).r
	assert(absf(winter_lift / dark_change - 1.3) < 0.06, "Winter cloud opacity must increase by 30 percent")
	fog.material.set_shader_parameter("seasonal_opacity_scale", 1.0)
	fog.material.set_shader_parameter("opacity", 0.3)
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().get_pixelv(cloud_pixel).r > overlay.get_pixelv(cloud_pixel).r, "Final-floor opacity control must propagate")
	fog.material.set_shader_parameter("opacity", 0.102)
	fog.material.set_shader_parameter("preview_time", 8.0)
	await process_frame
	await RenderingServer.frame_post_draw
	var moved := root.get_texture().get_image()
	assert(moved.get_data() != overlay.get_data(), "Clouds must drift while the scene stays still")
	fog.material.set_shader_parameter("preview_time", 0.0)
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().get_data() == overlay.get_data(), "Frozen cloud time must reproduce the same patches")
	fog.hide()
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().get_data() == original.get_data(), "Off must restore exact original colours")
	print("PASS: screen fog renders over dark areas, preserves bright colours/HUD, follows opacity, and toggles off exactly; dark lift=", dark_change, ", bright change=", bright_change)
	quit()
