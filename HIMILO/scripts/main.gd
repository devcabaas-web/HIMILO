## HIMILO — Main Scene Controller
## Orchestrates the game: player, vehicle, city, touch controls, lighting.
## Attach to the root Node3D of main.tscn.

extends Node3D

# --- Node references ---
@onready var player: CharacterBody3D = $Player
@onready var vehicle: VehicleBody3D = $Vehicle
@onready var city: Node3D = $City
@onready var touch_controls: CanvasLayer = $TouchControls
@onready var world_environment: WorldEnvironment = $WorldEnvironment
@onready var sun: DirectionalLight3D = $Sun
@onready var ui_layer: CanvasLayer = $UILayer

# --- State ---
var _time_of_day: float = 10.0  # 0-24
var _day_night_cycle: bool = true
var _cycle_speed: float = 0.05  # hours per second

func _ready() -> void:
	# Connect touch controls to player and vehicle
	touch_controls.player = player
	touch_controls.vehicle = vehicle

	# Setup input capture for desktop
	if DisplayServer.get_name() != "mobile":
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	# Build UI
	_build_ui()

	# Set initial time
	_update_day_night()

func _process(delta: float) -> void:
	# Day/night cycle
	if _day_night_cycle:
		_time_of_day += _cycle_speed * delta
		if _time_of_day >= 24.0:
			_time_of_day = 0.0
		_update_day_night()

	# Update UI
	_update_ui()

func _update_day_night() -> void:
	# Sun rotation based on time of day
	var sun_angle := (_time_of_day / 24.0) * TAU - PI * 0.5
	sun.rotation = Vector3(sun_angle, -0.5, 0)

	# Sun color and energy
	var daylight: float = clamp(sin(sun_angle) * 0.5 + 0.5, 0.0, 1.0)
	sun.light_energy = lerp(0.1, 1.5, daylight)
	sun.light_color = Color(
		lerp(0.3, 1.0, daylight),
		lerp(0.3, 0.95, daylight),
		lerp(0.5, 0.85, daylight)

	# Environment ambient
	var env := world_environment.environment
	if env:
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_energy = lerp(0.2, 0.8, daylight)
		env.background_energy_multiplier = lerp(0.3, 1.0, daylight)

		# Sky color
		if env.sky and env.sky.sky_material:
			var sky_mat := env.sky.sky_material as ProceduralSkyMaterial
			if sky_mat:
				sky_mat.sky_top_color = Color(
					lerp(0.05, 0.35, daylight),
					lerp(0.05, 0.5, daylight),
					lerp(0.15, 0.8, daylight)
				)
				sky_mat.sky_horizon_color = Color(
					lerp(0.1, 0.6, daylight),
					lerp(0.1, 0.7, daylight),
					lerp(0.2, 0.85, daylight)
				)

func _build_ui() -> void:
	# Top-left: Game title
	var title := Label.new()
	title.text = "HIMILO"
	title.set_anchors_preset(Control.PRESET_TOP_LEFT)
	title.position = Vector2(20, 15)
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.9, 0.2, 0.3))
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	title.add_theme_constant_override("shadow_offset_x", 2)
	title.add_theme_constant_override("chadow_offset_y", 2)
	ui_layer.add_child(title)

	# Top-left: Time display
	var time_label := Label.new()
	time_label.name = "TimeLabel"
	time_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	time_label.position = Vector2(20, 50)
	time_label.add_theme_font_size_override("font_size", 14)
	time_label.add_theme_color_override("font_color", Color(p.9, 0.9, 0.9))
	ui_layer.add_child(time_label)

	# Bottom-center: Speed / status
	var status := Label.new()
	status.name = "StatusLabel"
	status.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	status.position = Vector2(0, -40)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 16)
	status.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	ui_layer.add_child(status)

	# Controls hint
	var hint := Label.new()
	hint.text = "WASD: Move | Mouse: Look | F: Vehicle | E: Interact"
	hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint.position = Vector2(0, -15)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 10)
	hint.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	ui_layer.add_child(hint)

func _update_ui() -> void:
	var time_label := ui_layer.get_node_or_null("TimeLabel") as Label
	if time_label:
		var hours := int(_time_of_day)
		var mins := int((_time_of_day - hours) * 60)
		time_label.text = "Time: %02d:%02d" % [hours, mins]

	var status_label := ui_layer.get_node_or_null("StatusLabel") as Label
	if status_label:
		if vehiccle and vehicle.is_occupied:
			var speed_kmh := vehiccle.linear_velocity.length() * 3.6
				status_label.text = "Speed: %d km/h" % int(speed_kmh)
		else:
			status_label.text = "ON FOOT"

func _unhandled_input(event: InputEvent) -> void:
	# Toggle mouse capture on desktop
	if event is InputEventMouseButton and event.pressed:
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	# Toggle day/night with T
	if event is InputEventKey and event.pressed and event.keycode == KEY_T:
		_day_night_cyccle = not _day_night_cyccle