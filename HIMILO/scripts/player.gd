## HIMILO — Third-Person Player Controller
## Uses CharacterBody3D for physics-based movement.
## Visual: rigged GLB character (casual-walker, CC0) instanced in player.tscn.
## Animations: idle / walk / wave / look_around (from the GLB).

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
## The GLB is Y-up and faces -Z; rotate the model so it faces the move direction.
@export var model_yaw_offset: float = 180.0

# --- Node references ---
@onready var head: Node3D = $Head
@onready var camera_pivot: Node3D = $Head/CameraPivot
@onready var spring_arm: SpringArm3D = $Head/CameraPivot/SpringArm3D
@onready var camera: Camera3D = $Head/CameraPivot/SpringArm3D/Camera3D
@onready var model: Node3D = $Model

# --- Animation ---
var _anim: AnimationPlayer = null
var _current_clip: String = ""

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
	collision_layer = 2
	collision_mask = 1
	_find_animation_player()

func _find_animation_player() -> void:
	# The imported GLB scene contains an AnimationPlayer with the clips.
	var found := find_children("*", "AnimationPlayer", true, false)
	if found.size() > 0:
		_anim = found[0] as AnimationPlayer
		_play("idle")

func _play(clip: String) -> void:
	if _anim == null:
		return
	if not _anim.has_animation(clip):
		return
	if _current_clip == clip:
		return
	_current_clip = clip
	_anim.play(clip)

func _unhandled_input(event: InputEvent) -> void:
	if not can_move or is_in_vehicle:
		return
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		_camera_yaw -= event.relative.x * mouse_sensitivity
		_camera_pitch -= event.relative.y * mouse_sensitivity
		_camera_pitch = clamp(_camera_pitch, -1.2, 0.3)
		_update_camera_rotation()

func _physics_process(delta: float) -> void:
	if not can_move or is_in_vehicle:
		velocity = Vector3.ZERO
		return

	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = jump_velocity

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

	is_running = input_dir.length() > 0.8
	var current_speed := run_speed if is_running else walk_speed

	var direction := Vector3.ZERO
	if input_dir.length() > 0.01:
		var basis := Basis(Vector3.UP, _camera_yaw)
		direction = (basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	velocity.x = direction.x * current_speed
	velocity.z = direction.z * current_speed
	move_and_slide()

	if direction.length() > 0.01:
		var target_angle := atan2(direction.x, direction.z)
		rotation.y = lerp_angle(rotation.y, target_angle, delta * 10.0)

	if _is_touch_looking and _touch_look_input.length() > 0.01:
		_camera_yaw -= _touch_look_input.x * touch_camera_sensitivity
		_camera_pitch -= _touch_look_input.y * touch_camera_sensitivity
		_camera_pitch = clamp(_camera_pitch, -1.2, 0.3)
		_touch_look_input = Vector2.ZERO
		_update_camera_rotation()

	_update_animation(input_dir.length())

func _update_camera_rotation() -> void:
	camera_pivot.rotation.y = _camera_yaw
	camera_pivot.rotation.x = _camera_pitch

func _update_animation(move_amount: float) -> void:
	if move_amount > 0.1 and is_on_floor():
		_play("walk")
	else:
		_play("idle")

# --- Touch input API (called by TouchControls node) ---
func set_touch_move_input(value: Vector2) -> void:
	_touch_move_input = value

func set_touch_look_input(value: Vector2) -> void:
	_touch_look_input = value
	_is_touch_looking = true

func release_touch_look() -> void:
	_is_touch_looking = false
