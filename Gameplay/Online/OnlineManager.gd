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
static var my_id: String = ""
static var peer: ENetMultiplayerPeer = null
static var _guest_id: String = ""

var _remotes: Dictionary = {} # peer_id -> Node3D
var _sync_timer: float = 0.0
var _status_label: Label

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

# --- Дар шаҳр: бозингарони дигар + ID дар экран ---
func _ready() -> void:
	name = "OnlineManager"
	_build_id_label()
	if online_mode and multiplayer.multiplayer_peer != null:
		multiplayer.peer_connected.connect(_on_peer_connected)
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)
		multiplayer.connection_failed.connect(func() -> void:
			_set_status("Пайваст нашуд — IP/Wi-Fi-ро санҷ")
		)
		_set_status("ONLINE · ID: %s%s" % [my_id, " · HOST" if is_host else ""])

func _build_id_label() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 60
	add_child(layer)
	_status_label = Label.new()
	_status_label.position = Vector2(430.0, 8.0)
	_status_label.size = Vector2(420.0, 30.0)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 18)
	_status_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.45))
	_status_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_status_label.add_theme_constant_override("shadow_offset_x", 2)
	_status_label.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(_status_label)
	_set_status("%s · ID: %s" % ["ONLINE" if online_mode else "OFFLINE", my_id])

func _set_status(text: String) -> void:
	if _status_label != null:
		_status_label.text = text

func _process(delta: float) -> void:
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
		_sync_player.rpc(player.global_position, player.global_rotation.y, my_id)

func _on_peer_connected(peer_id: int) -> void:
	_set_status("Дӯст пайваст шуд! · ID: %s" % my_id)
	var player: Node3D = get_parent().get_node_or_null("Player") as Node3D
	if player != null:
		_sync_player.rpc_id(peer_id, player.global_position, player.global_rotation.y, my_id)

func _on_peer_disconnected(peer_id: int) -> void:
	if _remotes.has(peer_id):
		(_remotes[peer_id] as Node).queue_free()
		_remotes.erase(peer_id)
	_set_status("Дӯст баромад · ID: %s" % my_id)

@rpc("any_peer", "unreliable")
func _sync_player(pos: Vector3, rot_y: float, sender_id: String) -> void:
	var peer_id: int = multiplayer.get_remote_sender_id()
	if peer_id == 0 or peer_id == multiplayer.get_unique_id():
		return
	var avatar: Node3D = _remotes.get(peer_id, null)
	if avatar == null:
		avatar = Node3D.new()
		avatar.name = "RemotePlayer_%d" % peer_id
		var model: Node3D = HumanoidModel.create_humanoid(false, Color(0.85, 0.35, 0.15), Color(0.12, 0.15, 0.22), Color(0.82, 0.62, 0.48), Color(0.08, 0.06, 0.05), false)
		avatar.add_child(model)
		var label := Label3D.new()
		label.text = sender_id
		label.position = Vector3(0.0, 2.15, 0.0)
		label.font_size = 64
		label.pixel_size = 0.006
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = Color(1.0, 0.9, 0.45)
		label.outline_size = 12
		avatar.add_child(label)
		get_parent().add_child(avatar)
		_remotes[peer_id] = avatar
		_set_status("Дӯст дар шаҳр аст: %s" % sender_id)
	avatar.global_position = pos
	avatar.global_rotation.y = rot_y
