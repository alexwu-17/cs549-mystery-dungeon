extends Skeleton
## Historical exact-route benchmark adapter; not used by gameplay.

func flow_step_toward(goal: Vector2i, occupied: Dictionary, distances: Dictionary) -> Vector2i:
	if not distances.has(grid_position):
		return grid_position
	var current := grid_position
	var first_step := grid_position
	# Verify the whole preferred shortest route, not just its first tile. A
	# blocker farther ahead can otherwise pull an enemy out of its BFS detour.
	while current != goal:
		var next := current
		for direction: Vector2i in DIRECTIONS:
			var candidate := current + direction
			if distances.has(candidate) and int(distances[candidate]) == int(distances[current]) - 1 and dungeon_data.can_traverse(current, candidate):
				next = candidate
				break
		if next == current:
			return next_step_toward(goal, occupied)
		if occupied.has(next):
			return next_step_toward(goal, occupied)
		if first_step == grid_position:
			first_step = next
			if movement_bounds.has_area() and not movement_bounds.has_point(first_step):
				return next_step_toward(goal, occupied)
		current = next
	return first_step
