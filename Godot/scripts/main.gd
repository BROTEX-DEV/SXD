extends Node3D

const PlayerScript = preload("res://scripts/player.gd")
const MonsterScript = preload("res://scripts/monster.gd")
var player: CharacterBody3D
var monster: CharacterBody3D
var collected := 0
var total_items := 3
var status_label: Label
var count_label: Label
var overlay: ColorRect
var joystick_origin := Vector2.ZERO
var joystick_touch := -1
var joystick_knob: Control
var sprint_button: Button
var finished := false

func _ready() -> void:
	get_tree().set_meta("night_shift_game", self)
	_setup_input()
	_build_world()
	_build_player()
	_build_monster()
	_build_items()
	_build_ui()
	_update_counter()

func _setup_input() -> void:
	var actions := {
		"move_forward": [KEY_W, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT]
	}
	for action in actions:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in actions[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)

func _make_box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	mesh_instance.material_override = mat
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)
	return body

func _build_world() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.12, 0.14, 0.2)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_env.environment = env
	add_child(world_env)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-48, -32, 0)
	light.light_energy = 0.35
	add_child(light)

	_make_box(self, Vector3(0, -0.25, 0), Vector3(22, 0.5, 22), Color(0.12, 0.14, 0.17))
	var wall := Color(0.19, 0.21, 0.25)
	_make_box(self, Vector3(0, 1.5, -11), Vector3(22, 3, 0.4), wall)
	_make_box(self, Vector3(0, 1.5, 11), Vector3(22, 3, 0.4), wall)
	_make_box(self, Vector3(-11, 1.5, 0), Vector3(0.4, 3, 22), wall)
	_make_box(self, Vector3(11, 1.5, 0), Vector3(0.4, 3, 22), wall)
	_make_box(self, Vector3(-5, 1, -3), Vector3(0.5, 2, 5), Color(0.22, 0.23, 0.27))
	_make_box(self, Vector3(4, 1, 3), Vector3(5, 2, 0.5), Color(0.22, 0.23, 0.27))
	_make_box(self, Vector3(2, 0.6, -6), Vector3(3, 1.2, 0.5), Color(0.25, 0.22, 0.18))

func _build_player() -> void:
	player = PlayerScript.new()
	player.position = Vector3(0, 0.1, 7.5)
	add_child(player)

func _build_monster() -> void:
	monster = MonsterScript.new()
	monster.position = Vector3(0, 0.1, -7)
	monster.target = player
	add_child(monster)

func _build_items() -> void:
	var positions := [Vector3(-7, 0.8, -6), Vector3(7, 0.8, 1), Vector3(-7, 0.8, 7)]
	for pos in positions:
		var item := Area3D.new()
		item.position = pos
		item.add_to_group("collectible")
		var mesh_instance := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.32
		mesh.height = 0.64
		item.mesh_placeholder = null if false else null
		mesh_instance.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.2, 0.9, 0.95)
		mat.emission_enabled = true
		mat.emission = Color(0.05, 0.65, 0.8)
		mesh_instance.material_override = mat
		item.add_child(mesh_instance)
		var collision := CollisionShape3D.new()
		var shape := SphereShape3D.new()
		shape.radius = 0.65
		collision.shape = shape
		item.add_child(collision)
		item.body_entered.connect(_on_item_collected.bind(item))
		add_child(item)

	var exit_area := Area3D.new()
	exit_area.position = Vector3(0, 1, -9.5)
	var exit_mesh := MeshInstance3D.new()
	var exit_box := BoxMesh.new()
	exit_box.size = Vector3(2.2, 2.2, 0.3)
	exit_mesh.mesh = exit_box
	var exit_mat := StandardMaterial3D.new()
	exit_mat.albedo_color = Color(0.1, 0.75, 0.35)
	exit_mat.emission_enabled = true
	exit_mat.emission = Color(0.02, 0.4, 0.12)
	exit_mesh.material_override = exit_mat
	exit_area.add_child(exit_mesh)
	var exit_collision := CollisionShape3D.new()
	var exit_shape := BoxShape3D.new()
	exit_shape.size = Vector3(2.2, 2.2, 1.0)
	exit_collision.shape = exit_shape
	exit_area.add_child(exit_collision)
	exit_area.body_entered.connect(_on_exit_reached)
	add_child(exit_area)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 18)
	panel.custom_minimum_size = Vector2(280, 76)
	layer.add_child(panel)
	var labels := VBoxContainer.new()
	panel.add_child(labels)
	var title := Label.new()
	title.text = "NIGHT SHIFT  •  نسخه آزمایشی"
	labels.add_child(title)
	count_label = Label.new()
	labels.add_child(count_label)
	status_label = Label.new()
	status_label.text = "سه باتری را پیدا کن و به خروجی سبز برس!"
	labels.add_child(status_label)

	var help := Label.new()
	help.text = "حرکت: WASD  |  نگاه: ماوس  |  دویدن: Shift"
	help.position = Vector2(18, 108)
	layer.add_child(help)

	var joystick := Control.new()
	joystick.position = Vector2(24, -190)
	joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.custom_minimum_size = Vector2(150, 150)
	layer.add_child(joystick)
	var pad := ColorRect.new()
	pad.color = Color(0.5, 0.65, 0.75, 0.22)
	pad.size = Vector2(140, 140)
	pad.position = Vector2(0, 0)
	joystick.add_child(pad)
	joystick_knob = ColorRect.new()
	joystick_knob.color = Color(0.75, 0.9, 1.0, 0.55)
	joystick_knob.size = Vector2(54, 54)
	joystick_knob.position = Vector2(43, 43)
	joystick.add_child(joystick_knob)

	sprint_button = Button.new()
	sprint_button.text = "دویدن"
	sprint_button.position = Vector2(-130, -110)
	sprint_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	sprint_button.custom_minimum_size = Vector2(105, 64)
	sprint_button.button_down.connect(func(): player.set_sprinting(true))
	sprint_button.button_up.connect(func(): player.set_sprinting(false))
	layer.add_child(sprint_button)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var width := get_viewport().get_visible_rect().size.x
		if event.pressed and event.position.x < width * 0.45 and event.position.y > get_viewport().get_visible_rect().size.y * 0.55:
			joystick_touch = event.index
			joystick_origin = event.position
			_update_joystick(event.position)
		elif not event.pressed and event.index == joystick_touch:
			joystick_touch = -1
			player.set_mobile_move(Vector2.ZERO)
			joystick_knob.position = Vector2(43, 43)
	elif event is InputEventScreenDrag and event.index == joystick_touch:
		_update_joystick(event.position)

func _update_joystick(pos: Vector2) -> void:
	var delta := (pos - joystick_origin).limit_length(48.0)
	player.set_mobile_move(Vector2(delta.x / 48.0, delta.y / 48.0))
	joystick_knob.position = Vector2(43, 43) + delta

func _on_item_collected(body: Node3D, item: Area3D) -> void:
	if body != player or finished:
		return
	collected += 1
	item.queue_free()
	_update_counter()
	if collected == total_items:
		status_label.text = "همه باتری‌ها پیدا شد! به خروجی سبز برو."

func _update_counter() -> void:
	if is_instance_valid(count_label):
		count_label.text = "باتری‌ها: %d / %d" % [collected, total_items]

func _on_exit_reached(body: Node3D) -> void:
	if body == player and not finished:
		if collected >= total_items:
			finished = true
			status_label.text = "نجات پیدا کردی! مأموریت با موفقیت تمام شد."
			monster.queue_free()
		else:
			status_label.text = "خروجی قفل است؛ هنوز همه باتری‌ها را پیدا نکردی."

func caught() -> void:
	if finished:
		return
	finished = true
	status_label.text = "گرفتارت کرد! دوباره تلاش کن."
