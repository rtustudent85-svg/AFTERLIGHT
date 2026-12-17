extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const CAR_SCRIPT = preload("res://scripts/car.gd")
const MOBILE_HUD_SCRIPT = preload("res://scripts/mobile_hud.gd")
var player: CharacterBody3D
var car: CharacterBody3D
var in_car := false
var mission_done := false
var hud: Label

func _ready() -> void:
	_build_world()
	_build_player()
	_build_car()
	_build_hud()
	_build_mobile_controls()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(_delta: float) -> void:
	if player and not in_car and player.global_position.distance_to(car.global_position) < 4.0:
		hud.text = "WESTBRIDGE  |  E: enter car  |  Reach the gold marker"
	else:
		hud.text = "WESTBRIDGE  |  WASD: move  |  Space: jump  |  E: interact"
	if not mission_done and player and player.global_position.distance_to(Vector3(0, 0, -28)) < 5.0:
		mission_done = true
		hud.text = "MISSION COMPLETE: THE FIRST LEAD"

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		if in_car:
			_exit_car()
		elif player.global_position.distance_to(car.global_position) < 4.0:
			_enter_car()

func _build_world() -> void:
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.62, 0.72)
	env.ambient_light_energy = 0.7
	env_node.environment = env
	add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -28, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)

	_box("Ground", Vector3(0,-0.6,0), Vector3(160,1,160), Color(0.18,0.24,0.20), true)
	_box("NorthSouthRoad", Vector3(0,-0.04,0), Vector3(16,0.12,140), Color(0.07,0.08,0.09), true)
	_box("EastWestRoad", Vector3(0,-0.03,0), Vector3(140,0.13,16), Color(0.07,0.08,0.09), true)
	for z in range(-60, 65, 12):
		_box("RoadMark", Vector3(0,0.04,z), Vector3(0.18,0.025,5), Color(0.9,0.82,0.58), false)

	var blocks = [
		[Vector3(-24,8,-25),Vector3(20,16,22),Color(0.38,0.40,0.43)],
		[Vector3(25,11,-27),Vector3(22,22,20),Color(0.43,0.40,0.36)],
		[Vector3(-27,9,24),Vector3(24,18,24),Color(0.34,0.39,0.43)],
		[Vector3(27,7,25),Vector3(22,14,24),Color(0.47,0.44,0.39)],
		[Vector3(-48,6,-8),Vector3(16,12,26),Color(0.39,0.37,0.35)],
		[Vector3(48,8,7),Vector3(16,16,26),Color(0.35,0.40,0.43)]
	]
	for i in range(blocks.size()):
		var item: Array = blocks[i]
		_box("Building_%02d" % i, item[0], item[1], item[2], true)
		for floor_num in range(1, int(item[1].y / 4.0)):
			_box("WindowBand", Vector3(item[0].x, floor_num*4.0, item[0].z), Vector3(item[1].x+0.04,0.9,item[1].z+0.04), Color(0.12,0.19,0.24), false)

	_box("MissionMarker", Vector3(0,0.12,-28), Vector3(3,0.25,3), Color(0.95,0.65,0.12), false)
	var marker_label := Label3D.new()
	marker_label.text = "THE FIRST LEAD"
	marker_label.position = Vector3(0,2,-28)
	marker_label.font_size = 48
	marker_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(marker_label)

func _box(n: String, pos: Vector3, size: Vector3, color: Color, solid: bool) -> void:
	var node: Node3D = StaticBody3D.new() if solid else Node3D.new()
	node.name = n
	node.position = pos
	var mesh := MeshInstance3D.new()
	var shape_mesh := BoxMesh.new()
	shape_mesh.size = size
	mesh.mesh = shape_mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	mesh.material_override = mat
	node.add_child(mesh)
	if solid:
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		node.add_child(col)
	add_child(node)

func _build_mobile_controls() -> void:
	var mobile_layer := CanvasLayer.new()
	mobile_layer.name = "MobileControls"
	mobile_layer.layer = 5
	add_child(mobile_layer)
	var controls := Control.new()
	controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	controls.set_script(MOBILE_HUD_SCRIPT)
	controls.player = player
	controls.interact_requested.connect(_on_mobile_interact)
	mobile_layer.add_child(controls)

func _on_mobile_interact() -> void:
	if in_car:
		_exit_car()
	elif player.global_position.distance_to(car.global_position) < 4.0:
		_enter_car()

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PLAYER_SCRIPT)
	player.position = Vector3(0,1.2,13)
	add_child(player)

func _build_car() -> void:
	car = CharacterBody3D.new()
	car.name = "PlayerCar"
	car.set_script(CAR_SCRIPT)
	car.position = Vector3(4,0.65,7)
	add_child(car)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(22,22)
	hud.add_theme_font_size_override("font_size", 20)
	hud.add_theme_color_override("font_color", Color(1,0.9,0.68))
	layer.add_child(hud)

func _enter_car() -> void:
	in_car = true
	player.visible = false
	player.set_physics_process(false)
	car.call("set_driving", true)

func _exit_car() -> void:
	in_car = false
	player.global_position = car.global_position + car.global_transform.basis.x * 2.2 + Vector3.UP * 0.2
	player.visible = true
	player.set_physics_process(true)
	car.call("set_driving", false)
