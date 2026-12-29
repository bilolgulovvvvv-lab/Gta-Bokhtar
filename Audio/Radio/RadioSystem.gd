extends Node
class_name RadioSystem

# GTA-BOKHTAR
# Audio/Radio/RadioSystem.gd
# Системаи радиои мошин бо мавҷҳои миллӣ ва мусиқии шаҳри Бохтар

const STATIONS: Array[Dictionary] = [
	{ "name": "📻 Радио Бохтар FM", "stream": "res://Audio/Radio/station1-beat.wav", "pitch": 1.0, "volume": 0.0 },
	{ "name": "📻 Садои Ватан", "stream": "res://Audio/Radio/station2-vatan.wav", "pitch": 1.0, "volume": -3.0 },
	{ "name": "📻 Хип-Хопи Кӯлобу Бохтар", "stream": "res://Audio/Radio/station3-hiphop.wav", "pitch": 1.0, "volume": -2.0 },
	{ "name": "📻 Вахш Поп 105.3", "stream": "res://Audio/Radio/station4-pop.wav", "pitch": 1.0, "volume": -3.0 },
	{ "name": "📻 Бохтар FM Шабона", "stream": "res://Audio/Radio/station1-beat.wav", "pitch": 0.85, "volume": -2.0 },
	{ "name": "🔇 Радио Хомӯш", "stream": "", "pitch": 1.0, "volume": -80.0 }
]
var stream_cache: Dictionary = {}

var current_station_index: int = 0
var audio_player: AudioStreamPlayer
var is_active: bool = false

func _ready() -> void:
	audio_player = AudioStreamPlayer.new()
	audio_player.name = "RadioPlayer"
	add_child(audio_player)
	# Суруд ба охир расад — аз нав (loop)
	audio_player.finished.connect(func() -> void:
		if is_active:
			audio_player.play()
	)

func _get_stream(path: String) -> AudioStream:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	if not stream_cache.has(path):
		stream_cache[path] = load(path)
	return stream_cache[path]

func start_radio() -> void:
	is_active = true
	_apply_station()

func stop_radio() -> void:
	is_active = false
	if audio_player != null:
		audio_player.stop()

func next_station() -> String:
	current_station_index = (current_station_index + 1) % STATIONS.size()
	_apply_station()
	return get_current_station_name()

func prev_station() -> String:
	current_station_index = (current_station_index - 1 + STATIONS.size()) % STATIONS.size()
	_apply_station()
	return get_current_station_name()

func get_current_station_name() -> String:
	return STATIONS[current_station_index]["name"]

func _apply_station() -> void:
	if not is_active:
		return
	var station: Dictionary = STATIONS[current_station_index]
	var vol: float = station["volume"]
	var pitch: float = station["pitch"]

	if vol <= -70.0:
		if audio_player.playing:
			audio_player.stop()
	else:
		var stream: AudioStream = _get_stream(String(station.get("stream", "")))
		var changed: bool = audio_player.stream != stream
		audio_player.stream = stream
		audio_player.volume_db = vol
		audio_player.pitch_scale = pitch
		if stream != null and (changed or not audio_player.playing):
			audio_player.play()

	var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
	if hud != null and hud.has_method("show_radio_banner"):
		hud.call("show_radio_banner", station["name"])
