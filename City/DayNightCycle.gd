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
var sky_material: ShaderMaterial
var street_lights: Array[OmniLight3D] = []

# Обу ҳаво (Weather)
var is_raining: bool = false
var rain_audio_player: AudioStreamPlayer
var thunder_audio_player: AudioStreamPlayer
var thunder_light: DirectionalLight3D
var thunder_timer: float = 0.0
var is_night: bool = false
var rain_particles: GPUParticles3D
var weather_change_timer: float = 0.0
var lamp_relocate_timer: float = 0.0
var wetness: float = 0.0 # асфалти тар: боронда зиёд, баъд оҳиста хушк
const MAX_STREET_LIGHTS: int = 14

func _ready() -> void:
	current_hour = start_time_hours
	add_to_group("day_night")
	_setup_audio()
	_find_environment_nodes()
	_create_street_lights()
	_create_rain_particles()
	weather_change_timer = randf_range(150.0, 300.0)

func _find_environment_nodes() -> void:
	sun = get_parent().get_node_or_null("Sun") as DirectionalLight3D
	world_environment = get_parent().get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world_environment != null and world_environment.environment != null and world_environment.environment.sky != null:
		sky_material = world_environment.environment.sky.sky_material as ShaderMaterial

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
	# Ҳавзи чароғҳои кӯча: шабона дар канори роҳҳои наздик ба бозигар ҷой мегиранд
	for i in range(MAX_STREET_LIGHTS):
		var light: OmniLight3D = OmniLight3D.new()
		light.name = "StreetLight%d" % i
		light.light_color = Color(1.0, 0.82, 0.55)
		light.light_energy = 0.0
		light.omni_range = 18.0
		light.omni_attenuation = 1.4
		light.shadow_enabled = false
		light.visible = false
		add_child(light)
		street_lights.append(light)

func _relocate_street_lights() -> void:
	var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var world: World3D = player.get_world_3d()
	var spacing: float = 28.0
	var base: Vector3 = (player.global_position / spacing).floor() * spacing
	var spots: Array[Vector3] = []
	for ring in range(0, 5):
		for gx in range(-ring, ring + 1):
			for gz in range(-ring, ring + 1):
				if maxi(absi(gx), absi(gz)) != ring or spots.size() >= MAX_STREET_LIGHTS:
					continue
				var probe: Vector3 = Vector3(base.x + gx * spacing, player.global_position.y, base.z + gz * spacing)
				if WorldUtil.is_road(world, probe):
					probe.y = WorldUtil.ground_height(world, probe, probe.y) + 6.5
					spots.append(probe)
	for i in range(street_lights.size()):
		var lamp: OmniLight3D = street_lights[i]
		if i < spots.size():
			lamp.global_position = spots[i]
			lamp.visible = true
		else:
			lamp.visible = false

func _create_rain_particles() -> void:
	rain_particles = GPUParticles3D.new()
	rain_particles.name = "RainParticles"
	rain_particles.amount = 1400 if OS.has_feature("mobile") else 3200
	rain_particles.lifetime = 1.1
	rain_particles.emitting = false
	rain_particles.visibility_aabb = AABB(Vector3(-30.0, -30.0, -30.0), Vector3(60.0, 50.0, 60.0))
	var material: ParticleProcessMaterial = ParticleProcessMaterial.new()
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	material.emission_box_extents = Vector3(22.0, 1.0, 22.0)
	material.direction = Vector3(0.08, -1.0, 0.0)
	material.spread = 3.0
	material.initial_velocity_min = 22.0
	material.initial_velocity_max = 28.0
	material.gravity = Vector3(0.0, -9.8, 0.0)
	rain_particles.process_material = material
	var drop: QuadMesh = QuadMesh.new()
	drop.size = Vector2(0.025, 0.55)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.75, 0.82, 0.95, 0.45)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	drop.material = mat
	rain_particles.draw_pass_1 = drop
	add_child(rain_particles)

func _process(delta: float) -> void:
	# Афзоиши вақт (24 соат)
	var time_increment: float = (24.0 / day_length_seconds) * delta
	current_hour = fposmod(current_hour + time_increment, 24.0)

	_update_sun_and_sky()
	_update_weather(delta)
	# Таршавии роҳ: борон ~25с тар мекунад, хушкшавӣ ~90с
	var wet_target: float = 1.0 if is_raining else 0.0
	var wet_rate: float = delta / 25.0 if is_raining else delta / 90.0
	var new_wet: float = move_toward(wetness, wet_target, wet_rate)
	if absf(new_wet - wetness) > 0.02 or (new_wet == wet_target and wetness != wet_target):
		wetness = new_wet
		var world: Node = get_tree().get_first_node_in_group("city_world")
		if world != null and world.has_method("set_wetness"):
			world.call("set_wetness", wetness)

	# Борони намоён бозигарро пайравӣ мекунад
	if rain_particles != null and is_raining:
		var cam: Camera3D = get_viewport().get_camera_3d()
		if cam != null:
			rain_particles.global_position = cam.global_position + Vector3(0.0, 14.0, 0.0)

	# Обу ҳаво худкор иваз мешавад
	weather_change_timer -= delta
	if weather_change_timer <= 0.0:
		weather_change_timer = randf_range(150.0, 300.0) if not is_raining else randf_range(60.0, 120.0)
		set_rain(not is_raining and randf() < 0.6)

	if is_night:
		lamp_relocate_timer -= delta
		if lamp_relocate_timer <= 0.0:
			lamp_relocate_timer = 3.0
			_relocate_street_lights()

func _update_sun_and_sky() -> void:
	# Ҳисоби кунҷи офтоб аз рӯи вақт (соати 12 офтоб дар авҷ аст)
	var sun_angle_deg: float = ((current_hour - 6.0) / 24.0) * 360.0
	if sun != null:
		sun.rotation_degrees.x = -sin(deg_to_rad(sun_angle_deg)) * 65.0 - 15.0
		sun.rotation_degrees.y = -sun_angle_deg

		# Муайян кардани вақти рӯз (Саҳар, Рӯз, Шом, Шаб)
		is_night = current_hour < 5.5 or current_hour > 19.5
		var is_dawn: bool = current_hour >= 5.5 and current_hour < 7.5
		var is_dusk: bool = current_hour >= 18.0 and current_hour <= 19.5

		if is_night:
			sun.light_color = Color(0.45, 0.55, 0.78)
			sun.light_energy = 0.35 # шаб камтаракак равшантар
		elif is_dawn:
			var t: float = (current_hour - 5.5) / 2.0
			sun.light_color = Color(1.0, 0.65, 0.40).lerp(Color(1.0, 0.95, 0.85), t)
			sun.light_energy = lerpf(0.2, 1.15, t)
		elif is_dusk:
			var t: float = (current_hour - 18.0) / 1.5
			sun.light_color = Color(1.0, 0.95, 0.85).lerp(Color(1.0, 0.45, 0.22), t)
			sun.light_energy = lerpf(1.15, 0.2, t)
		else:
			sun.light_color = Color(1.0, 0.93, 0.80) # офтоби гарм
			sun.light_energy = 1.18

		# Идоракунии чароғҳои кӯча (Шабона равшан мешаванд)
		var street_energy: float = 2.2 if is_night else 0.0
		for lamp in street_lights:
			lamp.light_energy = move_toward(lamp.light_energy, street_energy, 1.5 * get_process_delta_time())

	_update_sky_palette()
	if world_environment != null and world_environment.environment != null:
		var env: Environment = world_environment.environment
		if is_night:
			env.ambient_light_color = Color(0.35, 0.42, 0.58)
			env.ambient_light_energy = 0.85 # шаб камтаракак равшантар, рӯз бетағйир
			env.fog_light_color = Color(0.14, 0.18, 0.28)
		else:
			env.ambient_light_color = Color(0.70, 0.78, 0.88)
			env.ambient_light_energy = 0.30 # GTA dark
			env.fog_light_color = Color(0.48, 0.62, 0.78)
		if is_raining:
			# Ҳавои абрнок: равшании камтар
			env.ambient_light_energy *= 0.7
			if sun != null:
				sun.light_energy *= 0.45

# Осмони ҳақиқӣ: диски офтоб аз самти DirectionalLight мебарояд,
# рангҳо аз рӯи баландӣ — тулуъ/ғуруби норанҷӣ, рӯзи кабуд, шаби торик
func _update_sky_palette() -> void:
	if sky_material == null:
		return
	# баландӣ: 0 дар уфуқ (6:00/18:00), 1 нисфирӯзӣ, манфӣ шабона
	var elev: float = sin(deg_to_rad(((current_hour - 6.0) / 24.0) * 360.0))
	var day_t: float = clampf(elev * 1.5 + 0.30, 0.0, 1.0) if elev > -0.18 else 0.0
	var dusk_t: float = clampf(1.0 - absf(elev) * 3.0, 0.0, 1.0) * (1.0 if elev > -0.25 else 0.0)
	# рӯз: кабуди мулоими GTA V, уфуқи равшану туманнок; шом норанҷӣ; шаб торик
	var top: Color = Color(0.06, 0.10, 0.20).lerp(Color(0.16, 0.38, 0.70), day_t)
	top = top.lerp(Color(0.25, 0.32, 0.55), dusk_t * 0.6)
	var horizon: Color = Color(0.16, 0.20, 0.30).lerp(Color(0.60, 0.71, 0.82), day_t)
	horizon = horizon.lerp(Color(1.0, 0.58, 0.30), dusk_t * 0.85)
	var cloud_shade: Color = Color(0.08, 0.09, 0.13).lerp(Color(0.68, 0.72, 0.80), day_t)
	cloud_shade = cloud_shade.lerp(Color(0.85, 0.45, 0.35), dusk_t * 0.7)
	var coverage: float = 0.5
	if is_raining:
		top = top.lerp(Color(0.30, 0.34, 0.40), 0.7)
		horizon = horizon.lerp(Color(0.45, 0.50, 0.55), 0.7)
		cloud_shade = cloud_shade.lerp(Color(0.32, 0.34, 0.38), 0.7)
		coverage = 0.85
	sky_material.set_shader_parameter("sky_top_color", top)
	sky_material.set_shader_parameter("sky_horizon_color", horizon)
	sky_material.set_shader_parameter("ground_color", horizon.darkened(0.45))
	sky_material.set_shader_parameter("cloud_shade", cloud_shade)
	sky_material.set_shader_parameter("cloud_coverage", coverage)
	sky_material.set_shader_parameter("cloud_brightness", lerpf(0.12, 1.0, day_t) + dusk_t * 0.25)
	sky_material.set_shader_parameter("energy", lerpf(0.38, 1.0, day_t) + dusk_t * 0.5)


func toggle_weather() -> void:
	set_rain(not is_raining)

func set_rain(active: bool) -> void:
	is_raining = active
	if rain_particles != null:
		rain_particles.emitting = active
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
		hud.call("show_weather_banner", " Борон фаъол шуд!" if is_raining else " Ҳавои соф!")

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
