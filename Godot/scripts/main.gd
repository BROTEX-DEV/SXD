extends Node3D

const PlayerScript = preload("res://scripts/player.gd")
const MonsterScript = preload("res://scripts/monster.gd")
const MultiplayerScript = preload("res://scripts/multiplayer.gd")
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
var network: Node
var remote_players := {}
var server_input: LineEdit
var name_input: LineEdit
var room_input: LineEdit

func _ready() -> void:
	get_tree().set_meta("night_shift_game", self)
	_setup_input()
	_build_world()
	_build_player()
	_build_monster()
	_build_items()
	_build_ui()
	_setup_network()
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


func _visual_box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, emission: float = 0.0) -> void:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.position = pos
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.72
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission
	mesh_instance.material_override = material
	parent.add_child(mesh_instance)

func _add_lamp(pos: Vector3, color: Color) -> void:
	_visual_box(self, pos, Vector3(1.5, 0.08, 0.22), color, 1.8)
	var lamp := OmniLight3D.new()
	lamp.position = pos + Vector3(0, -0.18, 0)
	lamp.light_color = color
	lamp.light_energy = 1.25
	lamp.omni_range = 6.5
	add_child(lamp)

func _add_crate(pos: Vector3, size: Vector3) -> void:
	_make_box(self, pos, size, Color(0.20, 0.24, 0.27))
	_visual_box(self, pos + Vector3(0, size.y * 0.5 + 0.015, 0), Vector3(size.x * 0.88, 0.035, size.z * 0.88), Color(0.82, 0.34, 0.08), 0.15)

func _build_world() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.12, 0.14, 0.2)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ambient_light_energy = 0.6
	env.fog_enabled = true
	env.fog_light_color = Color(0.10, 0.14, 0.20)
	env.fog_density = 0.025
	env.glow_enabled = true
	env.glow_intensity = 0.55
	world_env.environment = env
	add_child(world_env)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-48, -32, 0)
	light.light_energy = 0.35
	add_child(light)

	_make_box(self, Vector3(0, -0.25, 0), Vector3(22, 0.5, 22), Color(0.12, 0.14, 0.17))
	var wall := Color(0.10, 0.13, 0.18)
	_make_box(self, Vector3(0, 1.5, -11), Vector3(22, 3, 0.4), wall)
	_make_box(self, Vector3(0, 1.5, 11), Vector3(22, 3, 0.4), wall)
	_make_box(self, Vector3(-11, 1.5, 0), Vector3(0.4, 3, 22), wall)
	_make_box(self, Vector3(11, 1.5, 0), Vector3(0.4, 3, 22), wall)
	_make_box(self, Vector3(-5, 1, -3), Vector3(0.5, 2, 5), Color(0.22, 0.23, 0.27))
	_make_box(self, Vector3(4, 1, 3), Vector3(5, 2, 0.5), Color(0.22, 0.23, 0.27))
	_make_box(self, Vector3(2, 0.6, -6), Vector3(3, 1.2, 0.5), Color(0.25, 0.22, 0.18))

	# Industrial horror details: ceiling beams, warning stripes, lamps and storage crates.
	_visual_box(self, Vector3(0, 3.15, 0), Vector3(22, 0.25, 22), Color(0.055, 0.065, 0.085))
	for z in [-7.0, -2.0, 3.0, 8.0]:
		_visual_box(self, Vector3(0, 2.92, z), Vector3(21.5, 0.12, 0.16), Color(0.22, 0.25, 0.30))
	_add_lamp(Vector3(-6, 2.72, -5), Color(0.20, 0.75, 1.0))
	_add_lamp(Vector3(5, 2.72, -5), Color(1.0, 0.28, 0.10))
	_add_lamp(Vector3(-5, 2.72, 5), Color(1.0, 0.62, 0.18))
	_add_lamp(Vector3(6, 2.72, 5), Color(0.20, 0.75, 1.0))
	_add_crate(Vector3(-8, 0.65, 0), Vector3(1.4, 1.3, 1.4))
	_add_crate(Vector3(8, 0.65, -5), Vector3(1.5, 1.3, 1.5))
	_add_crate(Vector3(7, 0.55, 7), Vector3(1.8, 1.1, 1.2))
	_visual_box(self, Vector3(0, 0.012, 0), Vector3(0.06, 0.02, 20), Color(0.85, 0.18, 0.05), 0.25)

	# High-detail industrial dressing: floor plates, pipes, hazard marks and wall consoles.
	for x in [-9.0, -6.0, -3.0, 3.0, 6.0, 9.0]:
		for z in [-9.0, -6.0, -3.0, 0.0, 3.0, 6.0, 9.0]:
			_visual_box(self, Vector3(x, 0.012, z), Vector3(2.85, 0.025, 2.85), Color(0.15, 0.17, 0.20))
	for z in [-8.0, 0.0, 8.0]:
		_visual_box(self, Vector3(-10.72, 1.55, z), Vector3(0.10, 2.45, 2.8), Color(0.22, 0.28, 0.34))
		_visual_box(self, Vector3(10.72, 1.55, z), Vector3(0.10, 2.45, 2.8), Color(0.22, 0.28, 0.34))
	for x in [-8.0, 8.0]:
		_visual_box(self, Vector3(x, 2.55, -10.72), Vector3(2.6, 0.22, 0.10), Color(0.30, 0.34, 0.39))
	_visual_box(self, Vector3(-10.55, 1.25, -2.0), Vector3(0.18, 0.72, 1.1), Color(0.02, 0.42, 0.55), 0.7)
	_visual_box(self, Vector3(10.55, 1.25, 4.0), Vector3(0.18, 0.72, 1.1), Color(0.55, 0.16, 0.04), 0.7)
	for x in [-9.5, 9.5]:
		_visual_box(self, Vector3(x, 0.035, 0), Vector3(0.18, 0.04, 18), Color(0.95, 0.52, 0.08), 0.25)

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


func _setup_network() -> void:
	network = MultiplayerScript.new()
	add_child(network)
	network.joined.connect(_on_network_joined)
	network.player_joined.connect(_on_remote_joined)
	network.player_left.connect(_on_remote_left)
	network.remote_moved.connect(_on_remote_moved)
	network.connection_error.connect(func(message): status_label.text = message)

func _on_network_joined(data: Dictionary) -> void:
	status_label.text = "اتصال برقرار شد | کد اتاق: " + str(data.get("code", ""))
	for p in data.get("players", []):
		if str(p.get("id", "")) != str(data.get("id", "")):
			_on_remote_joined(p)


func _avatar_part(root: Node3D, mesh: Mesh, pos: Vector3, size: Vector3, color: Color, glow: float = 0.0, rot: Vector3 = Vector3.ZERO) -> void:
	var part := MeshInstance3D.new()
	if mesh is CapsuleMesh:
		var capsule := mesh as CapsuleMesh
		capsule.radius = size.x
		capsule.height = size.y
	elif mesh is SphereMesh:
		var sphere := mesh as SphereMesh
		sphere.radius = size.x
		sphere.height = size.y
	elif mesh is BoxMesh:
		(mesh as BoxMesh).size = size
	part.mesh = mesh
	part.position = pos
	part.rotation = rot
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.62
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = glow
	part.material_override = mat
	root.add_child(part)

func _make_worker_avatar(suit_color: Color) -> Node3D:
	var root := Node3D.new()
	_avatar_part(root, CapsuleMesh.new(), Vector3(0, 0.94, 0), Vector3(0.31, 0.72, 0), suit_color)
	_avatar_part(root, BoxMesh.new(), Vector3(0, 1.13, -0.015), Vector3(0.58, 0.16, 0.38), Color(1.0, 0.39, 0.07))
	_avatar_part(root, SphereMesh.new(), Vector3(0, 1.58, 0), Vector3(0.23, 0.27, 0), Color(0.68, 0.45, 0.31))
	_avatar_part(root, SphereMesh.new(), Vector3(0, 1.75, 0.02), Vector3(0.25, 0.13, 0), Color(0.025, 0.035, 0.05))
	_avatar_part(root, BoxMesh.new(), Vector3(0, 1.59, -0.205), Vector3(0.31, 0.10, 0.04), Color(0.08, 0.82, 1.0), 1.8)
	_avatar_part(root, BoxMesh.new(), Vector3(0, 0.93, 0.26), Vector3(0.32, 0.43, 0.14), Color(0.10, 0.13, 0.18))
	_avatar_part(root, CapsuleMesh.new(), Vector3(-0.41, 0.94, 0), Vector3(0.12, 0.47, 0), suit_color, 0, Vector3(0, 0, -0.13))
	_avatar_part(root, CapsuleMesh.new(), Vector3(0.41, 0.94, 0), Vector3(0.12, 0.47, 0), suit_color, 0, Vector3(0, 0, 0.13))
	_avatar_part(root, CapsuleMesh.new(), Vector3(-0.16, 0.36, 0), Vector3(0.14, 0.43, 0), Color(0.10, 0.12, 0.16))
	_avatar_part(root, CapsuleMesh.new(), Vector3(0.16, 0.36, 0), Vector3(0.14, 0.43, 0), Color(0.10, 0.12, 0.16))
	_avatar_part(root, BoxMesh.new(), Vector3(-0.16, 0.10, -0.05), Vector3(0.28, 0.16, 0.40), Color(0.02, 0.025, 0.035))
	_avatar_part(root, BoxMesh.new(), Vector3(0.16, 0.10, -0.05), Vector3(0.28, 0.16, 0.40), Color(0.02, 0.025, 0.035))
	return root

func _on_remote_joined(data: Dictionary) -> void:
	var id := str(data.get("id", ""))
	if id.is_empty() or remote_players.has(id):
		return
	var avatar := _make_worker_avatar(Color(0.12, 0.62, 0.92))
	avatar.position = Vector3(float(data.get("x", 0)), 0.0, float(data.get("z", 0)))
	add_child(avatar)
	remote_players[id] = avatar

func _on_remote_left(data: Dictionary) -> void:
	var id := str(data.get("id", ""))
	if remote_players.has(id):
		remote_players[id].queue_free()
		remote_players.erase(id)

func _on_remote_moved(data: Dictionary) -> void:
	var id := str(data.get("id", ""))
	if not remote_players.has(id):
		_on_remote_joined(data)
	if remote_players.has(id):
		remote_players[id].position = Vector3(float(data.get("x", 0)), 0.8, float(data.get("z", 0)))
		remote_players[id].rotation.y = float(data.get("yaw", 0))

func _process(_delta: float) -> void:
	if is_instance_valid(network) and is_instance_valid(player) and network.connected:
		network.send_position(player.global_position, player.rotation.y)

func _connect_online(create: bool) -> void:
	if not is_instance_valid(network):
		return
	var code := "" if create else room_input.text.strip_edges()
	await network.connect_room(server_input.text, name_input.text, code)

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

	var online_panel := PanelContainer.new()
	online_panel.position = Vector2(18, 170)
	online_panel.custom_minimum_size = Vector2(300, 190)
	layer.add_child(online_panel)
	var online_box := VBoxContainer.new()
	online_panel.add_child(online_box)
	var online_title := Label.new()
	online_title.text = "بازی آنلاین ۲ تا ۶ نفره"
	online_box.add_child(online_title)
	name_input = LineEdit.new()
	name_input.placeholder_text = "نام بازیکن"
	name_input.text = "Player"
	online_box.add_child(name_input)
	server_input = LineEdit.new()
	server_input.placeholder_text = "آدرس سرور wss://..."
	server_input.text = "wss://night-shift-godot-server.onrender.com"
	online_box.add_child(server_input)
	var create_button := Button.new()
	create_button.text = "ساخت اتاق آنلاین"
	create_button.pressed.connect(func(): _connect_online(true))
	online_box.add_child(create_button)
	room_input = LineEdit.new()
	room_input.placeholder_text = "کد اتاق"
	online_box.add_child(room_input)
	var join_button := Button.new()
	join_button.text = "ورود با کد"
	join_button.pressed.connect(func(): _connect_online(false))
	online_box.add_child(join_button)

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
	if is_instance_valid(network):
		network.send_collect()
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
