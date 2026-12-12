extends SceneTree

const Helper = preload("res://tests/round_test_helper.gd")


func _initialize() -> void:
	call_deferred("validate")


func validate() -> void:
	var entry = load("res://scenes/ui/demo_start.tscn").instantiate()
	root.add_child(entry)
	for child in entry.menu.get_child(0).get_children():
		assert(not child is Button or child.text != "Credits")
	entry.show_selection()
	entry.start_starter(0)
	assert(entry.get_node("MenuMusic").stream == null)
	var main = entry.gameplay
	Helper.complete_introduction(main)
	var key := InputEventKey.new()
	key.keycode = KEY_C
	key.physical_keycode = KEY_C
	key.pressed = true
	root.push_input(key)
	await process_frame
	assert(entry.credits == null and entry.gameplay == main)
	# Exercise the production victory completion and its actual input route.
	await main._finish_spiritomb_battle(null)
	assert(main.spiritomb_victory_ready)
	assert("Press R" in main.hud.get_node("Screen/GameOver/Center/Text/Hint").text)
	assert("Press C to play the credits" in main.hud.get_node("Screen/GameOver/Center/Text/Hint").text)
	key.echo = true
	root.push_input(key)
	await process_frame
	assert(entry.credits == null)
	key.echo = false
	root.push_input(key)
	await process_frame
	await process_frame
	assert(entry.gameplay == null and is_instance_valid(entry.credits))
	assert(not entry.menu.visible)
	entry.credits._finish()
	assert(entry.credits == null and entry.menu.visible)
	var menu_music: AudioStreamPlayer = entry.get_node("MenuMusic")
	assert(menu_music.stream == entry.menu_music and menu_music.playing)
	entry.show_selection()
	assert(entry.choosing and menu_music.playing)
	entry.free()
	await process_frame
	print("PASS: No menu Credits button; C gated to Spiritomb victory; actual key opens credits and restores menu music through starter selection")
	quit()
