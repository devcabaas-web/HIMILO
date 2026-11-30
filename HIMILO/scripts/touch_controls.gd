## HIMILO — Mobile Touch Controls
## Manages virtual joystick for movement and right-side drag for camera.
## Creates all touch UI programmatically — no external scene files needed.
## Attach this script to a CanvasLayer node in the main scene.

extends CanvasLayer

# --- References (set by main scene) ---
var player: CharacterBody3D = null
var vehicle: VehicleBody3D = null

# --- Touch state ---
var _move_joystick_active: bool = false
var _look_touch_active: bool = false
var _move_touch_index: int = -1
var _look_touch_index: int = -1
var _joystick_center: Vector2 = Vector2.ZERO
var _joystick_current: Vector2 = Vector2.ZERO
var _look_last_pos: Vector2 = Vector2.ZERO

# --- UI nodes ---
var _joystick_base: Control = null
var _joystick_thumb: Control = null
var _joystick_radius: float = 80.0
var _action_buttons: Array[Button] = []

# --- Configuration ---
@export var joystick_deadzone: float = 0.15
@export var look_deadzone: float = 0.1

func _ready() -> void:
	layer = 10
	_build_ui()
	_connect_signals()

func _build_ui() -> void:
	# --- Joystick base (bottom-left) ---
	_joystick_base = Control.new()
	_joystick_base.name = "JoystickBase"
	_joystick_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joystick_base.position = Vector2(40, -200)
	_joystick_base.size = Vector2(160, 160)
	_joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_joystick_base)

	# Visual: circle
	var base_panel := Panel.new()
	base_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	var base_style := StyleBoxFlat.new()
	base_style.bg_color = Color(1, 1, 1, 0.08)
	base_style.border_color = Color(1, 1, 1, 0.15)
	base_style.set_border_width_all(2)
	base_style.set_corner_radius_all(80)
	base_panel.add_theme_stylebox_override("panel", base_style)
	base_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joystick_base.add_child(base_panel)

	# Joystick thumb
	_joystick_thumb = Control.new()
	_joystick_thumb.name = "JoystickThumb"
	_joystick_thumb.size = Vector2(60, 60)
	_joystick_thumb.position = Vector2(50, 50)
	_joystick_thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var thumb_panel := Panel.new()
	thumb_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	var thumb_style := StyleBoxFlat.new()
	thumb_style.bg_color = Color(1, 1, 1, 0.25)
	thumb_style.set_corner_radius_all(30)
	thumb_panel.add_theme_stylebox_override("panel", thumb_style)
	thumb_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joystick_thumb.add_child(thumb_panel)
	_joystick_base.add_child(_joystick_thumb)

	# --- Action buttons (bottom-right) ---
	var button_data := [
		{"text": "E", "name": "InteractButton", "pos": Vector2(-180, -80)},
		{"text": "F", "name": "VehicleButton", "pos": Vector2(-100, -140)},
		{"text": "↑", "name": "JumpButton", "pos": Vector2(-180, -160)},
		{"text": "⏱", "name": "RunButton", "pos": Vector2(-100, -60)},
	]

	for bd in button_data:
		var btn := Button.new()
		btn.name = bd.name
		btn.text = bd.text
		btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		btn.position = bd.pos
		btn.size = Vector2(56, 56)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 20)
		var btn_style := StyleBoxFlat.new()
		btn_style.bg_color = Color(0.1, 0.15, 0.25, 0.6)
		btn_style.border_color = Color(0.5, 0.6, 0.8, 0.4)
		btn_style.set_border_width_all(2)
		btn_style.set_corner_radius_all(28)
		btn.add_theme_stylebox_override("normal", btn_style)
		btn.add_theme_stylebox_override("pressed", btn_style)
		btn.add_theme_stylebox_override("hover", btn_style)
		add_child(btn)
		_action_buttons.append(btn)

	# --- Enter/Exit Vehicle button (larger, center-right) ---
	var enter_btn := Button.new()
	enter_btn.name = "EnterVehicleButton"
	enter_btn.text = "🚗"
	enter_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	enter_btn.position = Vector2(-100, -220)
	enter_btn.size = Vector2(64, 64)
	enter_btn.focus_mode = Control.FOCUS_NONE
	enter_btn.add_theme_font_size_override("font_size", 28)
	var ev_style := StyleBoxFlat.new()
	ev_style.bg_color = Color(0.08, 0.12, 0.28, 0.7)
	ev_style.border_color = Color(0.4, 0.5, 0.8, 0.5)
	ev_style.set_border_width_all(2)
	ev_style.set_corner_radius_all(32)
	enter_btn.add_theme_stylebox_override("normal", ev_style)
	enter_btn.add_theme_stylebox_override("pressed", ev_style)
	enter_btn.add_theme_stylebox_override("hover", ev_style)
	add_child(enter_btn)
	_action_buttons.append(enter_btn)

	# --- Vehicle pedals (shown when in vehicle) ---
	var throttle_btn := Button.new()
	throttle_btn.name = "ThrottleButton"
	throttle_btn.text = "GAS"
	throttle_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	throttle_btn.position = Vector2(-100, -60)
	throttle_btn.size = Vector2(70, 50)
	throttle_btn.focus_mode = Control.FOCUS_NONE
	throttle_btn.add_theme_font_size_override("font_size", 14)
	throttle_btn.visible = false
	add_child(throttle_btn)

	var brake_btn := Button.new()
	brake_btn.name = "BrakeButton"
	brake_btn.text = "BRAKE"
	brake_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	brake_btn.position = Vector2(-180, -60)
	brake_btn.size = Vector2(70, 50)
	brake_btn.focus_mode = Control.FOCUS_NONE
	brake_btn.add_theme_font_size_override("font_size", 14)
	brake_btn.visible = false
	add_child(brake_btn)

func _connect_signals() -> void:
	# Connect action buttons
	for btn in _action_buttons:
		btn.pressed.connect(_on_action_button.bind(btn.name))

	# Touch input for joystick and look
	get_viewport().size_changed.connect(_on_viewport_resized)

func _on_viewport_resized() -> void:
	# Reposition joystick based on screen size
	var vp_size := get_viewport().get_visible_rect().size
	if _joystick_base:
		_joystick_base.position = Vector2(40, vp_size.y - 200)

# --- Touch handling via _input ---
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_handle_touch_press(event.position, event.index)
		else:
			_handle_touch_release(event.index)
	elif event is InputEventScreenDrag:
		_handle_touch_drag(event.position, event.index)

func _handle_touch_press(pos: Vector2, index: int) -> void:
	var vp_size := get_viewport().get_visible_rect().size
	var screen_mid := vp_size.x * 0.5

	if pos.x < screen_mid and not _move_joystick_active:
		# Left side — movement joystick
		_move_joystick_active = true
		_move_touch_index = index
		_joystick_center = pos
		_joystick_current = pos
		_update_joystick_visual()
	elif pos.x >= screen_mid and not _look_touch_active:
		# Right side — camera look
		_look_touch_active = true
		_look_touch_index = index
		_look_last_pos = pos

func _handle_touch_release(index: int) -> void:
	if index == _move_touch_index:
		_move_joystick_active = false
		_move_touch_index = -1
		_joystick_current = _joystick_center
		_update_joystick_visual()
		_set_player_move(Vector2.ZERO)
	elif index == _look_touch_index:
		_look_touch_active = false
		_look_touch_index = -1
		if player:
			player.release_touch_look()

func _handle_touch_drag(pos: Vector2, index: int) -> void:
	if index == _move_touch_index and _move_joystick_active:
		_joystick_current = pos
		_update_joystick_visual()
		var dir := _get_joystick_direction()
		_set_player_move(dir)
	elif index == _look_touch_index and _look_touch_active:
		var delta := pos - _look_last_pos
		_look_last_pos = pos
		if player and delta.length() > look_deadzone * 10.0:
			player.set_touch_look_input(delta)

func _get_joystick_direction() -> Vector2:
	var diff := _joystick_current - _joystick_center
	var dist := diff.length()
	if dist < _joystick_radius * joystick_deadzone:
		return Vector2.ZERO
	var clamped := diff.limit_length(_joystick_radius)
	return clamped / _joystick_radius

func _update_joystick_visual() -> void:
	if not _joystick_thumb:
		return
	var diff := _joystick_current - _joystick_center
	var clamped := diff.limit_length(_joystick_radius)
	_joystick_thumb.position = Vector2(50, 50) + clamped

func _set_player_move(dir: Vector2) -> void:
	if player and is_instance_valid(player):
		player.set_touch_move_input(dir)
	if vehicle and is_instance_valid(vehicle) and vehicle.is_occupied:
		vehicle.set_touch_steer(-dir.x)
		vehicle.set_touch_throttle(-dir.y)

func _on_action_button(button_name: String) -> void:
	match button_name:
		"InteractButton":
			pass  # TODO: interaction raycast
		"VehicleButton":
			_toggle_vehicle()
		"JumpButton":
			if player and is_instance_valid(player) and player.is_on_floor():
				player.velocity.y = player.jump_velocity
		"RunButton":
			pass  # Toggle run mode
		"EnterVehicleButton":
			_toggle_vehicle()

func _toggle_vehicle() -> void:
	if vehicle and is_instance_valid(vehicle):
		if vehicle.is_occupied:
			# Exit vehicle
			vehicle.is_occupied = false
			if player:
				player.is_in_vehicle = false
				player.can_move = true
				player.global_position = vehicle.global_position + Vector3(2, 1, 0)
				player.visible = true
			_show_pedals(false)
		else:
			# Enter vehicle
			var dist := player.global_position.distance_to(vehicle.global_position) if player else 999.0
			if dist < 4.0:
				vehicle.is_occupied = true
				if player:
					player.is_in_vehicle = true
					player.can_move = false
					player.visible = false
				_show_pedals(true)

func _show_pedals(show_it: bool) -> void:
	for btn in _action_buttons:
		if btn.name in ["ThrottleButton", "BrakeButton"]:
			btn.visible = show_it

# --- Pedal touch handling for vehicle ---
func _process(_delta: float) -> void:
	if vehicle and is_instance_valid(vehicle) and vehicle.is_occupied:
		# Check pedal button holds via touch
		pass