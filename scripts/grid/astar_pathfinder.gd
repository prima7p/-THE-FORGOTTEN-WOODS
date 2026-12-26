class_name AStarPathfinder
extends RefCounted

const DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1)
]

static func manhattan(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)

## Computes all reachable unoccupied tiles within max_steps via BFS.
## Respects obstacle detection and strictly prevents walking through occupied tiles.
static func get_reachable_tiles(grid: GridManager, start: Vector2i, max_steps: int, moving_unit: Node = null) -> Dictionary:
	var distances: Dictionary = {}
	if not grid.is_in_bounds(start) or max_steps < 0:
		return distances

	var queue: Array[Vector2i] = [start]
	distances[start] = 0

	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()
		var dist: int = int(distances[current])
		if dist >= max_steps:
			continue

		for dir in DIRECTIONS:
			var nxt: Vector2i = current + dir
			if distances.has(nxt):
				continue
			if not grid.is_tile_passable(nxt, moving_unit):
				continue
			distances[nxt] = dist + 1
			queue.append(nxt)

	return distances

## A* shortest path from start to goal. Returns Array[Vector2i] including start and goal,
## or empty array if no valid unobstructed path exists.
static func find_path(
	grid: GridManager,
	start: Vector2i,
	goal: Vector2i,
	moving_unit: Node = null,
	allow_occupied_goal: bool = false
) -> Array[Vector2i]:
	var empty: Array[Vector2i] = []
	if not grid.is_in_bounds(start) or not grid.is_in_bounds(goal):
		return empty
	if start == goal:
		return [start]

	if not allow_occupied_goal and not grid.is_tile_passable(goal, moving_unit):
		return empty
	if allow_occupied_goal:
		var goal_tile := grid.get_tile(goal)
		if goal_tile == null or not goal_tile.is_walkable:
			return empty

	var open_set: Array[Vector2i] = [start]
	var came_from: Dictionary = {}
	var g_score: Dictionary = {start: 0}
	var f_score: Dictionary = {start: manhattan(start, goal)}
	var closed_set: Dictionary = {}

	while not open_set.is_empty():
		var best_idx: int = 0
		var best_f: int = int(f_score.get(open_set[0], 999999))
		for i in range(1, open_set.size()):
			var cand_f: int = int(f_score.get(open_set[i], 999999))
			if cand_f < best_f:
				best_f = cand_f
				best_idx = i

		var current: Vector2i = open_set[best_idx]
		if current == goal:
			return _reconstruct_path(came_from, current)

		open_set.remove_at(best_idx)
		closed_set[current] = true

		for dir in DIRECTIONS:
			var neighbor: Vector2i = current + dir
			if closed_set.has(neighbor):
				continue
			if not grid.is_in_bounds(neighbor):
				continue
			if neighbor != goal:
				if not grid.is_tile_passable(neighbor, moving_unit):
					continue
			else:
				if not allow_occupied_goal and not grid.is_tile_passable(neighbor, moving_unit):
					continue

			var tentative_g: int = int(g_score[current]) + 1
			if tentative_g < int(g_score.get(neighbor, 999999)):
				came_from[neighbor] = current
				g_score[neighbor] = tentative_g
				f_score[neighbor] = tentative_g + manhattan(neighbor, goal)
				if not open_set.has(neighbor):
					open_set.append(neighbor)

	return empty

## Returns all tiles within [min_range, max_range] Manhattan distance of center.
static func get_tiles_in_range(grid: GridManager, center: Vector2i, min_range: int, max_range: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for x in range(grid.grid_width):
		for y in range(grid.grid_height):
			var c := Vector2i(x, y)
			var d := manhattan(center, c)
			if d >= min_range and d <= max_range:
				result.append(c)
	return result

static func _reconstruct_path(came_from: Dictionary, current: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = [current]
	var cur := current
	while came_from.has(cur):
		cur = came_from[cur]
		path.push_front(cur)
	return path
