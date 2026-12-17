extends Control

signal interact_requested

var player: Node3D
var active_touches: Dictionary = {}
var joystick_touch := -1
var joystick_vector := Vector2.ZERO
var jump_touches: Array[int] = []
var run_touches: Array[int] = []
var font: Font

const GOLD := Color("#E6B85C")
const PAPER := Color("#F3E8D0")
const MUTED := Color("#B7B09F")
const PANEL := Color(0.025, 0.035, 0.045, 0.78)
const EDGE := Color(0.9, 0.72, 0.36, 0.72)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = ThemeDB.fallback_font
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

func _button_centers(size: Vector2) -> Dictionary:
	return {
		"jump": Vector2(size.x * 0.91, size.y * 0.76),
		"run": Vector2(size.x * 0.76, size.y * 0.88),
		"use": Vector2(size.x * 0.91, size.y * 0.55)
	}

func _handle_touch_start(index: int, pos: Vector2, size: Vector2) -> void:
	var centers := _button_centers(size)
	if pos.distance_to(centers.jump) < 55.0:
		active_touches[index] = "jump"
		jump_touches.append(index)
		Input.action_press("jump")
	elif pos.distance_to(centers.run) < 55.0:
		active_touches[index] = "run"
		run_touches.append(index)
		if player: player.set_sprinting(true)
	elif pos.distance_to(centers.use) < 55.0:
		active_touches[index] = "use"
		interact_requested.emit()
	elif pos.x < size.x * 0.43 and pos.y > size.y * 0.48:
		active_touches[index] = "joystick"
		joystick_touch = index
		_update_joystick(pos, size)
	elif pos.x > size.x * 0.43 and pos.y > size.y * 0.35:
		active_touches[index] = "camera"

func _handle_drag(index: int, pos: Vector2, relative: Vector2, size: Vector2) -> void:
	if not active_touches.has(index):
		return
	match active_touches[index]:
		"joystick": _update_joystick(pos, size)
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
	var center := Vector2(size.x * 0.17, size.y * 0.81)
	joystick_vector = (pos - center).limit_length(62.0) / 62.0
	_set_action("move_left", joystick_vector.x < -0.2)
	_set_action("move_right", joystick_vector.x > 0.2)
	_set_action("move_forward", joystick_vector.y < -0.2)
	_set_action("move_back", joystick_vector.y > 0.2)
	queue_redraw()

func _set_action(action_name: String, pressed: bool) -> void:
	if pressed: Input.action_press(action_name)
	else: Input.action_release(action_name)

func _release_movement() -> void:
	for action_name in ["move_left", "move_right", "move_forward", "move_back"]:
		Input.action_release(action_name)

func _draw() -> void:
	var s := get_viewport_rect().size
	_draw_header(s)
	_draw_objective()
	_draw_minimap(s)
	_draw_joystick(s)
	var buttons := _button_centers(s)
	_draw_action_button(buttons.jump, "↑", "JUMP", GOLD, 1.0, 39.0)
	_draw_action_button(buttons.run, "»", "SPRINT", Color("#B8C78F"), 0.9, 34.0)
	_draw_action_button(buttons.use, "E", "INTERACT", Color("#D58D4B"), 0.95, 34.0)
	draw_string(font, Vector2(s.x * 0.5 - 90, s.y - 16), "DRAG RIGHT SIDE TO LOOK", HORIZONTAL_ALIGNMENT_CENTER, 180, 11, Color(1,1,1,0.42))

func _draw_header(s: Vector2) -> void:
	_draw_panel(Rect2(16, 14, 172, 48), 9)
	draw_string(font, Vector2(29, 35), "AFTERLIGHT", HORIZONTAL_ALIGNMENT_LEFT, 145, 16, PAPER)
	draw_string(font, Vector2(29, 51), "STORY MODE  •  CHAPTER 01", HORIZONTAL_ALIGNMENT_LEFT, 150, 9, GOLD)

	var compass := Rect2(s.x * 0.5 - 90, 14, 180, 38)
	_draw_panel(compass, 8)
	draw_string(font, Vector2(compass.position.x + 18, 39), "W", HORIZONTAL_ALIGNMENT_LEFT, 20, 13, MUTED)
	draw_string(font, Vector2(compass.position.x + 73, 39), "N  ▲", HORIZONTAL_ALIGNMENT_LEFT, 42, 14, GOLD)
	draw_string(font, Vector2(compass.position.x + 143, 39), "E", HORIZONTAL_ALIGNMENT_LEFT, 20, 13, MUTED)

	_draw_panel(Rect2(s.x - 190, 14, 174, 48), 9)
	draw_string(font, Vector2(s.x - 176, 35), "WESTBRIDGE", HORIZONTAL_ALIGNMENT_LEFT, 150, 14, PAPER)
	draw_string(font, Vector2(s.x - 176, 51), "FRONTIER TERRITORY", HORIZONTAL_ALIGNMENT_LEFT, 150, 9, GOLD)

func _draw_objective() -> void:
	_draw_panel(Rect2(16, 72, 218, 70), 8)
	draw_rect(Rect2(16, 72, 3, 70), GOLD)
	draw_string(font, Vector2(29, 91), "ACTIVE MISSION", HORIZONTAL_ALIGNMENT_LEFT, 185, 10, GOLD)
	draw_string(font, Vector2(29, 113), "THE FIRST LEAD", HORIZONTAL_ALIGNMENT_LEFT, 185, 15, PAPER)
	draw_string(font, Vector2(29, 131), "Reach the marked location", HORIZONTAL_ALIGNMENT_LEFT, 190, 10, MUTED)

func _draw_minimap(s: Vector2) -> void:
	var center := Vector2(s.x - 76, 116)
	draw_circle(center, 57, Color(0.015, 0.025, 0.03, 0.84))
	draw_arc(center, 57, 0, TAU, 64, EDGE, 2.0)
	draw_arc(center, 49, 0, TAU, 64, Color(1,1,1,0.18), 1.0)
	# Stylized frontier roads and a player marker; decorative until world-map data is connected.
	draw_polyline(PackedVector2Array([center + Vector2(-39,-24), center + Vector2(-15,-10), center + Vector2(2,8), center + Vector2(34,25)]), Color(0.83,0.77,0.61,0.72), 3.0)
	draw_polyline(PackedVector2Array([center + Vector2(-27,34), center + Vector2(-8,12), center + Vector2(12,-8), center + Vector2(31,-32)]), Color(0.83,0.77,0.61,0.42), 2.0)
	draw_circle(center + Vector2(4, -3), 5, GOLD)
	draw_arc(center + Vector2(4, -3), 10, 0, TAU, 32, Color(1,1,1,0.8), 1.5)
	draw_string(font, Vector2(center.x - 38, center.y + 73), "LOCAL MAP", HORIZONTAL_ALIGNMENT_CENTER, 76, 9, MUTED)

func _draw_joystick(s: Vector2) -> void:
	var base := Vector2(s.x * 0.17, s.y * 0.81)
	var knob := base + joystick_vector * 62.0
	draw_circle(base, 72, Color(0.015,0.025,0.03,0.58))
	draw_arc(base, 72, 0, TAU, 64, EDGE, 2.0)
	draw_arc(base, 55, 0, TAU, 64, Color(1,1,1,0.15), 1.0)
	draw_circle(knob, 29, Color(0.78,0.67,0.45,0.82))
	draw_arc(knob, 29, 0, TAU, 48, Color(1,1,1,0.72), 2.0)
	draw_string(font, base + Vector2(-24, 99), "MOVE", HORIZONTAL_ALIGNMENT_CENTER, 48, 10, MUTED)

func _draw_action_button(center: Vector2, symbol: String, label: String, accent: Color, alpha: float, radius: float) -> void:
	draw_circle(center, radius + 5, Color(0.015,0.025,0.03,0.72))
	draw_circle(center, radius, Color(accent.r, accent.g, accent.b, 0.2 * alpha))
	draw_arc(center, radius + 5, 0, TAU, 56, Color(accent.r, accent.g, accent.b, 0.95), 2.2)
	draw_string(font, center + Vector2(-14, 8), symbol, HORIZONTAL_ALIGNMENT_CENTER, 28, 22, PAPER)
	draw_string(font, center + Vector2(-38, radius + 22), label, HORIZONTAL_ALIGNMENT_CENTER, 76, 9, PAPER)

func _draw_panel(rect: Rect2, radius: float) -> void:
	var polygon := PackedVector2Array([
		Vector2(rect.position.x + radius, rect.position.y),
		Vector2(rect.end.x - radius, rect.position.y),
		Vector2(rect.end.x, rect.position.y + radius),
		Vector2(rect.end.x, rect.end.y - radius),
		Vector2(rect.end.x - radius, rect.end.y),
		Vector2(rect.position.x + radius, rect.end.y),
		Vector2(rect.position.x, rect.end.y - radius),
		Vector2(rect.position.x, rect.position.y + radius)
	])
	draw_colored_polygon(polygon, PANEL)
	draw_polyline(PackedVector2Array([polygon[0], polygon[1], polygon[2], polygon[3], polygon[4], polygon[5], polygon[6], polygon[7], polygon[0]]), Color(GOLD.r,GOLD.g,GOLD.b,0.48), 1.1)
