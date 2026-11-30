## HIMILO — Drivable Vehicle Controller
## Uses VehicleBody3D for physics-based car simulation.
## Composes a car mesh from multiple MeshInstance3D nodes with PBR materials.
## This is a procedural prototype asset — designed to be replaced by a GLTF model.

extends VehicleBody3D

# --- Exported properties ---
@export var max_engine_force: float = 800.0
@export var max_steer_angle: float = 0.35
@export var steer_speed: float = 3.0
@export var brake_force: float = 2.0
@export var max_speed: float = 30.0  # m/s ~ 108 km/h
@export var friction_slip: float = 4.0
@export var suspension_stiffness: float = 40.0
@export var suspension_travel: float = 0.15
@export var damping_relaxation: float = 2.0
@export var damping_compression: float = 4.0

# --- Node references ---
@onready var wheel_fl: VehicleWheel3D = $WheelFL
@onready var wheel_fr: VehicleWheel3D = $WheelFR
@onready var wheel_rl: VehicleWheel3D = $WheelRL
@onready var wheel_rr: VehicleWheel3D = $WheelRR

# --- State ---
var is_occupied: bool = false
var current_speed: float = 0.0
var _touch_throttle: float = 0.0
var _touch_steer: float = 0.0
var _touch_brake: bool = false

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	_build_vehicle_mesh()
	_configure_wheels()

func _physics_process(delta: float) -> void:
	if not is_occupied:
		# Apply brake when empty
		engine_force = 0.0
		brake = brake_force
		steering = 0.0
		return

	# Input — keyboard + touch
	var throttle := 0.0
	var steer := 0.0
	var handbrake := false

	if Input.is_action_pressed("move_forward"):
		throttle += 1.0
	if Input.is_action_pressed("move_back"):
		throttle -= 1.0
	if Input.is_action_pressed("move_left"):
		steer += 1.0
	if Input.is_action_pressed("move_right"):
		steer -= 1.0
	if Input.is_action_pressed("handbrake"):
		handbrake = true

	# Merge touch input
	throttle += _touch_throttle
	steer += _touch_steer
	throttle = clamp(throttle, -1.0, 1.0)
	steer = clamp(steer, -1.0, 1.0)
	handbrake = handbrake or _touch_brake

	# Speed limiter
	current_speed = linear_velocity.length()
	if current_speed >= max_speed and throttle > 0.0:
		throttle = 0.0

	# Apply engine
	engine_force = throttle * max_engine_force
	# Steering
	steering = lerp(steering, steer * max_steer_angle, delta * steer_speed)
	# Braking
	brake = brake_force if handbrake else (brake_force * 0.1 if throttle == 0.0 else 0.0)

	# Update wheel visuals
	_update_wheel_graphics()

func _configure_wheels() -> void:
	# Front wheels — steering + drive
	wheel_fl.steering = 1.0
	wheel_fr.steering = 1.0
	wheel_fl.use_as_traction = true
	wheel_fr.use_as_traction = true
	# Rear wheels — drive only
	wheel_rl.use_as_traction = true
	wheel_rr.use_as_traction = true

	# Suspension
	for w in [wheel_fl, wheel_fr, wheel_rl, wheel_rr]:
		w.suspension_stiffness = suspension_stiffness
		w.suspension_travel = suspension_travel
		w.damping_relaxation = damping_relaxation
		w.damping_compression = damping_compression
		w.wheel_friction_slip = friction_slip
		w.roll_influence = 0.1

# --- Touch input API ---
func set_touch_throttle(value: float) -> void:
	_touch_throttle = value

func set_touch_steer(value: float) -> void:
	_touch_steer = value

func set_touch_brake(value: bool) -> void:
	_touch_brake = value

# --- Procedural car mesh builder ---
func _build_vehicle_mesh() -> void:
	var paint_mat: StandardMaterial3D = load("res://materials/car_paint.tres")
	var glass_mat: StandardMaterial3D = load("res://materials/glass.tres")
	var rubber_mat: StandardMaterial3D = load("res://materials/rubber.tres")
	var metal_mat: StandardMaterial3D = load("res://materials/metal.tres")

	# --- Body main (lower chassis) ---
	var body := MeshInstance3D.new()
	var body_box := BoxMesh.new()
	body_box.size = Vector3(1.8, 0.5, 4.2)
	body.mesh = body_box
	body.material_override = paint_mat
	body.position = Vector3(0, 0.5, 0)
	add_child(body)

	# --- Cabin (upper section) ---
	var cabin := MeshInstance3D.new()
	var cabin_box := BoxMesh.new()
	cabin_box.size = Vector3(1.6, 0.45, 2.0)
	cabin.mesh = cabin_box
	cabin.material_override = paint_mat
	cabin.position = Vector3(0, 0.95, -0.2)
	add_child(cabin)

	# --- Windshield ---
	var windshield := MeshInstance3D.new()
	var ws_box := BoxMesh.new()
	ws_box.size = Vector3(1.5, 0.35, 0.05)
	windshield.mesh = ws_box
	windshield.material_override = glass_mat
	windshield.position = Vector3(0, 0.95, 0.85)
	windshield.rotation.x = -0.2
	add_child(windshield)

	# --- Rear window ---
	var rear_win := MeshInstance3D.new()
	var rw_box := BoxMesh.new()
	rw_box.size = Vector3(1.5, 0.3, 0.05)
	rear_win.mesh = rw_box
	rear_win.material_override = glass_mat
	rear_win.position = Vector3(0, 0.95, -1.25)
	rear_win.rotation.x = 0.2
	add_child(rear_win)

	# --- Side windows ---
	for side in [-1, 1]:
		var side_win := MeshInstance3D.new()
		var sw_box := BoxMesh.new()
		sw_box.size = Vector3(0.05, 0.3, 1.8)
		side_win.mesh = sw_box
		side_win.material_override = glass_mat
		side_win.position = Vector3(0.78 * side, 0.95, -0.2)
		add_child(side_win)

	# --- Hood ---
	var hood := MeshInstance3D.new()
	var hood_box := BoxMesh.new()
	hood_box.size = Vector3(1.7, 0.1, 1.2)
	hood.mesh = hood_box
	hood.material_override = paint_mat
	hood.position = Vector3(0, 0.72, 1.5)
	add_child(hood)

	# --- Trunk ---
	var trunk := MeshInstance3D.new()
	var trunk_box := BoxMesh.new()
	trunk_box.size = Vector3(1.7, 0.1, 0.8)
	trunk.mesh = trunk_box
	trunk.material_override = paint_mat
	trunk.position = Vector3(0, 0.72, -1.7)
	add_child(trunk)

	# --- Headlights ---
	for side in [-1, 1]:
		var hl := MeshInstance3D.new()
		var hl_box := BoxMesh.new()
		hl_box.size = Vector3(0.3, 0.12, 0.05)
		hl.mesh = hl_box
		var hl_mat := StandardMaterial3D.new()
		hl_mat.albedo_color = Color(0.9, 0.9, 0.8, 1)
		hl_mat.emission_enabled = true
		hl_mat.emission = Color(1.0, 0.95, 0.8, 1)
		hl_mat.emission_energy_multiplier = 1.5
		hl.material_override = hl_mat
		hl.position = Vector3(0.55 * side, 0.55, 2.1)
		add_child(hl)

	# --- Taillights ---
	for side in [-1, 1]:
		var tl := MeshInstance3D.new()
		var tl_box := BoxMesh.new()
		tl_box.size = Vector3(0.3, 0.12, 0.05)
		tl.mesh = tl_box
		var tl_mat := StandardMaterial3D.new()
		tl_mat.albedo_color = Color(0.6, 0.05, 0.05, 1)
		tl_mat.emission_enabled = true
		tl_mat.emission = Color(0.8, 0.05, 0.05, 1)
		tl_mat.emission_energy_multiplier = 0.8
		tl.material_override = tl_mat
		tl.position = Vector3(0.55 * side, 0.55, -2.1)
		add_child(tl)

	# --- Front grille ---
	var grille := MeshInstance3D.new()
	var grille_box := BoxMesh.new()
	grille_box.size = Vector3(0.8, 0.15, 0.05)
	grille.mesh = grille_box
	grille.material_override = metal_mat
	grille.position = Vector3(0, 0.35, 2.12)
	add_child(grille)

	# --- Bumpers ---
	var front_bumper := MeshInstance3D.new()
	var fb_box := BoxMesh.new()
	fb_box.size = Vector3(1.85, 0.15, 0.1)
	front_bumper.mesh = fb_box
	front_bumper.material_override = metal_mat
	front_bumper.position = Vector3(0, 0.3, 2.15)
	add_child(front_bumper)

	var rear_bumper := MeshInstance3D.new()
	var rb_box := BoxMesh.new()
	rb_box.size = Vector3(1.85, 0.15, 0.1)
	rear_bumper.mesh = rb_box
	rear_bumper.material_override = metal_mat
	rear_bumper.position = Vector3(0, 0.3, -2.15)
	add_child(rear_bumper)

	# --- Wheels (visual) ---
	var wheel_positions := [
		Vector3(-0.85, 0.3, 1.3),   # FL
		Vector3(0.85, 0.3, 1.3),    # FR
		Vector3(-0.85, 0.3, -1.3),  # RL
		Vector3(0.85, 0.3, -1.3),   # RR
	]
	for i in range(4):
		var wheel := MeshInstance3D.new()
		var tire := CylinderMesh.new()
		tire.top_radius = 0.32
		tire.bottom_radius = 0.32
		tire.height = 0.20
		wheel.mesh = tire
		wheel.material_override = rubber_mat
		wheel.rotation.z = PI / 2.0
		wheel.position = wheel_positions[i]
		add_child(wheel)

		# Rim
		var rim := MeshInstance3D.new()
		var rim_cyl := CylinderMesh.new()
		rim_cyl.top_radius = 0.18
		rim_cyl.bottom_radius = 0.18
		rim_cyl.height = 0.22
		rim.mesh = rim_cyl
		rim.material_override = metal_mat
		rim.rotation.z = PI / 2.0
		rim.position = wheel_positions[i]
		add_child(rim)

	# --- Collision shape ---
	var col := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(1.8, 1.0, 4.2)
	col.shape = box_shape
	col.position = Vector3(0, 0.6, 0)
	add_child(col)

func _update_wheel_graphics() -> void:
	# Rotate wheels based on speed (visual only — VehicleWheel3D handles physics)
	pass
