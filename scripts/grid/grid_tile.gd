class_name GridTile
extends Node3D

enum HighlightMode {
	NONE,
	HOVER,
	SELECTED,
	MOVE_RANGE,
	ATTACK_RANGE,
	ALLY_RANGE,
	PATH_PREVIEW,
	AOE_PREVIEW
}

var coords: Vector2i = Vector2i.ZERO
var terrain_type: String = "grass"
var is_walkable: bool = true
var occupant: Node = null

var _base_mesh: MeshInstance3D
var _highlight_mesh: MeshInstance3D
var _highlight_mat: ShaderMaterial
var _path_orb: MeshInstance3D
var _current_mode: HighlightMode = HighlightMode.NONE
var _base_mode: HighlightMode = HighlightMode.NONE

func setup(p_coords: Vector2i, tile_size: float, base_color: Color, p_terrain: String, walkable: bool, highlight_shader: Shader) -> void:
	coords = p_coords
	terrain_type = p_terrain
	is_walkable = walkable

	# Base tile slab
	_base_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	var h := 0.28 if p_terrain != "water" else 0.14
	box.size = Vector3(tile_size - 0.08, h, tile_size - 0.08)
	_base_mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = base_color
	mat.roughness = 0.88 if p_terrain != "water" else 0.22
	_base_mesh.material_override = mat
	_base_mesh.position = Vector3(0.0, -h * 0.5, 0.0)
	add_child(_base_mesh)

	# Highlight overlay quad
	_highlight_mesh = MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = Vector2(tile_size - 0.14, tile_size - 0.14)
	_highlight_mesh.mesh = quad
	_highlight_mesh.position = Vector3(0.0, 0.03, 0.0)
	_highlight_mesh.visible = false

	if highlight_shader != null:
		_highlight_mat = ShaderMaterial.new()
		_highlight_mat.shader = highlight_shader
		_highlight_mesh.material_override = _highlight_mat
	else:
		var fallback := StandardMaterial3D.new()
		fallback.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fallback.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fallback.albedo_color = Color(0.25, 0.8, 1.0, 0.45)
		_highlight_mesh.material_override = fallback
	add_child(_highlight_mesh)

	# Path preview floating orb
	_path_orb = MeshInstance3D.new()
	var orb := SphereMesh.new()
	orb.radius = 0.20
	orb.height = 0.40
	orb.radial_segments = 8
	orb.rings = 5
	_path_orb.mesh = orb
	var omat := StandardMaterial3D.new()
	omat.albedo_color = Color(1.0, 0.90, 0.28)
	omat.emission_enabled = true
	omat.emission = Color(1.0, 0.86, 0.20)
	omat.emission_energy_multiplier = 2.0
	_path_orb.material_override = omat
	_path_orb.position = Vector3(0.0, 0.28, 0.0)
	_path_orb.visible = false
	add_child(_path_orb)

func set_base_highlight(mode: HighlightMode) -> void:
	_base_mode = mode
	_apply_mode(mode)

func set_overlay_highlight(mode: HighlightMode) -> void:
	if mode == HighlightMode.NONE:
		_apply_mode(_base_mode)
	else:
		_apply_mode(mode)

func clear_highlight() -> void:
	_base_mode = HighlightMode.NONE
	_apply_mode(HighlightMode.NONE)

func get_highlight_mode() -> HighlightMode:
	return _current_mode

func _apply_mode(mode: HighlightMode) -> void:
	_current_mode = mode
	_path_orb.visible = (mode == HighlightMode.PATH_PREVIEW)
	if mode == HighlightMode.NONE:
		_highlight_mesh.visible = false
		return
	_highlight_mesh.visible = true

	var fill_col := Color(0.25, 0.82, 1.0, 0.38)
	var border_col := Color(0.70, 0.96, 1.0, 0.90)
	var speed := 3.0

	match mode:
		HighlightMode.HOVER:
			fill_col = Color(1.0, 1.0, 1.0, 0.22)
			border_col = Color(1.0, 0.95, 0.65, 0.95)
			speed = 4.5
		HighlightMode.SELECTED:
			fill_col = Color(0.98, 0.84, 0.28, 0.42)
			border_col = Color(1.0, 0.95, 0.55, 1.0)
			speed = 3.8
		HighlightMode.MOVE_RANGE:
			fill_col = Color(0.18, 0.68, 0.96, 0.40)
			border_col = Color(0.55, 0.92, 1.0, 0.90)
			speed = 2.4
		HighlightMode.ATTACK_RANGE:
			fill_col = Color(0.94, 0.24, 0.28, 0.44)
			border_col = Color(1.0, 0.62, 0.58, 0.95)
			speed = 3.4
		HighlightMode.ALLY_RANGE:
			fill_col = Color(0.22, 0.88, 0.52, 0.42)
			border_col = Color(0.65, 1.0, 0.78, 0.95)
			speed = 3.0
		HighlightMode.PATH_PREVIEW:
			fill_col = Color(1.0, 0.86, 0.24, 0.52)
			border_col = Color(1.0, 0.98, 0.72, 1.0)
			speed = 5.0
		HighlightMode.AOE_PREVIEW:
			fill_col = Color(1.0, 0.46, 0.14, 0.58)
			border_col = Color(1.0, 0.85, 0.36, 1.0)
			speed = 6.0

	if _highlight_mat != null:
		_highlight_mat.set_shader_parameter("tile_color", fill_col)
		_highlight_mat.set_shader_parameter("border_color", border_col)
		_highlight_mat.set_shader_parameter("pulse_speed", speed)
