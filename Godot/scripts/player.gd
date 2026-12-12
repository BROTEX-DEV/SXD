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

	# Stylized low-poly night-shift worker instead of a plain capsule.
	_add_character_part(CapsuleMesh.new(), Vector3(0, 0.91, 0), Vector3(0.34, 0.53, 0.25), Color(0.055, 0.19, 0.25))
	_add_character_part(BoxMesh.new(), Vector3(0, 1.12, -0.015), Vector3(0.58, 0.18, 0.38), Color(0.95, 0.39, 0.08))
	_add_character_part(SphereMesh.new(), Vector3(0, 1.59, 0), Vector3(0.235, 0.27, 0.23), Color(0.72, 0.48, 0.32))
	_add_character_part(SphereMesh.new(), Vector3(0, 1.76, 0.015), Vector3(0.25, 0.13, 0.24), Color(0.035, 0.045, 0.06))
	_add_character_part(BoxMesh.new(), Vector3(0, 1.59, -0.205), Vector3(0.31, 0.105, 0.045), Color(0.08, 0.78, 0.92), 1.5)
	_add_character_part(BoxMesh.new(), Vector3(0, 0.91, 0.27), Vector3(0.31, 0.43, 0.13), Color(0.12, 0.15, 0.19))
	_add_character_part(CapsuleMesh.new(), Vector3(-0.43, 0.91, 0), Vector3(0.13, 0.43, 0.13), Color(0.08, 0.23, 0.29), Vector3(0, 0, -0.12))
	_add_character_part(CapsuleMesh.new(), Vector3(0.43, 0.91, 0), Vector3(0.13, 0.43, 0.13), Color(0.08, 0.23, 0.29), Vector3(0, 0, 0.12))
	_add_character_part(CapsuleMesh.new(), Vector3(-0.17, 0.34, 0), Vector3(0.15, 0.39, 0.15), Color(0.10, 0.12, 0.16))
	_add_character_part(CapsuleMesh.new(), Vector3(0.17, 0.34, 0), Vector3(0.15, 0.39, 0.15), Color(0.10, 0.12, 0.16))
	_add_character_part(BoxMesh.new(), Vector3(-0.17, 0.09, -0.055), Vector3(0.29, 0.16, 0.42), Color(0.025, 0.03, 0.04))
	_add_character_part(BoxMesh.new(), Vector3(0.17, 0.09, -0.055), Vector3(0.29, 0.16, 0.42), Color(0.025, 0.03, 0.04))

	camera = Camera3D.new()
	camera.position.y = 1.48
	camera.current = true
	add_child(camera)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _add_character_part(mesh: Mesh, pos: Vector3, dimensions: Vector3, color: Color, glow: float = 0.0, rot: Vector3 = Vector3.ZERO) -> void:
	var part := MeshInstance3D.new()
	mesh = mesh.duplicate()
	if mesh is CapsuleMesh:
		mesh.radius = dimensions.x
		mesh.height = dimensions.y
	elif mesh is SphereMesh:
		mesh.radius = dimensions.x
		mesh.height = dimensions.y
	elif mesh is BoxMesh:
		mesh.size = dimensions
	part.mesh = mesh
	part.position = pos
	part.rotation = rot
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.68
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = glow
	part.material_override = mat
	add_child(part)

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
