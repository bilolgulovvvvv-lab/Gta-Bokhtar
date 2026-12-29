extends Node3D
class_name DayNightCycle

# GTA-BOKHTAR
# City/DayNightCycle.gd
# Системаи гардиши шабу рӯз ва обу ҳаво (Борон ва Раъду барқ) дар шаҳри Бохтар

@export var day_length_seconds: float = 180.0 # 3 дақиқа барои 24 соати бозӣ
@export var start_time_hours: float = 12.0 # Оғоз аз нисфирӯзӣ

var current_hour: float = 12.0
var sun: DirectionalLight3D
var world_environment: WorldEnvironment
var street_lights: Array[OmniLight3D] = []

# Обу ҳаво (Weather)
var is_raining: bool = false
var rain_audio_player: AudioStreamPlayer
var thunder_audio_player: AudioStreamPlayer
var thunder_light: DirectionalLight3D
var thunder_timer: float = 0.0

func _ready() -> void:
	current_hour = start_time_hours
	_setup_audio()
	_find_environment_nodes()
	_create_street_lights()

func _find_environment_nodes() -> void:
	sun = get_parent().get_node_or_null("Sun") as DirectionalLight3D
	world_environment = get_parent().get_node_or_null("WorldEnvironment") as WorldEnvironment

	thunder_light = DirectionalLight3D.new()
	thunder_light.name = "ThunderFlashLight"
	thunder_light.light_color = Color(0.9, 0.95, 1.0)
	thunder_light.light_energy = 0.0
	thunder_light.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	add_child(thunder_light)

func _setup_audio() -> void:
	rain_audio_player = AudioStreamPlayer.new()
	rain_audio_player.name = "RainAudio"
	rain_audio_player.volume_db = -6.0
	if ResourceLoader.exists("res://Audio/Weather/rain.wav"):
		rain_audio_player.stream = load("res://Audio/Weather/rain.wav")
	add_child(rain_audio_player)

	thunder_audio_player = AudioStreamPlayer.new()
	thunder_audio_player.name = "ThunderAudio"
	thunder_audio_player.volume_db = 2.0
	if ResourceLoader.exists("res://Audio/Weather/thunder.wav"):
		thunder_audio_player.stream = load("res://Audio/Weather/thunder.wav")
	add_child(thunder_audio_player)

func _create_street_lights() -> void:
	# Чароғакҳои кӯчаҳои шаҳри Бохтар (дар шаб фаъол мешаванд)
	var lamp_positions: Array[Vector3] = [
		Vector3(7.0, 4.2, 0.0),
		Vector3(-7.0, 4.2, 0.0),
		Vector3(7.0, 4.2, 20.0),
		Vector3(-7.0, 4.2, 20.0),
		Vector3(7.0, 4.2, -20.0),
		Vector3(-7.0, 4.2, -20.0),
	]
	for pos in lamp_positions:
		var light: OmniLight3D = OmniLight3D.new()
		light.position = pos
		light.light_color = Color(1.0, 0.88, 0.65)
		light.light_energy = 0.0
		light.omni_range = 16.0
		light.shadow_enabled = false
		add_child(light)
		street_lights.append(light)

func _process(delta: float) -> void:
	# Афзоиши вақт (24 соат)
	var time_increment: float = (24.0 / day_length_seconds) * delta
	current_hour = fposmod(current_hour + time_increment, 24.0)

	_update_sun_and_sky()
	_update_weather(delta)

func _update_sun_and_sky() -> void:
	# Ҳисоби кунҷи офтоб аз рӯи вақт (соати 12 офтоб дар авҷ аст)
	var sun_angle_deg: float = ((current_hour - 6.0) / 24.0) * 360.0
	if sun != null:
		sun.rotation_degrees.x = -sin(deg_to_rad(sun_angle_deg)) * 65.0 - 15.0
		sun.rotation_degrees.y = -sun_angle_deg

		# Муайян кардани вақти рӯз (Саҳар, Рӯз, Шом, Шаб)
		var is_night: bool = current_hour < 5.5 or current_hour > 19.5
		var is_dawn: bool = current_hour >= 5.5 and current_hour < 7.5
		var is_dusk: bool = current_hour >= 18.0 and current_hour <= 19.5

		if is_night:
			sun.light_color = Color(0.25, 0.35, 0.60)
			sun.light_energy = 0.12
		elif is_dawn:
			var t: float = (current_hour - 5.5) / 2.0
			sun.light_color = Color(1.0, 0.65, 0.40).lerp(Color(1.0, 0.95, 0.85), t)
			sun.light_energy = lerpf(0.2, 1.15, t)
		elif is_dusk:
			var t: float = (current_hour - 18.0) / 1.5
			sun.light_color = Color(1.0, 0.95, 0.85).lerp(Color(1.0, 0.45, 0.22), t)
			sun.light_energy = lerpf(1.15, 0.2, t)
		else:
			sun.light_color = Color(1.0, 0.98, 0.90)
			sun.light_energy = 1.25

		# Идоракунии чароғҳои кӯча (Шабона равшан мешаванд)
		var street_energy: float = 2.2 if is_night else 0.0
		for lamp in street_lights:
			lamp.light_energy = move_toward(lamp.light_energy, street_energy, 1.5 * get_process_delta_time())

	if world_environment != null and world_environment.environment != null:
		var env: Environment = world_environment.environment
		var is_night: bool = current_hour < 5.5 or current_hour > 19.5
		if is_night:
			env.background_color = Color(0.04, 0.06, 0.12)
			env.ambient_light_color = Color(0.12, 0.16, 0.24)
			env.ambient_light_energy = 0.3
			env.fog_light_color = Color(0.05, 0.07, 0.14)
		else:
			env.background_color = Color(0.42, 0.68, 0.88)
			env.ambient_light_color = Color(0.74, 0.82, 0.88)
			env.ambient_light_energy = 0.55
			env.fog_light_color = Color(0.66, 0.76, 0.82)

func toggle_weather() -> void:
	set_rain(not is_raining)

func set_rain(active: bool) -> void:
	is_raining = active
	if is_raining:
		if rain_audio_player != null and not rain_audio_player.playing:
			rain_audio_player.play()
		thunder_timer = randf_range(6.0, 14.0)
	else:
		if rain_audio_player != null:
			rain_audio_player.stop()
		if thunder_light != null:
			thunder_light.light_energy = 0.0

	var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
	if hud != null and hud.has_method("show_weather_banner"):
		hud.call("show_weather_banner", "🌧️ Борон фаъол шуд!" if is_raining else "☀️ Ҳавои соф!")

func _update_weather(delta: float) -> void:
	if not is_raining:
		return

	thunder_timer -= delta
	if thunder_timer <= 0.0:
		_trigger_thunder()
		thunder_timer = randf_range(12.0, 22.0)

	if thunder_light != null and thunder_light.light_energy > 0.0:
		thunder_light.light_energy = move_toward(thunder_light.light_energy, 0.0, delta * 12.0)

func _trigger_thunder() -> void:
	if thunder_light != null:
		thunder_light.light_energy = 4.5
	if thunder_audio_player != null:
		thunder_audio_player.play()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_T:
			toggle_weather()
