## HIMILO — Third-Person Player Controller
## Uses CharacterBody3D for physics-based movement.
## Composes a humanoid mesh from multiple MeshInstance3D nodes with PBR materials.
## This is a procedural prototype asset — designed to be replaced by a GLTF model.

extends CharacterBody3D

# --- Exported properties ---
@export var walk_speed: float = 3.0
@export var run_speed: float = 6.0
@export var jump_velocity: float = 4.5
@export var mouse_sensitivity: float = 0.003
@export var touch_camera_sensitivity: float = 0.005
@export var camera_distance: float = 4.5
@export var camera_height: float = 1.8
@export var camera_smoothing: float = 8.0
@export var gravity: float = 9.8

# --- Node references ---
@onready var head: Node3D = $Head
@onready var camera_pivot: Node3D = $Head/CameraPivot
@onready var spring_arm: SpringArm3D = $Head/CameraPivot/SpringArm3D
@onready var camera: Camera3D = $Head/CameraPivot/SpringArm3D/Camera3D
@onready var anim_player: AnimationPlayer = $AnimationPlayer

# --- State ---
var is_running: bool = false
var is_in_vehicle: bool = false
var can_move: bool = true
var _touch_move_input: Vector2 = Vector2.ZERO
var _touch_look_input: Vector2 = Vector2.ZERO
var _camera_yaw: float = 0.0
var _camera_pitch: float = -0.15
var _is_touch_looking: bool = false

func _ready() -> void:
	# Set collision layer
	collision_layer = 2
	collision_mask = 1
	# Build procedural humanoid mesh
	_build_humanoid_mesh()
	# Connect touch signals
	_connect_touch_signals()

func _unhandled_input(event: InputEvent) -> void:
	if not can_move or is_in_vehicle:
		return
	# Mouse look (desktop)
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		_camera_yaw -= event.relative.x * mouse_sensitivity
		_camera_pitch -= event.relative.y * mouse_sensitivity
		_camera_pitch = clamp(_camera_pitch, -1.2, 0.3)
		_update_camera_rotation()

func _physics_process(delta: float) -> void:
	if not can_move or is_in_vehicle:
		velocity = Vector3.ZERO
		return

	# Gravity
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Jump
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = jump_velocity

	# Movement input — keyboard + touch
	var input_dir := Vector2.ZERO
	if Input.is_action_pressed("move_forward"):
		input_dir.y -= 1.0
	if Input.is_action_pressed("move_back"):
		input_dir.y += 1.0
	if Input.is_action_pressed("move_left"):
		input_dir.x -= 1.0
	if Input.is_action_pressed("move_right"):
		input_dir.x += 1.0
	input_dir += _touch_move_input
	input_dir = input_dir.limit_length(1.0)

	# Running
	is_running = Input.is_action_pressed("ui_accept") or input_dir.length() > 0.8
	var current_speed := run_speed if is_running else walk_speed

	# Direction relative to camera yaw
	var direction := Vector3.ZERO
	if input_dir.length() > 0.01:
		var basis := Basis(Vector3.UP, _camera_yaw)
		direction = (basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	# Apply velocity
	velocity.x = direction.x * current_speed
	velocity.z = direction.z * current_speed
	move_and_slide()

	# Rotate character toward movement direction
	if direction.length() > 0.01:
		var target_angle := atan2(direction.x, direction.z)
		rotation.y = lerp_angle(rotation.y, target_angle, delta * 10.0)

	# Update touch look
	if _is_touch_looking and _touch_look_input.length() > 0.01:
		_camera_yaw -= _touch_look_input.x * touch_camera_sensitivity
		_camera_pitch -= _touch_look_input.y * touch_camera_sensitivity
		_camera_pitch = clamp(_camera_pitch, -1.2, 0.3)
		_touch_look_input = Vector2.ZERO
		_update_camera_rotation()

	# Animate
	_update_animation(input_dir.length())

func _update_camera_rotation() -> void:
	camera_pivot.rotation.y = _camera_yaw
	camera_pivot.rotation.x = _camera_pitch

func _update_animation(move_amount: float) -> void:
	if anim_player and anim_player.has_animation("walk"):
		if move_amount > 0.1 and is_on_floor():
			if is_running and anim_player.has_animation("run"):
				anim_player.play("run")
			else:
				anim_player.play("walk")
		else:
			anim_player.play("idle")

# --- Touch input API (called by TouchControls node) ---
func set_touch_move_input(value: Vector2) -> void:
	_touch_move_input = value

func set_touch_look_input(value: Vector2) -> void:
	_touch_look_input = value
	_is_touch_looking = true

func release_touch_look() -> void:
	_is_touch_looking = false

# --- Procedural humanoid mesh builder ---
func _build_humanoid_mesh() -> void:
	# Materials
	var skin_mat: StandardMaterial3D = load("res://materials/skin.tres")
	var denim_mat: StandardMaterial3D = load("res://materials/fabric_denim.tres")

	# Head (sphere, scaled)
	var head_mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.12
	sphere.height = 0.24
	head_mesh.mesh = sphere
	head_mesh.material_override = skin_mat
	head_mesh.position = Vector3(0, 1.65, 0)
	add_child(head_mesh)

	# Neck
	var neck_mesh := MeshInstance3D.new()
	var neck_cyl := CylinderMesh.new()
	neck_cyl.top_radius = 0.05
	neck_cyl.bottom_radius = 0.06
	neck_cyl.height = 0.08
	neck_mesh.mesh = neck_cyl
	neck_mesh.material_override = skin_mat
	neck_mesh.position = Vector3(0, 1.50, 0)
	add_child(neck_mesh)

	# Torso (box, tapered look via scale)
	var torso_mesh := MeshInstance3D.new()
	var torso_box := BoxMesh.new()
	torso_box.size = Vector3(0.32, 0.45, 0.18)
	torso_mesh.mesh = torso_box
	torso_mesh.material_override = denim_mat
	torso_mesh.position = Vector3(0, 1.20, 0)
	add_child(torso_mesh)

	# Hips
	var hips_mesh := MeshInstance3D.new()
	var hips_box := BoxMesh.new()
	hex_box = BoxMesh.new()
	hex_box.size = Vector3(0.28, 0.15, 0.16)
	hex_mesh.mesh = hex_box
	hex_mesh.material_override = denim_mat
	hex_mesh.position = Vector3(0, 0.92, 0)
	add_child(hex_mesh)

	# Left leg (upper + lower)
	for side in [-1, 1]:
		var upper_leg := MeshInstance3D.new()
		var ul_cyl := CylinderMesh.new()
		ul_cyl.top_radius = 0.07
		ul_cyl.bottom_radius = 0.06
		ul_cyl.height = 0.38
		upper_leg.mesh = ul_cyl
		upper_leg.material_override = denim_mat
		upper_leg.position = Vector3(0.09 * side, 0.68, 0)
		add_child(upper_leg)

		var lower_leg := MeshInstance3D.new()
		var ll_cyl := CylinderMesh.new()
		ll_cyl.top_radius = 0.055
		ll_cyl.bottom_radius = 0.04
		ll_cyl.height = 0.38
		lower_leg.mesh = ll_cyl
		lower_leg.material_override = denim_mat
		lower_leg.position = Vector3(0.09 * side, 0.30, 0)
		add_child(lower_leg)

		# Foot
		var foot := MeshInstance3D.new()
		var foot_box := BoxMesh.new()
		foot_box.size = Vector3(0.08, 0.06, 0.20)
		foot.mesh = foot_box
		foot.material_override = load("res://materials/rubber.tres")
		foot.position = Vector3(0.09 * side, 0.08, 0.04)
		add_child(foot)

		# Arm (upper + lower)
		var upper_arm := MeshInstance3D.new()
		var ua_cyl := CylinderMesh.new()
		ua_cyl.top_radius = 0.05
		ua_cyl.bottom_radius = 0.04
		ua_cyl.height = 0.28
		upper_arm.mesh = ua_cyl
		upper_arm.material_override = denim_mat
		upper_arm.position = Vector3(0.22 * side, 1.28, 0)
		add_child(upper_arm)

		var lower_arm := MeshInstance3D.new()
		var la_cyl := CylinderMesh.new()
		la_cyl.top_radius = 0.04
		la_cyl.bottom_radius = 0.03
		la_cyl.height = 0.26
		lower_arm.mesh = la_cyl
		lower_arm.material_override = skin_mat
		lower_arm.position = Vector3(0.22 * side, 1.02, 0)
		add_child(lower_arm)

		# Hand
		var hand := MeshInstance3D.new()
		var hand_sphere := SphereMesh.new()
		hand_sphere.radius = 0.04
		hand_sphere.height = 0.08
		hand.mesh = hand_sphere
		hand.material_override = skin_mat
		hand.position = Vector3(0.22 * side, 0.86, 0)
		add_child(hand)

	# Collision shape (capsule, invisible)
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.25
	cap.height = 1.7
	col.shape = cap
	col.position = Vector3(0, 0.85, 0)
	add_child(col)

func _connect_touch_signals() -> void:
	# Touch signals are connected by the TouchControls node in the main scene
	pass