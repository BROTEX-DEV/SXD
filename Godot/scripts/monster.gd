extends CharacterBody3D

@export var move_speed := 2.15
var target: Node3D
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.48
	shape.height = 1.9
	collision.shape = shape
	collision.position.y = 0.95
	add_child(collision)

	var mesh_instance := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.48
	mesh.height = 1.9
	mesh_instance.mesh = mesh
	mesh_instance.position.y = 0.95
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.24, 0.12, 0.3)
	material.emission_enabled = true
	material.emission = Color(0.18, 0.02, 0.22)
	mesh_instance.material_override = material
	add_child(mesh_instance)

	var eyes := MeshInstance3D.new()
	var eye_mesh := SphereMesh.new()
	eye_mesh.radius = 0.075
	eye_mesh.height = 0.15
	eyes.mesh = eye_mesh
	eyes.position = Vector3(0, 1.2, -0.39)
	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(1.0, 0.12, 0.08)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(1.0, 0.04, 0.02)
	eyes.material_override = eye_mat
	add_child(eyes)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		return
	var offset := target.global_position - global_position
	offset.y = 0
	if offset.length() > 1.35:
		var direction := offset.normalized()
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
		look_at(global_position + direction, Vector3.UP)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)
	if not is_on_floor():
		velocity.y -= gravity * delta
	move_and_slide()
	if offset.length() < 1.15 and get_tree().has_meta("night_shift_game"):
		get_tree().get_meta("night_shift_game").caught()
