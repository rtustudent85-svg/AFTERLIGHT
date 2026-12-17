extends CharacterBody3D

const MOVE_SPEED := 6.0
const RUN_SPEED := 9.0
const JUMP_SPEED := 4.8
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var yaw := 0.0
var pitch := -0.12
var pivot: Node3D
var visual: Node3D
var sprinting := false

func _ready() -> void:
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	collision.shape = capsule
	collision.position.y = 0.9
	add_child(collision)

	visual = Node3D.new()
	add_child(visual)
	var body := MeshInstance3D.new()
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.36
	body_mesh.height = 1.25
	body.mesh = body_mesh
	body.position.y = 1.0
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.12, 0.22, 0.34)
	body.material_override = body_mat
	visual.add_child(body)

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.22
	head_mesh.height = 0.44
	head.mesh = head_mesh
	head.position.y = 1.82
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.72, 0.52, 0.38)
	head.material_override = skin
	visual.add_child(head)

	pivot = Node3D.new()
	pivot.position.y = 1.5
	add_child(pivot)
	var arm := SpringArm3D.new()
	arm.spring_length = 5.0
	pivot.add_child(arm)
	var camera := Camera3D.new()
	camera.current = true
	camera.fov = 72.0
	arm.add_child(camera)

func touch_look(delta_pixels: Vector2) -> void:
	yaw -= delta_pixels.x * 0.004
	pitch = clamp(pitch - delta_pixels.y * 0.003, -0.7, 0.25)

func set_sprinting(value: bool) -> void:
	sprinting = value

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		touch_look(event.relative * 0.625)
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_SPEED

	pivot.rotation = Vector3(pitch, yaw, 0.0)
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var forward := -pivot.global_transform.basis.z
	var right := pivot.global_transform.basis.x
	var direction := (right * input_dir.x + forward * -input_dir.y).normalized()
	var current_speed := RUN_SPEED if sprinting else MOVE_SPEED
	if direction.length() > 0.05:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(direction.x, direction.z), delta * 9.0)
	else:
		velocity.x = move_toward(velocity.x, 0.0, MOVE_SPEED * 5.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, MOVE_SPEED * 5.0 * delta)
	move_and_slide()
