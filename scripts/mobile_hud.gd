extends Control

signal interact_requested

var player: Node3D
var active_touches: Dictionary = {}
var joystick_touch := -1
var joystick_vector := Vector2.ZERO
var jump_touches: Array[int] = []
var run_touches: Array[int] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process_input(true)
	queue_redraw()

func _input(event: InputEvent) -> void:
	var screen_size := get_viewport_rect().size
	if event is InputEventScreenTouch:
		if event.pressed:
			_handle_touch_start(event.index, event.position, screen_size)
		else:
			_handle_touch_end(event.index)
	elif event is InputEventScreenDrag:
		_handle_drag(event.index, event.position, event.relative, screen_size)

func _handle_touch_start(index: int, pos: Vector2, size: Vector2) -> void:
	var jump_center := Vector2(size.x * 0.88, size.y * 0.78)
	var run_center := Vector2(size.x * 0.70, size.y * 0.86)
	var interact_center := Vector2(size.x * 0.88, size.y * 0.57)
	if pos.distance_to(jump_center) <  sixty():
		active_touches[index] = "jump"
		jump_touches.append(index)
		Input.action_press("jump")
	elif pos.distance_to(run_center) < sixty():
		active_touches[index] = "run"
		run_touches.append(index)
		if player: player.set_sprinting(true)
	elif pos.distance_to(interact_center) < sixty():
		active_touches[index] = "interact"
		interact_requested.emit()
	elif pos.x < size.x * 0.42 and pos.y > size.y * 0.53 and joystick_touch == -1:
		active_touches[index] = "joystick"
		joystick_touch = index
		_update_joystick(pos, size)
	elif pos.x > size.x * 0.43:
		active_touches[index] = "camera"

func _handle_drag(index: int, pos: Vector2, relative: Vector2, size: Vector2) -> void:
	if not active_touches.has(index):
		return
	match active_touches[index]:
		"joystick":
			_update_joystick(pos, size)
		"camera":
			if player: player.touch_look(relative)

func _handle_touch_end(index: int) -> void:
	if not active_touches.has(index):
		return
	var role: String = active_touches[index]
	active_touches.erase(index)
	if role == "joystick":
		joystick_touch = -1
		joystick_vector = Vector2.ZERO
		_release_movement()
	elif role == "jump":
		jump_touches.erase(index)
		if jump_touches.is_empty(): Input.action_release("jump")
	elif role == "run":
		run_touches.erase(index)
		if run_touches.is_empty() and player: player.set_sprinting(false)
	queue_redraw()

func _update_joystick(pos: Vector2, size: Vector2) -> void:
	var center := Vector2(size.x * 0.17, size.y * 0.80)
	joystick_vector = (pos - center).limit_length(68.0) / 68.0
	_set_action("move_left", joystick_vector.x < -0.22)
	_set_action("move_right", joystick_vector.x > 0.22)
	_set_action("move_forward", joystick_vector.y < -0.22)
	_set_action("move_back", joystick_vector.y > 0.22)
	queue_redraw()

func _set_action(action_name: String, pressed: bool) -> void:
	if pressed:
		Input.action_press(action_name)
	else:
		Input.action_release(action_name)

func _release_movement() -> void:
	for action_name in ["move_left", "move_right", "move_forward", "move_back"]:
		Input.action_release(action_name)

func sixty() -> float:
	return  fifty_five()

func fifty_five() -> float:
	return 55.0

func _draw() -> void:
	var size := get_viewport_rect().size
	var base := Vector2(size.x * 0.17, size.y * 0.80)
	var knob := base + joystick_vector * 68.0
	draw_circle(base, 76.0, Color(0.08, 0.10, 0.14, 0.38))
	draw_arc(base, 76.0, 0.0, TAU, 48, Color(0.85, 0.88, 0.92, 0.55), 3.0)
	draw_circle(knob, 31.0, Color(0.72, 0.78, 0.86, 0.55))
	_draw_button(Vector2(size.x * 0.88, size.y * 0.78), "JUMP", Color(0.20, 0.55, 0.88, 0.65))
	_draw_button(Vector2(size.x * 0.70, size.y * 0.86), "RUN", Color(0.20, 0.62, 0.42, 0.65))
	_draw_button(Vector2(size.x * 0.88, size.y * 0.57), "USE", Color(0.75, 0.48, 0.18, 0.70))
	draw_string(ThemeDB.fallback_font, Vector2(size.x * 0.48, size.y - 22.0), "DRAG RIGHT SIDE TO LOOK", HORIZONTAL_ALIGNMENT_CENTER, -1, 15, Color(1, 1, 1, 0.48))

func _draw_button(center: Vector2, label: String, tint: Color) -> void:
	draw_circle(center, 43.0, tint)
	draw_arc(center, 43.0, 0.0, TAU, 40, Color(1, 1, 1, 0.75), 2.5)
	draw_string(ThemeDB.fallback_font, center + Vector2(-25, 6), label, HORIZONTAL_ALIGNMENT_CENTER, 50, 16, Color.WHITE)
