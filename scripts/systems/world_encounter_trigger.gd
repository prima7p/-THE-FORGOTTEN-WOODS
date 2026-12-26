class_name WorldEncounterTrigger
extends Node3D

signal encounter_triggered(encounter_id: String, encounter_label: String)

var encounter_id: String = ""
var encounter_label: String = ""
var enemy_archetype: String = "mushroom_slime"
var is_boss: bool = false
var trigger_radius: float = 2.6
var patrol_radius: float = 2.4

var _origin: Vector3 = Vector3.ZERO
var _rig: Node3D
var _anim: ChibiAnimator
var _marker: MeshInstance3D
var _label_3d: Label3D
var _patrol_angle: float = 0.0
var _active: bool = true

func configure(p_id: String, p_label: String, p_arch: String, p_is_boss: bool = false, p_patrol_r: float = 2.2) -> void:
	encounter_id = p_id
	encounter_label = p_label
	enemy_archetype = p_arch
	is_boss = p_is_boss
	patrol_radius = p_patrol_r
	trigger_radius = 3.4 if p_is_boss else 2.6

func _ready() -> void:
	_origin = global_position
	_active = not GameManager.defeated_encounters.get(encounter_id, false)
	visible = _active
	if not _active:
		return

	_rig = ChibiModelBuilder.build_character_rig(enemy_archetype)
	if is_boss:
		_rig.scale = Vector3.ONE * 1.45
	add_child(_rig)
	_anim = ChibiAnimator.new()
	add_child(_anim)
	_anim.bind_rig(_rig)

	# Danger ring on ground
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = trigger_radius * 0.72
	torus.outer_radius = trigger_radius * 0.80
	torus.rings = 16
	torus.ring_segments = 8
	ring.mesh = torus
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.96, 0.25, 0.42, 0.75) if is_boss else Color(0.95, 0.52, 0.24, 0.6)
	rmat.emission_enabled = true
	rmat.emission = rmat.albedo_color
	rmat.emission_energy_multiplier = 1.4
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = rmat
	ring.position = Vector3(0, 0.06, 0)
	add_child(ring)

	# Floating warning crystal
	_marker = MeshInstance3D.new()
	var crystal := SphereMesh.new()
	crystal.radius = 0.24 if is_boss else 0.17
	crystal.height = 0.48 if is_boss else 0.34
	crystal.radial_segments = 6
	crystal.rings = 4
	_marker.mesh = crystal
	var mmat := StandardMaterial3D.new()
	mmat.albedo_color = Color(1.0, 0.22, 0.45) if is_boss else Color(1.0, 0.72, 0.22)
	mmat.emission_enabled = true
	mmat.emission = mmat.albedo_color
	mmat.emission_energy_multiplier = 2.0
	_marker.material_override = mmat
	_marker.position = Vector3(0, 3.6 if is_boss else 2.25, 0)
	add_child(_marker)

	_label_3d = Label3D.new()
	_label_3d.text = ("BOSS: " if is_boss else "") + encounter_label
	_label_3d.font_size = 44 if is_boss else 34
	_label_3d.modulate = Color(1.0, 0.48, 0.72) if is_boss else Color(1.0, 0.88, 0.56)
	_label_3d.outline_size = 10
	_label_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label_3d.position = Vector3(0, 4.35 if is_boss else 2.85, 0)
	add_child(_label_3d)

func _process(delta: float) -> void:
	if not _active:
		return
	_patrol_angle += delta * (0.45 if is_boss else 0.85)
	if patrol_radius > 0.1 and not is_boss:
		var target := _origin + Vector3(cos(_patrol_angle) * patrol_radius, 0.0, sin(_patrol_angle) * patrol_radius)
		var dir := target - global_position
		dir.y = 0.0
		if dir.length() > 0.05:
			global_position = global_position.lerp(target, delta * 3.0)
			if _rig:
				_rig.rotation.y = lerp_angle(_rig.rotation.y, atan2(dir.x, dir.z), delta * 6.0)
			if _anim:
				_anim.set_moving(true)
	if _marker:
		_marker.rotate_y(delta * 2.2)
		_marker.position.y = (3.6 if is_boss else 2.25) + sin(_patrol_angle * 3.0) * 0.14

func is_active() -> bool:
	return _active

func distance_to_player(player_pos: Vector3) -> float:
	var a := Vector2(global_position.x, global_position.z)
	var b := Vector2(player_pos.x, player_pos.z)
	return a.distance_to(b)

func trigger_battle() -> void:
	if not _active:
		return
	_active = false
	encounter_triggered.emit(encounter_id, encounter_label)
