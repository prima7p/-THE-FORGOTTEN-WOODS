class_name IsometricCamera
extends Node3D

@export var follow_speed: float = 7.5
@export var zoom_speed: float = 10.0
@export var pan_speed: float = 18.0
@export var min_zoom: float = 11.0
@export var max_zoom: float = 28.0
@export var default_zoom: float = 18.5
@export var pitch_degrees: float = -45.0
@export var yaw_degrees: float = 45.0
@export var allow_keyboard_pan: bool = false
@export var boundary_min: Vector2 = Vector2(-34.0, -34.0)
@export var boundary_max: Vector2 = Vector2(34.0, 34.0)

var camera: Camera3D
var pivot: Node3D
var follow_target: Node3D = null

var _target_focus: Vector3 = Vector3.ZERO
var _target_zoom: float = 18.5
var _current_zoom: float = 18.5
var _target_yaw: float = 45.0
var _is_dragging: bool = false
var _shake_intensity: float = 0.0

func _ready() -> void:
	_target_zoom = default_zoom
	_current_zoom = default_zoom
	_target_yaw = yaw_degrees

	pivot = Node3D.new()
	pivot.name = "CameraPivot"
	add_child(pivot)

	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.fov = 38.0
	camera.near = 0.1
	camera.far = 220.0
	camera.current = true
	pivot.add_child(camera)

	_apply_rig_transform(true)

func set_follow_target(node: Node3D) -> void:
	follow_target = node
	if follow_target:
		_target_focus = follow_target.global_position

func focus_on(world_pos: Vector3, immediate: bool = false) -> void:
	follow_target = null
	_target_focus = _clamp_focus(world_pos)
	if immediate:
		global_position = _target_focus

func set_bounds(min_xz: Vector2, max_xz: Vector2) -> void:
	boundary_min = min_xz
	boundary_max = max_xz
	_target_focus = _clamp_focus(_target_focus)

func trigger_shake(intensity: float = 0.35) -> void:
	_shake_intensity = maxf(_shake_intensity, intensity)

func zoom_by(delta_zoom: float) -> void:
	_target_zoom = clampf(_target_zoom + delta_zoom, min_zoom, max_zoom)

func get_camera_yaw_radians() -> float:
	return deg_to_rad(pivot.rotation_degrees.y)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			zoom_by(-1.6)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			zoom_by(1.6)
		elif event.button_index == MOUSE_BUTTON_RIGHT or event.button_index == MOUSE_BUTTON_MIDDLE:
			_is_dragging = event.pressed
	elif event is InputEventMouseMotion and _is_dragging:
		follow_target = null
		var right := _get_flat_right()
		var forward := _get_flat_forward()
		var drag_scale := _current_zoom * 0.0022
		_target_focus -= right * (event.relative.x * drag_scale)
		_target_focus += forward * (event.relative.y * drag_scale)
		_target_focus = _clamp_focus(_target_focus)

func _process(delta: float) -> void:
	if Input.is_action_pressed("camera_zoom_in"):
		zoom_by(-14.0 * delta)
	if Input.is_action_pressed("camera_zoom_out"):
		zoom_by(14.0 * delta)
	if Input.is_action_pressed("camera_rotate_left"):
		_target_yaw -= 55.0 * delta
	if Input.is_action_pressed("camera_rotate_right"):
		_target_yaw += 55.0 * delta

	if allow_keyboard_pan:
		var pan_vec := Vector2.ZERO
		if Input.is_action_pressed("move_right"):
			pan_vec.x += 1.0
		if Input.is_action_pressed("move_left"):
			pan_vec.x -= 1.0
		if Input.is_action_pressed("move_down"):
			pan_vec.y -= 1.0
		if Input.is_action_pressed("move_up"):
			pan_vec.y += 1.0
		if pan_vec.length_squared() > 0.01:
			follow_target = null
			pan_vec = pan_vec.normalized()
			var right := _get_flat_right()
			var forward := _get_flat_forward()
			_target_focus += (right * pan_vec.x + forward * pan_vec.y) * pan_speed * delta
			_target_focus = _clamp_focus(_target_focus)

	if follow_target != null and is_instance_valid(follow_target):
		_target_focus = _clamp_focus(follow_target.global_position)

	var t_pos := 1.0 - exp(-follow_speed * delta)
	global_position = global_position.lerp(_target_focus, t_pos)

	var t_zoom := 1.0 - exp(-zoom_speed * delta)
	_current_zoom = lerpf(_current_zoom, _target_zoom, t_zoom)
	pivot.rotation_degrees.y = lerpf(pivot.rotation_degrees.y, _target_yaw, t_zoom)
	_apply_rig_transform(false)

	if _shake_intensity > 0.005:
		camera.h_offset = randf_range(-_shake_intensity, _shake_intensity)
		camera.v_offset = randf_range(-_shake_intensity, _shake_intensity)
		_shake_intensity = lerpf(_shake_intensity, 0.0, delta * 12.0)
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0

func _get_flat_right() -> Vector3:
	var r := pivot.global_transform.basis.x
	r.y = 0.0
	return r.normalized() if r.length_squared() > 0.0001 else Vector3.RIGHT

func _get_flat_forward() -> Vector3:
	var f := -pivot.global_transform.basis.z
	f.y = 0.0
	return f.normalized() if f.length_squared() > 0.0001 else Vector3.FORWARD

func get_horizontal_basis_vectors() -> Dictionary:
	return {"right": _get_flat_right(), "forward": _get_flat_forward()}

func _apply_rig_transform(snap_yaw: bool) -> void:
	if pivot == null or camera == null:
		return
	if snap_yaw:
		pivot.rotation_degrees.y = _target_yaw
	pivot.rotation_degrees.x = pitch_degrees
	camera.position = Vector3(0.0, 0.0, _current_zoom)
	camera.rotation = Vector3.ZERO

func _clamp_focus(pos: Vector3) -> Vector3:
	return Vector3(
		clampf(pos.x, boundary_min.x, boundary_max.x),
		0.0,
		clampf(pos.z, boundary_min.y, boundary_max.y)
	)
