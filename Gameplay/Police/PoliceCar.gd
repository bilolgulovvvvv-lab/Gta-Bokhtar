extends VehicleController
class_name PoliceCar

# GTA-BOKHTAR
# Gameplay/Police/PoliceCar.gd
# Мошини полиси шаҳри Бохтар (Милитсия) бо чароғакҳои кабуду сурх, сирена ва таъқиби ҷинояткорон

var siren_audio_player: AudioStreamPlayer3D
var siren_active: bool = false
var beacon_flash_timer: float = 0.0
var red_beacon_light: OmniLight3D
var blue_beacon_light: OmniLight3D
var red_lens_mesh: MeshInstance3D
var blue_lens_mesh: MeshInstance3D

var target_player: PlayerController
var chase_vehicle: VehicleController # Мошини ҷинояткор (сурхро гузашт)
var arrest_distance: float = 3.8
var ram_damage: float = 25.0

func _ready() -> void:
	super._ready()
	add_to_group("police_vehicles")
	add_to_group("police")
	engine_power = 2600.0 # Мошини тезтар барои таъқиб
	traffic_speed_target = 18.0
	_setup_police_siren()
	_setup_police_lightbar()

func _setup_police_siren() -> void:
	siren_audio_player = AudioStreamPlayer3D.new()
	siren_audio_player.name = "PoliceSirenAudio"
	siren_audio_player.volume_db = 1.0
	siren_audio_player.max_distance = 80.0
	siren_audio_player.unit_size = 4.0
	if ResourceLoader.exists("res://Audio/Police/siren.wav"):
		var stream: AudioStream = load("res://Audio/Police/siren.wav")
		siren_audio_player.stream = stream
	add_child(siren_audio_player)

func _setup_police_lightbar() -> void:
	# Маяки болои бом (Lightbar)
	var bar_root: Node3D = Node3D.new()
	bar_root.name = "Lightbar"
	bar_root.position = Vector3(0.0, 1.45, -0.2)
	add_child(bar_root)

	# Пойгоҳи маяк (Base)
	var base_mesh: MeshInstance3D = MeshInstance3D.new()
	var base_box: BoxMesh = BoxMesh.new()
	base_box.size = Vector3(0.9, 0.08, 0.22)
	base_mesh.mesh = base_box
	base_mesh.material_override = _standard_material(Color(0.1, 0.1, 0.12), 0.3, 0.8)
	bar_root.add_child(base_mesh)

	# Чароғаки сурх (Red Lens)
	red_lens_mesh = MeshInstance3D.new()
	var red_box: BoxMesh = BoxMesh.new()
	red_box.size = Vector3(0.38, 0.14, 0.20)
	red_lens_mesh.mesh = red_box
	red_lens_mesh.position = Vector3(-0.25, 0.08, 0.0)
	var red_mat: StandardMaterial3D = StandardMaterial3D.new()
	red_mat.albedo_color = Color(1.0, 0.1, 0.1)
	red_mat.emission_enabled = true
	red_mat.emission = Color(1.0, 0.0, 0.0)
	red_mat.emission_energy_multiplier = 0.0
	red_lens_mesh.material_override = red_mat
	bar_root.add_child(red_lens_mesh)

	red_beacon_light = OmniLight3D.new()
	red_beacon_light.light_color = Color(1.0, 0.1, 0.1)
	red_beacon_light.light_energy = 0.0
	red_beacon_light.omni_range = 14.0
	red_beacon_light.position = Vector3(-0.25, 0.2, 0.0)
	bar_root.add_child(red_beacon_light)

	# Чароғаки кабуд (Blue Lens)
	blue_lens_mesh = MeshInstance3D.new()
	var blue_box: BoxMesh = BoxMesh.new()
	blue_box.size = Vector3(0.38, 0.14, 0.20)
	blue_lens_mesh.mesh = blue_box
	blue_lens_mesh.position = Vector3(0.25, 0.08, 0.0)
	var blue_mat: StandardMaterial3D = StandardMaterial3D.new()
	blue_mat.albedo_color = Color(0.1, 0.3, 1.0)
	blue_mat.emission_enabled = true
	blue_mat.emission = Color(0.1, 0.3, 1.0)
	blue_mat.emission_energy_multiplier = 0.0
	blue_lens_mesh.material_override = blue_mat
	bar_root.add_child(blue_lens_mesh)

	blue_beacon_light = OmniLight3D.new()
	blue_beacon_light.light_color = Color(0.2, 0.4, 1.0)
	blue_beacon_light.light_energy = 0.0
	blue_beacon_light.omni_range = 14.0
	blue_beacon_light.position = Vector3(0.25, 0.2, 0.0)
	bar_root.add_child(blue_beacon_light)

func _physics_process(delta: float) -> void:
	if global_position.y < -5.0 and not is_controlled:
		# Аз роҳ баромада афтод — ба хати патрули хиёбон бармегардад, гум намешавад
		var lane_x: float = patrol_lane_x if patrol_lane_x != 0.0 else 24.25
		global_position = Vector3(lane_x, 1.0, 70.0 if lane_x > 26.0 else -38.0)
		rotation = Vector3(0.0, PI if lane_x > 26.0 else 0.0, 0.0)
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
	if is_destroyed:
		set_siren(false)
		super._physics_process(delta)
		return
	last_speed = linear_velocity.length()
	night_check_timer -= delta
	if night_check_timer <= 0.0:
		night_check_timer = 1.0
		_update_headlights()
	if not is_controlled:
		_process_police_ai(delta)
	else:
		super._physics_process(delta)

	_update_beacons(delta)

func _process_police_ai(delta: float) -> void:
	if chase_vehicle != null and is_instance_valid(chase_vehicle) and not chase_vehicle.fined_for_red:
		set_siren(true)
		var dist: float = global_position.distance_to(chase_vehicle.global_position)
		var local_t: Vector3 = to_local(chase_vehicle.global_position)
		steering = move_toward(steering, clampf(local_t.x * 0.18, -steering_limit, steering_limit), 3.0 * delta)
		var fdot: float = global_transform.basis.z.dot((chase_vehicle.global_position - global_position).normalized())
		engine_force = engine_power * 1.1 if fdot > -0.2 else -reverse_power * 0.7
		brake = 0.0
		if dist < 9.0:
			# Гирифт: мошин меистад, ҷарима 300 сомонӣ
			chase_vehicle.fined_for_red = true
			chase_vehicle.ran_red_light = false
			chase_vehicle.ai_traffic_enabled = false
			chase_vehicle.engine_force = 0.0
			chase_vehicle.brake = chase_vehicle.brake_power * 2.0
			var lab := Label3D.new()
			lab.text = "ҶАРИМА 300 СОМОНӢ"
			lab.font_size = 96
			lab.modulate = Color(1.0, 0.85, 0.2)
			lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lab.position = Vector3(0.0, 3.2, 0.0)
			chase_vehicle.add_child(lab)
			var caught: VehicleController = chase_vehicle
			get_tree().create_timer(6.0).timeout.connect(func() -> void:
				if is_instance_valid(lab):
					lab.queue_free()
				if is_instance_valid(caught):
					caught.ai_traffic_enabled = true
					caught.is_red_runner = false
					caught.fined_for_red = false
			)
			chase_vehicle = null
			set_siren(false)
		return
	if target_player == null or not is_instance_valid(target_player):
		target_player = get_tree().get_first_node_in_group("player") as PlayerController

	if target_player == null:
		super._physics_process(delta)
		return

	var is_wanted: bool = target_player.wanted_level > 0
	var dist_to_player: float = global_position.distance_to(target_player.global_position)

	if is_wanted and dist_to_player < 260.0:
		set_siren(true)
		# Таъқиби ҷинояткор (Pursuit AI)
		var local_target: Vector3 = to_local(target_player.global_position)
		var target_steer: float = clampf(local_target.x * 0.18, -steering_limit, steering_limit)
		steering = move_toward(steering, target_steer, 3.0 * delta)

		# Пеши мошин +Z аст (на -Z)
		var forward_dot: float = global_transform.basis.z.dot((target_player.global_position - global_position).normalized())
		if forward_dot > -0.2:
			engine_force = engine_power * 1.05
			brake = 0.0
		else:
			# Агар бозигар дар қафо бошад, тормоз ва гардиш мекунем
			engine_force = -reverse_power * 0.7
			brake = 0.0

		# Санҷиши дастгир кардан (Arrest check)
		if dist_to_player < arrest_distance and target_player.current_vehicle == null:
			_attempt_arrest()
	else:
		set_siren(false)
		# Рафтори муқаррарии патрул дар шаҳр
		_process_traffic_ai(delta)

func on_crime_committed(_criminal: Node) -> void:
	set_siren(true)

func _attempt_arrest() -> void:
	if target_player != null and target_player.wanted_level > 0:
		target_player.get_arrested()

func set_siren(active: bool) -> void:
	if siren_active == active:
		return
	siren_active = active
	if siren_audio_player != null:
		if siren_active:
			if not siren_audio_player.playing:
				siren_audio_player.play()
		else:
			siren_audio_player.stop()

func _update_beacons(delta: float) -> void:
	if not siren_active:
		if red_beacon_light != null:
			red_beacon_light.light_energy = 0.0
		if blue_beacon_light != null:
			blue_beacon_light.light_energy = 0.0
		return

	beacon_flash_timer += delta * 6.5
	var phase: bool = int(beacon_flash_timer) % 2 == 0

	if red_beacon_light != null and blue_beacon_light != null:
		red_beacon_light.light_energy = 2.5 if phase else 0.0
		blue_beacon_light.light_energy = 0.0 if phase else 2.5

	if red_lens_mesh != null and red_lens_mesh.material_override is StandardMaterial3D:
		(red_lens_mesh.material_override as StandardMaterial3D).emission_energy_multiplier = 3.0 if phase else 0.2
	if blue_lens_mesh != null and blue_lens_mesh.material_override is StandardMaterial3D:
		(blue_lens_mesh.material_override as StandardMaterial3D).emission_energy_multiplier = 0.2 if phase else 3.0
