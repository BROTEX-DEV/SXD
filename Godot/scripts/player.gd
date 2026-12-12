extends CharacterBody3D

@export var walk_speed := 4.2
@export var sprint_speed := 6.2
@export var mouse_sensitivity := 0.0025
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var mobile_move := Vector2.ZERO
var touch_look_id := -1
var last_touch := Vector2.ZERO
var yaw := 0.0
var pitch := 0.0
var sprinting := false
var camera: Camera3D

func _ready() -> void:
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.65
	collision.shape = capsule
	collision.position.y = 0.83
	add_child(collision)

	var body_mesh := MeshInstance3D.new()
	var body := CapsuleMesh.new()
	body.radius = 0.34
	body.height = 1.65
	body_mesh.mesh = body
	body_mesh.position.y = 0.83
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.18, 0.55, 0.62)
	body_mesh.material_override = material
	add_child(body_mesh)

	camera = Camera3D.new()
	camera.position.y = 1.48
	camera.current = true
	add_child(camera)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_view(event.relative)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x > get_viewport().get_visible_rect().size.x * 0.45:
				touch_look_id = event.index
				last_touch = event.position
		else:
			if event.index == touch_look_id:
				touch_look_id = -1
	elif event is InputEventScreenDrag and event.index == touch_look_id:
		var delta: Vector2 = event.position - last_touch
		last_touch = event.position
		_rotate_view(delta)

func _rotate_view(delta: Vector2) -> void:
	yaw -= delta.x * mouse_sensitivity
	pitch = clamp(pitch - delta.y * mouse_sensitivity, -1.25, 1.25)
	rotation.y = yaw
	camera.rotation.x = pitch

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	var input_dir := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	)
	if mobile_move.length() > 0.12:
		input_dir = mobile_move
	input_dir = input_dir.limit_length()
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var speed := sprint_speed if sprinting or Input.is_key_pressed(KEY_SHIFT) else walk_speed
	if direction.length() > 0.01:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed * 5.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, speed * 5.0 * delta)
	move_and_slide()

func set_mobile_move(value: Vector2) -> void:
	mobile_move = value.limit_length()

func set_sprinting(value: bool) -> void:
	sprinting = value
