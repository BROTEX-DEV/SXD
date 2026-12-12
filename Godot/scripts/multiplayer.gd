extends Node

signal joined(data: Dictionary)
signal player_joined(data: Dictionary)
signal player_left(data: Dictionary)
signal remote_moved(data: Dictionary)
signal item_count_changed(count: int)
signal game_started
signal connection_error(message: String)

var socket := WebSocketPeer.new()
var connected := false
var my_id := ""
var room_code := ""
var nickname := "Player"
var server_url := ""
var _send_timer := 0.0
var _last_position := Vector3.ZERO
var _last_yaw := 0.0

func connect_room(url: String, name: String, code: String = "") -> void:
	server_url = url.strip_edges()
	nickname = name.strip_edges().left(16)
	if nickname.is_empty():
		nickname = "Player"
	if server_url.is_empty():
		connection_error.emit("آدرس سرور را وارد کن.")
		return
	var err := socket.connect_to_url(server_url)
	if err != OK:
		connection_error.emit("اتصال برقرار نشد؛ آدرس سرور را بررسی کن.")
		return
	var deadline := Time.get_ticks_msec() + 8000
	while socket.get_ready_state() == WebSocketPeer.STATE_CONNECTING and Time.get_ticks_msec() < deadline:
		socket.poll()
		await get_tree().process_frame
	if socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		connection_error.emit("سرور پاسخ نداد.")
		return
	connected = true
	var payload := {"type":"join" if not code.is_empty() else "create","name":nickname}
	if not code.is_empty():
		payload["code"] = code.to_upper()
	socket.send_text(JSON.stringify(payload))

func _process(delta: float) -> void:
	if not connected:
		return
	socket.poll()
	if socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		connected = false
		connection_error.emit("ارتباط با سرور قطع شد.")
		return
	while socket.get_available_packet_count() > 0:
		var packet := socket.get_packet().get_string_from_utf8()
		var parsed = JSON.parse_string(packet)
		if parsed is Dictionary:
			_handle_message(parsed)
	_send_timer += delta
	if _send_timer >= 0.08:
		_send_timer = 0.0

func _handle_message(data: Dictionary) -> void:
	match str(data.get("type","")):
		"joined":
			my_id = str(data.get("id",""))
			room_code = str(data.get("code",""))
			joined.emit(data)
		"player_joined":
			player_joined.emit(data.get("player",{}))
		"player_left":
			player_left.emit(data)
		"move":
			remote_moved.emit(data)
		"items":
			item_count_changed.emit(int(data.get("items",0)))
		"started":
			game_started.emit()
		"error":
			connection_error.emit(str(data.get("message","خطای سرور")))

func send_position(pos: Vector3, yaw: float) -> void:
	if not connected or socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	if pos.distance_to(_last_position) < 0.035 and absf(yaw-_last_yaw) < 0.025:
		return
	_last_position = pos
	_last_yaw = yaw
	socket.send_text(JSON.stringify({"type":"move","x":pos.x,"y":pos.y,"z":pos.z,"yaw":yaw}))

func send_collect() -> void:
	if connected:
		socket.send_text(JSON.stringify({"type":"collect"}))

func close_connection() -> void:
	connected = false
	if socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		socket.close()
