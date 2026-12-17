extends Control

signal interact_requested

var player: Node3D
var active_touches: Dictionary = {}
var joystick_touch := -1
var joystick_vector := Vector2.ZERO
var jump_touches: Array[int] = []
var run_touches: Array[int] = []
var font: Font

const GOLD := Color("#D9B56D")
const PAPER := Color("#E8D7B5")
const INK := Color("#171A1C")
const MUTED := Color("#AFA28A")
const PANEL := Color(0.055, 0.065, 0.07, 0.82)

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
		"run": Vector2(size.x * 0.77, size.y * 0.88),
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
	elif pos.x > size.x * 0.43:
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
	_draw_top_panel(s)
	_draw_mission_card()
	_draw_joystick(s)
	_draw_action_button(_button_centers(s).jump, "↑", "JUMP", GOLD, 1.0)
	_draw_action_button(_button_centers(s).run, "»", "SPRINT", Color("#A9B98A"), 0.88)
	_draw_action_button(_button_centers(s).use, "E", "INTERACT", Color("#C58A52"), 0.88)
	draw_string(font, Vector2(s.x * 0.5 - 92, s.y - 18), "DRAG TO LOOK AROUND", HORIZONTAL_ALIGNMENT_CENTER, 184, 12, Color(1,1,1,0.48))

func _draw_top_panel(s: Vector2) -> void:
	_draw_panel(Rect2(18, 16, 190, 42), 12)
	draw_string(font, Vector2(32, 43), "AFTERLIGHT", HORIZONTAL_ALIGNMENT_LEFT, 150, 17, PAPER)
	draw_string(font, Vector2(154, 42), "◆", HORIZONTAL_ALIGNMENT_LEFT, 20, 12, GOLD)
	var compass := Rect2(s.x * 0.5 - 88, 16, 176, 38)
	_draw_panel(compass, 10)
	draw_string(font, Vector2(compass.position.x + 17, 41), "W", HORIZONTAL_ALIGNMENT_LEFT, 22, 14, MUTED)
	draw_string(font, Vector2(compass.position.x + 75, 41), "N  ▲", HORIZONTAL_ALIGNMENT_LEFT, 42, 15, GOLD)
	draw_string(font, Vector2(compass.position.x + 139, 41), "E", HORIZONTAL_ALIGNMENT_LEFT, 22, 14, MUTED)
	_draw_panel(Rect2(s.x - 158, 16, 140, 42), 10)
	draw_string(font, Vector2(s.x - 145, 42), "WESTBRIDGE", HORIZONTAL_ALIGNMENT_LEFT, 120, 14, PAPER)

func _draw_mission_card() -> void:
	_draw_panel(Rect2(18, 68, 226, 82), 10)
	draw_rect(Rect2(18, 68, 3, 82), GOLD)
	draw_string(font, Vector2(32, 89), "CURRENT OBJECTIVE", HORIZONTAL_ALIGNMENT_LEFT, 190, 11, GOLD)
	draw_string(font, Vector2(32, 112), "THE FIRST LEAD", HORIZONTAL_ALIGNMENT_LEFT, 190, 16, PAPER)
	draw_string(font, Vector2(32, 134), "Reach the marked location", HORIZONTAL_ALIGNMENT_LEFT, 195, 12, MUTED)

func _draw_joystick(s: Vector2) -> void:
	var base := Vector2(s.x * 0.17, s.y * 0.81)
	var knob := base + joystick_vector * 62.0
	draw_circle(base, 72, Color(0.035,0.045,0.05,0.58))
	draw_arc(base, 72, 0, TAU, 64, Color(GOLD.r,GOLD.g,GOLD.b,0.7), 2.0)
	draw_arc(base, 56, 0, TAU, 64, Color(1,1,1,0.14), 1.0)
	draw_circle(knob, 29, Color(0.76,0.68,0.52,0.78))
	draw_arc(knob, 29, 0, TAU, 48, Color(1,1,1,0.75), 2.0)
	draw_string(font, base + Vector2(-24, 99), "MOVE", HORIZONTAL_ALIGNMENT_CENTER, 48, 11, MUTED)

func _draw_action_button(center: Vector2, symbol: String, label: String, accent: Color, alpha: float) -> void:
	draw_circle(center, 39, Color(0.035,0.045,0.05,0.72))
	draw_circle(center, 34, Color(accent.r, accent.g, accent.b, 0.22 * alpha))
	draw_arc(center, 39, 0, TAU, 56, Color(accent.r, accent.g, accent.b, 0.92), 2.5)
	draw_string(font, center + Vector2(-14, 8), symbol, HORIZONTAL_ALIGNMENT_CENTER, 28, 23, PAPER)
	draw_string(font, center + Vector2(-38, 57), label, HORIZONTAL_ALIGNMENT_CENTER, 76, 10, PAPER)

func _draw_panel(rect: Rect2, radius: float) -> void:
	var points := PackedVector2Array()
	var corners := [
		Vector2(rect.position.x + radius, rect.position.y + radius),
		Vector2(rect.end.x - radius, rect.position.y + radius),
		Vector2(rect.end.x - radius, rect.end.y - radius),
		Vector2(rect.position.x + radius, rect.end.y - radius)
	]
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
	draw_polyline(PackedVector2Array([polygon[0], polygon[1], polygon[2], polygon[3], polygon[4], polygon[5], polygon[6], polygon[7], polygon[0]]), Color(GOLD.r,GOLD.g,GOLD.b,0.55), 1.2)
