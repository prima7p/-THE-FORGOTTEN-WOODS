class_name ExplorerParty
extends CharacterBody3D

@export var move_speed: float = 8.4
@export var rotation_speed: float = 11.0

var camera_ref: IsometricCamera = null
var movement_locked: bool = false

var _leader_rig: Node3D
var _leader_anim: ChibiAnimator
var _followers: Array[Dictionary] = []
var _trail: Array[Vector3] = []
var _footstep_timer: float = 0.0

const TRAIL_MAX_POINTS := 48
const TRAIL_MIN_DIST := 0.22

func _ready() -> void:
	collision_layer = 1
	collision_mask = 1

	var col_shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 1.4
	col_shape.shape = cap
	col_shape.position = Vector3(0, 0.7, 0)
	add_child(col_shape)

	# Build Mira (leader)
	_leader_rig = ChibiModelBuilder.build_character_rig("mira")
	add_child(_leader_rig)
	_leader_anim = ChibiAnimator.new()
	add_child(_leader_anim)
	_leader_anim.bind_rig(_leader_rig)

	call_deferred("_spawn_followers")

func _spawn_followers() -> void:
	var parent_node := get_parent()
	if parent_node == null:
		return
	var follower_specs := [
		{"arch": "elowen", "lag": 8, "offset": Vector3(-1.3, 0, 1.2)},
		{"arch": "rowan", "lag": 16, "offset": Vector3(1.3, 0, 1.6)}
	]
	for spec in follower_specs:
		var fnode := Node3D.new()
		fnode.name = "Follower_" + spec["arch"]
		var rig := ChibiModelBuilder.build_character_rig(spec["arch"])
		fnode.add_child(rig)
		var anim := ChibiAnimator.new()
		fnode.add_child(anim)
		anim.bind_rig(rig)
		parent_node.add_child(fnode)
		fnode.global_position = global_position + spec["offset"]
		_followers.append({
			"node": fnode,
			"anim": anim,
			"lag": spec["lag"]
		})

	_trail.clear()
	for i in range(20):
		_trail.append(global_position)

func teleport_party(pos: Vector3) -> void:
	global_position = pos
	_trail.clear()
	for i in range(20):
		_trail.append(pos)
	for idx in range(_followers.size()):
		var fnode: Node3D = _followers[idx]["node"]
		if is_instance_valid(fnode):
			fnode.global_position = pos + Vector3(-1.2 if idx == 0 else 1.2, 0.0, 1.4 + idx * 0.4)

func _physics_process(delta: float) -> void:
	var input_vec := Vector2.ZERO
	if not movement_locked:
		if Input.is_action_pressed("move_right"):
			input_vec.x += 1.0
		if Input.is_action_pressed("move_left"):
			input_vec.x -= 1.0
		if Input.is_action_pressed("move_down"):
			input_vec.y -= 1.0
		if Input.is_action_pressed("move_up"):
			input_vec.y += 1.0

	var move_dir := Vector3.ZERO
	if input_vec.length_squared() > 0.01:
		input_vec = input_vec.normalized()
		if camera_ref != null and is_instance_valid(camera_ref):
			var basis_vecs := camera_ref.get_horizontal_basis_vectors()
			move_dir = (basis_vecs["right"] * input_vec.x + basis_vecs["forward"] * input_vec.y).normalized()
		else:
			move_dir = Vector3(input_vec.x, 0.0, -input_vec.y).normalized()

	velocity.x = move_dir.x * move_speed
	velocity.z = move_dir.z * move_speed
	velocity.y = 0.0
	move_and_slide()
	global_position.y = 0.0

	var is_moving := move_dir.length_squared() > 0.01
	_leader_anim.set_moving(is_moving)
	if is_moving:
		var target_yaw := atan2(move_dir.x, move_dir.z)
		_leader_rig.rotation.y = lerp_angle(_leader_rig.rotation.y, target_yaw, delta * rotation_speed)
		_footstep_timer -= delta
		if _footstep_timer <= 0.0:
			AudioManager.play_sfx("footstep", 0.12)
			_footstep_timer = 0.30
		if _trail.is_empty() or _trail[0].distance_to(global_position) >= TRAIL_MIN_DIST:
			_trail.push_front(global_position)
			if _trail.size() > TRAIL_MAX_POINTS:
				_trail.pop_back()
	else:
		_footstep_timer = 0.05

	_update_followers(delta)

func _update_followers(delta: float) -> void:
	for entry in _followers:
		var fnode: Node3D = entry["node"]
		var fanim: ChibiAnimator = entry["anim"]
		if not is_instance_valid(fnode):
			continue
		var lag: int = entry["lag"]
		var target_pos := global_position
		if _trail.size() > 0:
			target_pos = _trail[mini(lag, _trail.size() - 1)]
		var diff := target_pos - fnode.global_position
		diff.y = 0.0
		var dist := diff.length()
		if dist > 0.25:
			var step := diff.normalized() * minf(dist, move_speed * 1.05 * delta)
			fnode.global_position += step
			var yaw := atan2(diff.x, diff.z)
			fnode.rotation.y = lerp_angle(fnode.rotation.y, yaw, delta * 9.0)
			fanim.set_moving(true)
		else:
			fanim.set_moving(false)
