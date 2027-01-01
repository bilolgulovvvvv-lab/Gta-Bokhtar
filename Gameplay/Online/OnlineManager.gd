extends Node
class_name OnlineManager

# GTA-BOKHTAR — Онлайн бо ID (фармони Geniye 2026-12-31)
# OFFLINE: худат танҳо. ONLINE: лобби, ID-и ту, HOST/JOIN, бозингари дигар
# дар ҳамон шаҳри Бохтар бо номи ID ва ҳаракати ҳамоҳанг (ENet).
# РОСТ: бо ID аз интернет якдигарро ёфтан сервер мехоҳад. Ҳоло HOST/JOIN
# дар ҳамон Wi-Fi бо IP-и соҳиб кор мекунад; ID коди ҳуҷра/шинохт аст.

const PORT: int = 7777
const MAX_PLAYERS: int = 8

static var online_mode: bool = false
static var is_host: bool = false
static var via_server: bool = false # ба сервери алоҳида (Server/) пайваст
static var is_dedicated_server: bool = false # ин нусха худи сервер аст
static var room_id: String = "" # ҳуҷра = ID-и соҳиб (BX-...)
static var my_id: String = ""
static var peer: ENetMultiplayerPeer = null
static var _guest_id: String = ""

var _remotes: Dictionary = {} # peer_id -> Node3D
var _remote_state: Dictionary = {} # peer_id -> {target, rot, driving, speed, anim}
var _registry: Dictionary = {} # СЕРВЕР: peer_id -> {"id": BX-..., "room": BX-...}
var _sync_timer: float = 0.0

static func _make_id() -> String:
	var alphabet: String = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var code: String = ""
	for i in range(6):
		code += alphabet[rng.randi_range(0, alphabet.length() - 1)]
	return "BX-" + code

# ID-и устувор барои ҳар аккаунт (дар телефон); GUEST — муваққатӣ, сабт намешавад
static func ensure_id(account: String) -> String:
	if account == "guest":
		if _guest_id.is_empty():
			_guest_id = _make_id()
		my_id = _guest_id
		return my_id
	var path: String = "user://gta_bokhtar_id_%s.txt" % account
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f != null:
			var saved: String = f.get_as_text().strip_edges()
			f.close()
			if saved.begins_with("BX-") and saved.length() >= 6:
				my_id = saved
				return my_id
	my_id = _make_id()
	var out := FileAccess.open(path, FileAccess.WRITE)
	if out != null:
		out.store_string(my_id)
		out.close()
	return my_id

static func local_ip() -> String:
	for addr in IP.get_local_addresses():
		var a: String = String(addr)
		if a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172."):
			return a
	return "—"

# Адреси сервер дар телефон сабт мешавад (хостинг шавад, ҳамонро менависӣ)
static func load_server_address() -> String:
	var path: String = "user://gta_bokhtar_server.txt"
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f != null:
			var saved: String = f.get_as_text().strip_edges()
			f.close()
			return saved
	return ""

static func save_server_address(address: String) -> void:
	var out := FileAccess.open("user://gta_bokhtar_server.txt", FileAccess.WRITE)
	if out != null:
		out.store_string(address.strip_edges())
		out.close()

# Ба сервери алоҳида даро: ҳуҷра = ID-и соҳиб, дӯст бо ҳамон ID меёбад
static func join_server(node: Node, address: String, room: String) -> Error:
	_close_peer(node)
	peer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_client(address.strip_edges(), PORT)
	if err != OK:
		peer = null
		return err
	node.multiplayer.multiplayer_peer = peer
	online_mode = true
	is_host = false
	via_server = true
	room_id = room.strip_edges().to_upper()
	return OK

static func host_game(node: Node) -> Error:
	_close_peer(node)
	peer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(PORT, MAX_PLAYERS)
	if err != OK:
		peer = null
		return err
	node.multiplayer.multiplayer_peer = peer
	online_mode = true
	is_host = true
	via_server = false
	room_id = my_id
	return OK

static func join_game(node: Node, address: String) -> Error:
	_close_peer(node)
	peer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_client(address.strip_edges(), PORT)
	if err != OK:
		peer = null
		return err
	node.multiplayer.multiplayer_peer = peer
	online_mode = true
	is_host = false
	via_server = false
	room_id = ""
	return OK

static func _close_peer(node: Node) -> void:
	if peer != null:
		peer.close()
		peer = null
	if node != null and node.multiplayer != null:
		node.multiplayer.multiplayer_peer = null

static func set_offline(node: Node) -> void:
	_close_peer(node)
	online_mode = false
	is_host = false
	via_server = false
	room_id = ""

# --- Дар шаҳр: бозингарони дигар + ID дар экран ---
func _ready() -> void:
	name = "OnlineManager"
	# OFFLINE/ONLINE дар HUD не — танҳо дар настройка (фармони Geniye)
	if online_mode and multiplayer.multiplayer_peer != null:
		multiplayer.peer_connected.connect(_on_peer_connected)
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)
		multiplayer.connection_failed.connect(func() -> void:
			_set_status("Пайваст нашуд — IP/Wi-Fi-ро санҷ")
		)
		_set_status("ONLINE%s" % (" · HOST" if is_host else "")) # ID танҳо дар настройка
		if via_server:
			# Ба сервер: «ман BX-..., дар ҳуҷраи BX-... ҳастам»
			_register.rpc_id(1, my_id, room_id)

func _set_status(text: String) -> void:
	# OFFLINE/ONLINE танҳо дар настройка; хабарҳои кӯтоҳ тавассути HUD
	if text.begins_with("OFFLINE") or text.begins_with("ONLINE"):
		return
	var hud: Node = get_tree().get_first_node_in_group("mobile_hud") if is_inside_tree() else null
	if hud != null and hud.has_method("show_interaction_hint"):
		hud.call("show_interaction_hint", text)

func _process(delta: float) -> void:
	_interpolate_remotes(delta)
	if not online_mode or multiplayer.multiplayer_peer == null:
		return
	if multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	if multiplayer.get_peers().is_empty():
		return
	_sync_timer += delta
	if _sync_timer < 0.1:
		return
	_sync_timer = 0.0
	var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		player = get_parent().get_node_or_null("Player") as Node3D
	if player != null:
		var driving: bool = player.get("current_vehicle") != null
		if via_server:
			# Танҳо ба сервер; сервер ба ҳамҳуҷраҳо мефиристад
			_sync_player.rpc_id(1, player.global_position, player.global_rotation.y, my_id, multiplayer.get_unique_id(), driving)
		else:
			_sync_player.rpc(player.global_position, player.global_rotation.y, my_id, multiplayer.get_unique_id(), driving)

func _on_peer_connected(peer_id: int) -> void:
	_set_status("Дӯст пайваст шуд!")
	if via_server:
		return # ҳамоҳангӣ тавассути сервер меравад
	var player: Node3D = get_parent().get_node_or_null("Player") as Node3D
	if player != null:
		_sync_player.rpc_id(peer_id, player.global_position, player.global_rotation.y, my_id, multiplayer.get_unique_id(), player.get("current_vehicle") != null)

func _on_peer_disconnected(peer_id: int) -> void:
	if _remotes.has(peer_id):
		(_remotes[peer_id] as Node).queue_free()
		_remotes.erase(peer_id)
	_remote_state.erase(peer_id)
	_set_status("Дӯст баромад")

# --- СЕРВЕР: сабти бозингар ва ҳуҷра (ID-и соҳиб) ---
@rpc("any_peer", "reliable")
func _register(player_id: String, room: String) -> void:
	if not is_dedicated_server:
		return
	var peer_id: int = multiplayer.get_remote_sender_id()
	var clean_room: String = room.strip_edges().to_upper()
	if clean_room.is_empty():
		clean_room = player_id.strip_edges().to_upper()
	_registry[peer_id] = {"id": player_id.strip_edges().to_upper(), "room": clean_room}
	print("[SERVER] register peer=%d id=%s room=%s players=%d" % [peer_id, player_id, clean_room, _registry.size()])
	var count: int = 0
	for other in _registry.keys():
		if String(_registry[other]["room"]) == clean_room:
			count += 1
	_registered.rpc_id(peer_id, clean_room, count)

@rpc("any_peer", "reliable")
func _registered(room: String, count: int) -> void:
	_set_status("ONLINE · бозингар: %d" % count)

@rpc("any_peer", "reliable")
func _room_peer_left(peer_id: int) -> void:
	if _remotes.has(peer_id):
		(_remotes[peer_id] as Node).queue_free()
		_remotes.erase(peer_id)
	_remote_state.erase(peer_id)
	_set_status("Дӯст баромад")

# СЕРВЕР: бозингар баромад — ба ҳамҳуҷраҳо хабар деҳ
func server_peer_left(peer_id: int) -> void:
	if not _registry.has(peer_id):
		return
	var room: String = String(_registry[peer_id]["room"])
	_registry.erase(peer_id)
	print("[SERVER] leave peer=%d room=%s players=%d" % [peer_id, room, _registry.size()])
	for other in _registry.keys():
		if String(_registry[other]["room"]) == room:
			_room_peer_left.rpc_id(int(other), peer_id)

@rpc("any_peer", "unreliable")
func _sync_player(pos: Vector3, rot_y: float, sender_id: String, origin_peer: int = 0, driving: bool = false) -> void:
	if is_dedicated_server:
		# Сервер ҷойро танҳо ба ҳамҳуҷраҳои фиристанда мефиристад
		var from_peer: int = multiplayer.get_remote_sender_id()
		if not _registry.has(from_peer):
			return
		var room: String = String(_registry[from_peer]["room"])
		for other in _registry.keys():
			if int(other) != from_peer and String(_registry[other]["room"]) == room:
				_sync_player.rpc_id(int(other), pos, rot_y, sender_id, from_peer, driving)
		return
	var peer_id: int = origin_peer if origin_peer > 0 else multiplayer.get_remote_sender_id()
	if peer_id == 0 or peer_id == multiplayer.get_unique_id():
		return
	var avatar: Node3D = _remotes.get(peer_id, null)
	if avatar == null:
		avatar = Node3D.new()
		avatar.name = "RemotePlayer_%d" % peer_id
		var model: Node3D = HumanoidModel.create_humanoid(false, Color(0.85, 0.35, 0.15), Color(0.12, 0.15, 0.22), Color(0.82, 0.62, 0.48), Color(0.08, 0.06, 0.05), false)
		avatar.add_child(model)
		get_parent().add_child(avatar)
		avatar.global_position = pos
		avatar.global_rotation.y = rot_y
		_remotes[peer_id] = avatar
		_remote_state[peer_id] = {"target": pos, "rot": rot_y, "driving": driving, "speed": 0.0, "anim": ""}
		_set_status("Дӯст дар шаҳр аст!")
		return
	var st: Dictionary = _remote_state.get(peer_id, {})
	# Суръат аз ҷойҳои шабака (ҳар 0.1с) — дар телефон ҳам, дар тест ҳам рост
	var net_speed: float = (st.get("target", pos) as Vector3).distance_to(pos) / 0.1
	st["speed"] = lerpf(float(st.get("speed", 0.0)), net_speed, 0.5)
	st["target"] = pos
	st["rot"] = rot_y
	st["driving"] = driving
	st["last_sync_ms"] = Time.get_ticks_msec()
	_remote_state[peer_id] = st

# Дӯст ҷаҳиш намекунад: ба ҷойи нав нарм меравад, пойҳояш ҳаракат мекунанд
func _interpolate_remotes(delta: float) -> void:
	if delta <= 0.0:
		return
	for peer_id in _remotes.keys():
		var avatar: Node3D = _remotes[peer_id]
		var st: Dictionary = _remote_state.get(peer_id, {})
		if avatar == null or st.is_empty():
			continue
		var target: Vector3 = st["target"]
		var before: Vector3 = avatar.global_position
		if before.distance_to(target) > 25.0:
			avatar.global_position = target # дур шуд (телепорт/Дубай) — якбора
		else:
			avatar.global_position = before.lerp(target, clampf(delta * 10.0, 0.0, 1.0))
		avatar.global_rotation.y = lerp_angle(avatar.global_rotation.y, float(st["rot"]), clampf(delta * 10.0, 0.0, 1.0))
		if avatar.global_position.distance_to(target) < 0.05 and Time.get_ticks_msec() - int(st.get("last_sync_ms", 0)) > 350:
			st["speed"] = lerpf(float(st.get("speed", 0.0)), 0.0, clampf(delta * 6.0, 0.0, 1.0))
		var want: String = "idle"
		if bool(st.get("driving", false)):
			want = "crouch" # дар мошин нишаста
		elif float(st["speed"]) > 4.5:
			want = "run"
		elif float(st["speed"]) > 0.4:
			want = "walk"
		if want != String(st.get("anim", "")):
			st["anim"] = want
			var ap := avatar.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if ap != null and ap.has_animation(want):
				ap.play(want, 0.15)
		_remote_state[peer_id] = st
