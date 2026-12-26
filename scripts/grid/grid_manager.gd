class_name GridManager
extends Node3D

signal tile_hovered(coords: Vector2i)
signal tile_clicked(coords: Vector2i)

const DEFAULT_WIDTH := 15
const DEFAULT_HEIGHT := 15
const TILE_SIZE := 2.0

var grid_width: int = DEFAULT_WIDTH
var grid_height: int = DEFAULT_HEIGHT

var _tiles: Dictionary = {} # Vector2i -> GridTile
var _props_root: Node3D
var _tiles_root: Node3D
var _hovered_tile: Vector2i = Vector2i(-1, -1)
var _path_preview_tiles: Array[Vector2i] = []
var _aoe_preview_tiles: Array[Vector2i] = []

func build_from_map(map_data: EncounterMapData) -> void:
	for child in get_children():
		child.queue_free()
	_tiles.clear()
	_hovered_tile = Vector2i(-1, -1)
	_path_preview_tiles.clear()
	_aoe_preview_tiles.clear()

	grid_width = map_data.grid_width if map_data != null else DEFAULT_WIDTH
	grid_height = map_data.grid_height if map_data != null else DEFAULT_HEIGHT

	_tiles_root = Node3D.new()
	_tiles_root.name = "TilesRoot"
	add_child(_tiles_root)

	_props_root = Node3D.new()
	_props_root.name = "ArenaPropsRoot"
	add_child(_props_root)

	var highlight_shader: Shader = null
	if ResourceLoader.exists("res://shaders/tile_highlight.gdshader"):
		highlight_shader = load("res://shaders/tile_highlight.gdshader") as Shader

	var water_shader: Shader = null
	if ResourceLoader.exists("res://shaders/water_river.gdshader"):
		water_shader = load("res://shaders/water_river.gdshader") as Shader

	var tree_set := _to_set(map_data.obstacle_trees if map_data else [])
	var rock_set := _to_set(map_data.obstacle_rocks if map_data else [])
	var water_set := _to_set(map_data.obstacle_water if map_data else [])
	var mush_set := _to_set(map_data.obstacle_mushrooms if map_data else [])
	var pillar_set := _to_set(map_data.obstacle_pillars if map_data else [])

	var col_a := map_data.ground_color_a if map_data else Color(0.24, 0.48, 0.25)
	var col_b := map_data.ground_color_b if map_data else Color(0.20, 0.42, 0.22)
	var is_dark := map_data != null and map_data.is_boss_encounter

	for x in range(grid_width):
		for y in range(grid_height):
			var c := Vector2i(x, y)
			var terrain := "grass"
			var walkable := true
			var base_col := col_a if (x + y) % 2 == 0 else col_b

			if water_set.has(c):
				terrain = "water"
				walkable = false
				base_col = Color(0.10, 0.44, 0.62)
			elif tree_set.has(c):
				terrain = "tree"
				walkable = false
				base_col = base_col.darkened(0.15)
			elif rock_set.has(c):
				terrain = "rock"
				walkable = false
			elif mush_set.has(c):
				terrain = "mushroom"
				walkable = false
			elif pillar_set.has(c):
				terrain = "pillar"
				walkable = false

			var tile := GridTile.new()
			tile.name = "Tile_%d_%d" % [x, y]
			tile.position = grid_to_world(c)
			tile.setup(c, TILE_SIZE, base_col, terrain, walkable, highlight_shader)
			_tiles_root.add_child(tile)
			_tiles[c] = tile

			# Spawn 3D obstacle prop on non-walkable tiles
			if not walkable:
				_spawn_tile_obstacle(c, terrain, is_dark, water_shader)

	# Build subtle outer arena frame & scenic trees around the 15x15 battlefield
	_build_scenic_border(is_dark)

func _spawn_tile_obstacle(coords: Vector2i, terrain: String, is_dark: bool, water_shader: Shader) -> void:
	var wpos := grid_to_world(coords)
	match terrain:
		"tree":
			var tree := EnvironmentPropBuilder.create_low_poly_tree(is_dark, 0.78)
			tree.position = wpos
			tree.rotation_degrees.y = float((coords.x * 37 + coords.y * 53) % 360)
			_props_root.add_child(tree)
		"rock":
			var rock := EnvironmentPropBuilder.create_rock(0.95)
			rock.position = wpos
			rock.rotation_degrees.y = float((coords.x * 41 + coords.y * 19) % 360)
			_props_root.add_child(rock)
		"mushroom":
			var mcol := Color(0.76, 0.28, 0.96) if is_dark else Color(0.22, 0.94, 0.82)
			var mush := EnvironmentPropBuilder.create_glowing_mushroom(mcol, 0.88, false)
			mush.position = wpos
			_props_root.add_child(mush)
		"pillar":
			var pillar := EnvironmentPropBuilder.create_ruin_pillar((coords.x + coords.y) % 2 == 0, 0.82)
			pillar.position = wpos
			_props_root.add_child(pillar)
		"water":
			var water_plane := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(TILE_SIZE, TILE_SIZE)
			water_plane.mesh = pm
			if water_shader != null:
				var sm := ShaderMaterial.new()
				sm.shader = water_shader
				water_plane.material_override = sm
			else:
				var fb := StandardMaterial3D.new()
				fb.albedo_color = Color(0.14, 0.56, 0.72)
				water_plane.material_override = fb
			water_plane.position = wpos + Vector3(0.0, 0.02, 0.0)
			_props_root.add_child(water_plane)

func _build_scenic_border(is_dark: bool) -> void:
	var base := MeshInstance3D.new()
	var bmesh := BoxMesh.new()
	bmesh.size = Vector3(grid_width * TILE_SIZE + 14.0, 1.0, grid_height * TILE_SIZE + 14.0)
	base.mesh = bmesh
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.09, 0.12, 0.17) if is_dark else Color(0.13, 0.24, 0.16)
	bmat.roughness = 0.95
	base.material_override = bmat
	base.position = Vector3(0.0, -0.78, 0.0)
	_props_root.add_child(base)

	var half_w := grid_width * TILE_SIZE * 0.5 + 2.8
	var half_h := grid_height * TILE_SIZE * 0.5 + 2.8
	for i in range(-16, 17, 4):
		var fi := float(i)
		for p in [Vector3(fi, -0.25, -half_h), Vector3(fi, -0.25, half_h), Vector3(-half_w, -0.25, fi), Vector3(half_w, -0.25, fi)]:
			var t := EnvironmentPropBuilder.create_low_poly_tree(is_dark, 1.05)
			t.position = p
			t.rotation_degrees.y = (p.x + p.z) * 19.0
			_props_root.add_child(t)

func _to_set(arr: Array) -> Dictionary:
	var d := {}
	for v in arr:
		d[v] = true
	return d

func is_in_bounds(coords: Vector2i) -> bool:
	return coords.x >= 0 and coords.x < grid_width and coords.y >= 0 and coords.y < grid_height

func get_tile(coords: Vector2i) -> GridTile:
	return _tiles.get(coords, null)

func grid_to_world(coords: Vector2i) -> Vector3:
	var ox := (coords.x - (grid_width - 1) * 0.5) * TILE_SIZE
	var oz := (coords.y - (grid_height - 1) * 0.5) * TILE_SIZE
	return Vector3(ox, 0.0, oz)

func world_to_grid(world_pos: Vector3) -> Vector2i:
	var gx := int(round((world_pos.x / TILE_SIZE) + (grid_width - 1) * 0.5))
	var gy := int(round((world_pos.z / TILE_SIZE) + (grid_height - 1) * 0.5))
	return Vector2i(gx, gy)

func screen_point_to_grid(camera: Camera3D, screen_pos: Vector2) -> Vector2i:
	if camera == null:
		return Vector2i(-1, -1)
	var ray_origin := camera.project_ray_origin(screen_pos)
	var ray_dir := camera.project_ray_normal(screen_pos)
	if absf(ray_dir.y) < 0.0001:
		return Vector2i(-1, -1)
	var t := -ray_origin.y / ray_dir.y
	if t < 0.0:
		return Vector2i(-1, -1)
	var hit_point := ray_origin + ray_dir * t
	var coords := world_to_grid(hit_point)
	if not is_in_bounds(coords):
		return Vector2i(-1, -1)
	return coords

func is_tile_passable(coords: Vector2i, ignore_unit: Node = null) -> bool:
	var tile := get_tile(coords)
	if tile == null or not tile.is_walkable:
		return false
	if tile.occupant != null and tile.occupant != ignore_unit:
		return false
	return true

func get_occupant(coords: Vector2i) -> Node:
	var tile := get_tile(coords)
	return tile.occupant if tile != null else null

func set_unit_tile(unit: Node, new_coords: Vector2i) -> bool:
	if not is_in_bounds(new_coords):
		return false
	var target_tile := get_tile(new_coords)
	if target_tile == null or not target_tile.is_walkable:
		return false
	if target_tile.occupant != null and target_tile.occupant != unit:
		return false
	clear_unit_tile(unit)
	target_tile.occupant = unit
	return true

func clear_unit_tile(unit: Node) -> void:
	for tile in _tiles.values():
		var gt: GridTile = tile
		if gt.occupant == unit:
			gt.occupant = null

func update_hover(coords: Vector2i) -> void:
	if coords == _hovered_tile:
		return
	if is_in_bounds(_hovered_tile):
		var old_tile := get_tile(_hovered_tile)
		if old_tile != null and not _path_preview_tiles.has(_hovered_tile) and not _aoe_preview_tiles.has(_hovered_tile):
			old_tile.set_overlay_highlight(GridTile.HighlightMode.NONE)
	_hovered_tile = coords
	if is_in_bounds(_hovered_tile):
		var new_tile := get_tile(_hovered_tile)
		if new_tile != null and not _path_preview_tiles.has(_hovered_tile) and not _aoe_preview_tiles.has(_hovered_tile):
			new_tile.set_overlay_highlight(GridTile.HighlightMode.HOVER)
	tile_hovered.emit(_hovered_tile)

func clear_all_highlights() -> void:
	_path_preview_tiles.clear()
	_aoe_preview_tiles.clear()
	for tile in _tiles.values():
		var gt: GridTile = tile
		gt.clear_highlight()

func highlight_tiles(coords_list: Array[Vector2i], mode: GridTile.HighlightMode) -> void:
	for c in coords_list:
		var tile := get_tile(c)
		if tile != null:
			tile.set_base_highlight(mode)

func show_path_preview(path: Array[Vector2i]) -> void:
	clear_path_preview()
	for i in range(1, path.size()):
		var c := path[i]
		var tile := get_tile(c)
		if tile != null:
			tile.set_overlay_highlight(GridTile.HighlightMode.PATH_PREVIEW)
			_path_preview_tiles.append(c)

func clear_path_preview() -> void:
	for c in _path_preview_tiles:
		var tile := get_tile(c)
		if tile != null:
			tile.set_overlay_highlight(GridTile.HighlightMode.NONE)
	_path_preview_tiles.clear()

func show_aoe_preview(coords_list: Array[Vector2i]) -> void:
	clear_aoe_preview()
	for c in coords_list:
		var tile := get_tile(c)
		if tile != null:
			tile.set_overlay_highlight(GridTile.HighlightMode.AOE_PREVIEW)
			_aoe_preview_tiles.append(c)

func clear_aoe_preview() -> void:
	for c in _aoe_preview_tiles:
		var tile := get_tile(c)
		if tile != null:
			tile.set_overlay_highlight(GridTile.HighlightMode.NONE)
	_aoe_preview_tiles.clear()
