class_name FloorBuildBudget
extends RefCounted
## Cooperative main-thread work. Only hidden next-floor construction uses this.
var main: Node3D
var cancelled := false
var slice_usec := 1500
var idle_usec := 250000
var rest_frames := 2
var max_slice_ms := 0.0
var slices := 0
var stage := "Structure"
var longest_stage := ""
var _started := 0
var _quiet_since := 0


func checkpoint(force_yield: bool = false) -> bool:
	if cancelled: return false
	var now := Time.get_ticks_usec()
	if _started != 0 and not force_yield and now - _started < slice_usec: return true
	if _started != 0: _record_slice(now)
	for frame in range(rest_frames):
		await main.get_tree().process_frame
		if cancelled: return false
	# Held movement and its brief gaps must not repeatedly start new batches.
	while true:
		if cancelled: return false
		var busy: bool = main.resolving_turn or main.loading_floor or main.player.transition_locked or main.player.held_action != &"" or main.player.attack_leap.active
		if busy: _quiet_since = 0
		elif _quiet_since == 0: _quiet_since = Time.get_ticks_usec()
		# Also catch tap actions whose entire logical round ended between frames.
		if not busy and Time.get_ticks_usec() - maxi(_quiet_since, main.last_player_action_usec) >= idle_usec: break
		await main.get_tree().process_frame
	_started = Time.get_ticks_usec()
	slices += 1
	return true


func finish_slice() -> void:
	if _started != 0: _record_slice(Time.get_ticks_usec())
	_started = 0


func _record_slice(now: int) -> void:
	var elapsed := (now - _started) / 1000.0
	if elapsed > max_slice_ms:
		max_slice_ms = elapsed
		longest_stage = stage
