extends Node
class_name RadioSystem

# GTA-BOKHTAR
# Audio/Radio/RadioSystem.gd
# Системаи радиои мошин бо мавҷҳои миллӣ ва мусиқии шаҳри Бохтар

const STATIONS: Array[Dictionary] = [
	{ "name": "📻 Радио Бохтар FM", "pitch": 1.0, "volume": 0.0 },
	{ "name": "📻 Садои Ватан", "pitch": 0.85, "volume": -1.0 },
	{ "name": "📻 Хип-Хопи Кӯлобу Бохтар", "pitch": 1.15, "volume": 1.5 },
	{ "name": "🔇 Радио Хомӯш", "pitch": 1.0, "volume": -80.0 }
]

var current_station_index: int = 0
var audio_player: AudioStreamPlayer
var is_active: bool = false

func _ready() -> void:
	audio_player = AudioStreamPlayer.new()
	audio_player.name = "RadioPlayer"
	if ResourceLoader.exists("res://Audio/Radio/station1-beat.wav"):
		var stream: AudioStream = load("res://Audio/Radio/station1-beat.wav")
		audio_player.stream = stream
	add_child(audio_player)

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
		audio_player.volume_db = vol
		audio_player.pitch_scale = pitch
		if not audio_player.playing:
			audio_player.play()

	var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
	if hud != null and hud.has_method("show_radio_banner"):
		hud.call("show_radio_banner", station["name"])
