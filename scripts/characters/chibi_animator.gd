class_name ChibiAnimator
extends Node

enum AnimState {
	IDLE,
	WALK,
	ATTACK,
	SKILL,
	HIT,
	DEATH
}

var rig: Node3D
var body_pivot: Node3D
var head_pivot: Node3D
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var glow_node: Node3D

var current_state: AnimState = AnimState.IDLE
var _time: float = 0.0
var _base_head_y: float = 1.18
var _is_locked: bool = false

func bind_rig(p_rig: Node3D) -> void:
	rig = p_rig
	body_pivot = rig.get_node_or_null("BodyPivot")
	head_pivot = rig.get_node_or_null("BodyPivot/HeadPivot")
	left_arm = rig.get_node_or_null("BodyPivot/LeftArm")
	right_arm = rig.get_node_or_null("BodyPivot/RightArm")
	left_leg = rig.get_node_or_null("BodyPivot/LeftLeg")
	right_leg = rig.get_node_or_null("BodyPivot/RightLeg")
	glow_node = rig.get_node_or_null("BodyPivot/GlowNode")
	if head_pivot:
		_base_head_y = head_pivot.position.y

func set_moving(is_moving: bool) -> void:
	if _is_locked or current_state == AnimState.DEATH:
		return
	current_state = AnimState.WALK if is_moving else AnimState.IDLE

func _process(delta: float) -> void:
	if rig == null or body_pivot == null:
		return
	_time += delta

	if glow_node:
		glow_node.rotate_y(delta * 1.4)

	if _is_locked or current_state == AnimState.DEATH:
		return

	if current_state == AnimState.IDLE:
		var breath := sin(_time * 3.0)
		body_pivot.position.y = absf(breath) * 0.045
		body_pivot.scale = Vector3(1.0 + breath * 0.015, 1.0 - breath * 0.015, 1.0 + breath * 0.015)
		if head_pivot:
			head_pivot.rotation_degrees.z = sin(_time * 1.8) * 3.5
			head_pivot.position.y = _base_head_y
		if left_arm:
			left_arm.rotation_degrees.x = lerpf(left_arm.rotation_degrees.x, sin(_time * 2.2) * 5.0, delta * 8.0)
		if right_arm:
			right_arm.rotation_degrees.x = lerpf(right_arm.rotation_degrees.x, -sin(_time * 2.2) * 5.0, delta * 8.0)
		if left_leg:
			left_leg.rotation_degrees.x = lerpf(left_leg.rotation_degrees.x, 0.0, delta * 10.0)
		if right_leg:
			right_leg.rotation_degrees.x = lerpf(right_leg.rotation_degrees.x, 0.0, delta * 10.0)
	elif current_state == AnimState.WALK:
		var stride := sin(_time * 12.0)
		var hop := absf(sin(_time * 12.0))
		body_pivot.position.y = hop * 0.11
		body_pivot.scale = Vector3(1.0, 1.0 + hop * 0.04, 1.0)
		if head_pivot:
			head_pivot.rotation_degrees.z = stride * 6.0
		if left_leg:
			left_leg.rotation_degrees.x = stride * 34.0
		if right_leg:
			right_leg.rotation_degrees.x = -stride * 34.0
		if left_arm:
			left_arm.rotation_degrees.x = -stride * 28.0
		if right_arm:
			right_arm.rotation_degrees.x = stride * 28.0

func play_attack() -> void:
	if rig == null or body_pivot == null or current_state == AnimState.DEATH:
		return
	_is_locked = true
	current_state = AnimState.ATTACK
	var tw := create_tween()
	tw.tween_property(body_pivot, "position", Vector3(0, 0.16, 0.42), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if right_arm:
		tw.parallel().tween_property(right_arm, "rotation_degrees:x", -95.0, 0.14)
	tw.tween_property(body_pivot, "position", Vector3.ZERO, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if right_arm:
		tw.parallel().tween_property(right_arm, "rotation_degrees:x", 0.0, 0.18)
	tw.finished.connect(func():
		_is_locked = false
		if current_state != AnimState.DEATH:
			current_state = AnimState.IDLE
	)

func play_skill() -> void:
	if rig == null or body_pivot == null or current_state == AnimState.DEATH:
		return
	_is_locked = true
	current_state = AnimState.SKILL
	var tw := create_tween()
	tw.tween_property(body_pivot, "position:y", 0.36, 0.18).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(body_pivot, "rotation_degrees:y", 360.0, 0.38).set_trans(Tween.TRANS_CUBIC)
	if left_arm:
		tw.parallel().tween_property(left_arm, "rotation_degrees:x", -110.0, 0.18)
	if right_arm:
		tw.parallel().tween_property(right_arm, "rotation_degrees:x", -110.0, 0.18)
	tw.tween_property(body_pivot, "position:y", 0.0, 0.18)
	if left_arm:
		tw.parallel().tween_property(left_arm, "rotation_degrees:x", 0.0, 0.18)
	if right_arm:
		tw.parallel().tween_property(right_arm, "rotation_degrees:x", 0.0, 0.18)
	tw.finished.connect(func():
		body_pivot.rotation_degrees.y = 0.0
		_is_locked = false
		if current_state != AnimState.DEATH:
			current_state = AnimState.IDLE
	)

func play_hit() -> void:
	if rig == null or body_pivot == null or current_state == AnimState.DEATH:
		return
	_is_locked = true
	current_state = AnimState.HIT
	_flash_meshes(Color(1.0, 0.25, 0.25))
	var tw := create_tween()
	tw.tween_property(body_pivot, "position", Vector3(0, 0.08, -0.26), 0.09)
	tw.parallel().tween_property(body_pivot, "rotation_degrees:x", -18.0, 0.09)
	tw.tween_property(body_pivot, "position", Vector3.ZERO, 0.14)
	tw.parallel().tween_property(body_pivot, "rotation_degrees:x", 0.0, 0.14)
	tw.finished.connect(func():
		_is_locked = false
		if current_state != AnimState.DEATH:
			current_state = AnimState.IDLE
	)

func play_death() -> void:
	if rig == null or body_pivot == null:
		return
	_is_locked = true
	current_state = AnimState.DEATH
	var tw := create_tween()
	tw.tween_property(body_pivot, "rotation_degrees:x", -88.0, 0.35).set_trans(Tween.TRANS_BOUNCE)
	tw.parallel().tween_property(body_pivot, "position:y", 0.18, 0.35)
	tw.tween_property(body_pivot, "scale", Vector3(0.05, 0.05, 0.05), 0.30).set_delay(0.15)

func _flash_meshes(flash_col: Color) -> void:
	var flash_mat := StandardMaterial3D.new()
	flash_mat.albedo_color = flash_col
	flash_mat.emission_enabled = true
	flash_mat.emission = flash_col
	flash_mat.emission_energy_multiplier = 1.6
	var originals: Array[Dictionary] = []
	_collect_mesh_instances(rig, originals)
	for entry in originals:
		var mi: MeshInstance3D = entry["node"]
		mi.material_override = flash_mat
	var timer := get_tree().create_timer(0.16)
	timer.timeout.connect(func():
		for entry in originals:
			var mi: MeshInstance3D = entry["node"]
			if is_instance_valid(mi):
				mi.material_override = entry["mat"]
	)

func _collect_mesh_instances(node: Node, out: Array[Dictionary]) -> void:
	if node is MeshInstance3D:
		out.append({"node": node, "mat": node.material_override})
	for child in node.get_children():
		_collect_mesh_instances(child, out)
