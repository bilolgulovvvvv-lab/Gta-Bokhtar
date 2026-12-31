extends "res://Gameplay/Online/OnlineManager.gd"

# GTA-BOKHTAR — Сервери алоҳида (dedicated server), фармони Geniye 2026-12-31
# Бозингарон аз интернет ба ин сервер пайваст мешаванд, ID-и худро (BX-...)
# сабт мекунанд ва бо ID-и дӯст дар як ҳуҷра = як шаҳри Бохтар бозӣ мекунанд.
# Сервер шаҳрро намекашад (headless): танҳо пайваст, ҳуҷра ва ҷойҳоро мефиристад.
# РОСТ: барои кор дар интернет хостинг/VPS лозим (ҳар моҳ пулӣ) ва порти UDP
# бояд кушода бошад. Тарзи рондан: Server/README.md

func _ready() -> void:
	name = "OnlineManager"
	is_dedicated_server = true
	online_mode = true
	is_host = true
	var port: int = PORT
	var max_players: int = 64
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for i in range(args.size()):
		if args[i] == "--port" and i + 1 < args.size():
			port = int(args[i + 1])
		elif args[i] == "--max-players" and i + 1 < args.size():
			max_players = int(args[i + 1])
	peer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(port, max_players)
	if err != OK:
		push_error("[SERVER] create_server failed err=%d port=%d" % [err, port])
		print("[SERVER] ERROR create_server err=%d port=%d" % [err, port])
		get_tree().quit(1)
		return
	multiplayer.multiplayer_peer = peer
	multiplayer.peer_connected.connect(func(peer_id: int) -> void:
		print("[SERVER] connect peer=%d" % peer_id)
	)
	multiplayer.peer_disconnected.connect(func(peer_id: int) -> void:
		print("[SERVER] disconnect peer=%d" % peer_id)
		server_peer_left(peer_id)
	)
	print("[SERVER] GTA BOKHTAR SERVER READY port=%d max_players=%d" % [port, max_players])

func _process(_delta: float) -> void:
	pass # сервер бозингари худ надорад
