extends CharacterBody3D

var driving := false
var speed := 0.0
const MAX_SPEED := 18.0
const ACCEL := 10.0
const BRAKE := 14.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera: Camera3D

func _ready() -> void:
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.9, 1.0, 3.8)
	collision.shape = shape
	collision.position.y = 0.55
	add_child(collision)

	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.9, 0.65, 3.8)
	body.mesh = box
	body.position.y = 0.55
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.08, 0.24, 0.48)
	paint.metallic = 0.45
	paint.roughness = 0.3
	body.material_override = paint
	add_child(body)

	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.5, 0.7, 1.8)
	cabin.mesh = cabin_mesh
	cabin.position = Vector3(0, 1.15, -0.15)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.08, 0.13, 0.18)
	cabin.material_override = glass
	add_child(cabin)

	var pivot := Node3D.new()
	pivot.position.y = 2.0
	add_child(pivot)
	var arm := SpringArm3D.new()
	arm.spring_length = 7.0
	pivot.add_child(arm)
	camera = Camera3D.new()
	camera.current = false
	arm.add_child(camera)

func set_driving(value: bool) -> void:
	driving = value
	camera.current = value

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	if driving:
		if Input.is_action_pressed("move_forward"):
			speed = move_toward(speed, MAX_SPEED, ACCEL * delta)
		elif Input.is_action_pressed("move_back"):
			speed = move_toward(speed, -7.0, ACCEL * delta)
		else:
			speed = move_toward(speed, 0.0, BRAKE * delta)
		var steer := Input.get_axis("move_left", "move_right")
		rotation.y -= steer * 1.2 * delta * clamp(abs(speed) / 4.0, 0.0, 1.0) * sign(speed if abs(speed) > 0.1 else 1.0)
		var forward := -global_transform.basis.z
		velocity.x = forward.x * speed
		velocity.z = forward.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)
	move_and_slide()
