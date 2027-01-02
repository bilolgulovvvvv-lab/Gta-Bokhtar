extends VehicleBody3D
class_name VehicleController


@export var engine_power: float = 2200.0
@export var reverse_power: float = 900.0
@export var brake_power: float = 42.0
@export var handbrake_power: float = 80.0
@export var steering_limit: float = 0.42
@export var model_scale: float = 1.0
@export var start_sound_path: String = ""
@export var acceleration_sound_path: String = ""
@export var ai_traffic_enabled: bool = true
@export var traffic_speed_target: float = 16.0

var is_controlled: bool = false
var current_player: PlayerController
var mobile_move_input: Vector2 = Vector2.ZERO
var mobile_run_pressed: bool = false
var mobile_brake_pressed: bool = false
# Дрифт бо ручник (фармони Geniye): ручник + рул + суръат =
# қафо лағжад, дуд ва изи чарх мемонад, идора мешавад
var is_drifting: bool = false
var drift_smoke: Array[GPUParticles3D] = []
var skid_marks: Array[MeshInstance3D] = []
var skid_timer: float = 0.0

var model_resource_path: String = ""
# 10 мошини нави GLB-и Geniye: чарх/рули худи модел ҳаракат мекунад,
# камера аз дарун (салон) бо тугмаи CAM / клавишаи C
var interior_cam: bool = false
var model_wheels: Array[Node3D] = []
var steering_wheel_node: Node3D
var steering_base_basis: Basis = Basis.IDENTITY
var wheel_spin: float = 0.0
var catalog_vehicle_id: String = ""
var for_sale: bool = false # витринаи МОШИНБОЗОР: бе пул савор шудан намешавад
# Дарҳо (фармони Geniye 2027-01-02): то одам бо USE накушояд,
# дар пӯшида мемонад; кушода шуд — баъди чанд сония худ пӯшида мешавад
var doors_open: bool = false
var door_open_amount: float = 0.0
var door_close_timer: float = 0.0
var door_nodes: Array[Node3D] = []
var door_closed_basis: Array[Basis] = []
var door_side: Array[float] = []
var start_sound_player: AudioStreamPlayer3D
var acceleration_sound_player: AudioStreamPlayer3D
var engine_audio: Node
const EngineAudioScript = preload("res://Gameplay/Vehicles/EngineAudio.gd")
var obstacle_raycast: RayCast3D
var stuck_timer: float = 0.0
var radio_system: RadioSystem

# Зарар ва таркиш
@export var max_vehicle_health: float = 100.0
var vehicle_health: float = 100.0
var is_destroyed: bool = false
var last_speed: float = 0.0
var smoke_particles: GPUParticles3D
var fire_particles: GPUParticles3D
var crash_sound_player: AudioStreamPlayer3D
var horn_sound_player: AudioStreamPlayer3D

# Рақам ва чароғҳо
var plate_text: String = ""
var plate_labels: Array[Label3D] = []
var headlights: Array[SpotLight3D] = []
var headlight_lens_mat: StandardMaterial3D
var taillight_mat: StandardMaterial3D
var brake_lights_on: bool = false
var indicator_left_mat: StandardMaterial3D
var indicator_right_mat: StandardMaterial3D
var indicator_timer: float = 0.0
var headlights_manual: bool = false # тугмаи ФАРА дар HUD
var headlights_override: int = -1 # -1 авто (шаб), 0 хомӯш, 1 фурӯзон — ФАРА шаб ҳам хомӯш карда метавонад
var headlights_on: bool = false
var night_check_timer: float = 0.0

# Зеҳни роҳ (AI)
var road_check_timer: float = 0.0
# Ронандаи шаҳрванд (мисли GTA IV): мошин бе ронанда худ ба худ намеронад
var has_npc_driver: bool = false
var npc_driver_model: Node3D
# Андозаи воқеии кузов (барои нишасти ронанда ва ҷудо кардани одамон аз мошин)
var body_size: Vector3 = Vector3(1.8, 1.45, 4.2)
var driver_bailed: bool = false
# Мошинҳои корӣ: "taxi" ё "ambulance"
var job_type: String = ""
var job_lights: Array[OmniLight3D] = []
var job_light_timer: float = 0.0
# Пойга: рақибон аз рӯи нуқтаҳои назоратӣ меронанд
var race_targets: Array[Vector3] = []
var traffic_waypoint: Vector3 = Vector3.ZERO # Нуқтаи навбатии роҳ (waypoint) барои трафик
var traffic_turn_sign: float = 0.0 # Самти гардиш дар чорроҳа: +1 чап, -1 рост, 0 рост
var is_red_runner: bool = false # Ҷинояткор: баъзан аз сурх мегузарад
var ran_red_light: bool = false # Милитсия таъқиб мекунад
var fined_for_red: bool = false
var race_index: int = 0
var race_speed: float = 24.0
var race_stuck_timer: float = 0.0
var race_reverse_timer: float = 0.0
var race_total_stuck: float = 0.0
var race_finished: bool = false
# Бозигарро дар вақти шумориши пойга нигоҳ медорад
var hold_brake: bool = false
var road_steer_target: float = 0.0
var off_road_time: float = 0.0
var follow_gap: float = 999.0 # Фосила то мошини пеш дар ҳамон хат
var patrol_lane_x: float = 0.0 # Патрули милитсия: хати собити хиёбон, гардиши тасодуфӣ не (0 = хомӯш)

func _ready() -> void:
	add_to_group("drivable")
	mass = 900.0
	linear_damp = 0.02
	angular_damp = 0.05
	_create_chassis_collision()
	_create_wheels()
	_create_model()
	_create_audio()
	_create_traffic_sensors()
	_create_damage_effects()
	_create_drift_effects()
	_create_plates()
	_create_headlights()
	vehicle_health = max_vehicle_health
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)
	radio_system = RadioSystem.new()
	radio_system.name = "RadioSystem"
	add_child(radio_system)

func _create_traffic_sensors() -> void:
	obstacle_raycast = RayCast3D.new()
	obstacle_raycast.name = "FrontObstacleRay"
	obstacle_raycast.position = Vector3(0.0, 0.5, 2.2)
	obstacle_raycast.target_position = Vector3(0.0, 0.0, 14.0) # дуртар мебинад: дар суръат ҳам сари вақт тормоз
	obstacle_raycast.enabled = true
	add_child(obstacle_raycast)

func _process(delta: float) -> void:
	_update_doors(delta)
	if model_wheels.is_empty() and steering_wheel_node == null:
		return
	var fwd_speed: float = linear_velocity.dot(global_transform.basis.z)
	wheel_spin += fwd_speed / 0.38 * delta
	for w in model_wheels:
		if not is_instance_valid(w):
			continue
		var front: bool = w.name.begins_with("Wheel_F")
		var base_y: float = PI if w.name.ends_with("R") else 0.0
		w.rotation = Vector3(wheel_spin, base_y + (steering if front else 0.0), 0.0)
	if steering_wheel_node != null and is_instance_valid(steering_wheel_node):
		steering_wheel_node.transform.basis = steering_base_basis * Basis(Vector3(0, 0, 1), steering * 2.2)

func _physics_process(delta: float) -> void:
	night_check_timer -= delta
	if night_check_timer <= 0.0:
		night_check_timer = 1.0
		_update_headlights()
	if is_destroyed:
		engine_force = 0.0
		brake = 10.0
		return
	last_speed = linear_velocity.length()
	_update_brake_lights()
	_update_indicators(delta)
	if not job_lights.is_empty():
		_update_job_lights(delta)
	if not is_controlled:
		if not race_targets.is_empty():
			_process_race_ai(delta)
		elif ai_traffic_enabled and has_npc_driver:
			_process_traffic_ai(delta)
		else:
			engine_force = move_toward(engine_force, 0.0, brake_power * 18.0 * delta)
			brake = move_toward(brake, 0.0, 20.0 * delta)
			steering = move_toward(steering, 0.0, 2.0 * delta)
		return

	var input: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if Input.is_key_pressed(KEY_A):
		input.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		input.x += 1.0
	if Input.is_key_pressed(KEY_W):
		input.y -= 1.0
	if Input.is_key_pressed(KEY_S):
		input.y += 1.0
	if mobile_move_input.length() > 0.1:
		input = mobile_move_input
	input = input.limit_length(1.0)
	if hold_brake:
		engine_force = 0.0
		brake = handbrake_power
		return

	var forward: float = -input.y
	var speed: float = linear_velocity.length()
	var speed_scale: float = clampf(1.0 - (speed / 55.0), 0.25, 1.0)

	if forward > 0.05:
		engine_force = engine_power * forward * (1.15 if mobile_run_pressed else 1.0)
		brake = 0.0
		_play_acceleration_sound()
	elif forward < -0.05:
		engine_force = reverse_power * forward
		brake = 0.0
		_stop_acceleration_sound()
	else:
		engine_force = move_toward(engine_force, 0.0, engine_power * 0.8 * delta)
		brake = 2.0
		_stop_acceleration_sound()

	# Дар VehicleBody3D steering-и мусбат = ба чап; барои ҳамин D (рост) манфӣ аст
	var handbrake: bool = Input.is_key_pressed(KEY_SPACE) or mobile_brake_pressed
	var steering_input: float = -input.x
	var limit_now: float = steering_limit * (1.35 if handbrake else 1.0)
	var scale_now: float = maxf(speed_scale, 0.55) if handbrake else speed_scale
	var target_steering: float = clampf(steering_input * limit_now * scale_now, -limit_now, limit_now)
	steering = move_toward(steering, target_steering, 3.0 * delta)

	# ДРИФТ бо ручник: чархҳои қафо часпишро гум мекунанд, мошин
	# бо паҳлӯ лағжад; рулро сар диҳӣ ё ручникро монӣ — рост мешавад
	is_drifting = handbrake and speed > 7.0 and absf(input.x) > 0.15
	for i in range(get_child_count()):
		var w := get_child(i) as VehicleWheel3D
		if w != null:
			w.wheel_friction_slip = 0.55 if (is_drifting and w.position.z < 0.0) else 2.2
	for smoke in drift_smoke:
		smoke.emitting = is_drifting
	if is_drifting:
		apply_torque(Vector3.UP * -input.x * mass * 2.6)
		brake = 14.0
		if forward > 0.05:
			engine_force = engine_power * forward * 0.55
		skid_timer -= delta
		if skid_timer <= 0.0:
			skid_timer = 0.06
			_leave_skid_marks()
	elif handbrake:
		engine_force = 0.0
		brake = handbrake_power
	else:
		brake = maxf(brake, 0.0)

func set_mobile_move_input(value: Vector2) -> void:
	mobile_move_input = value.limit_length(1.0)

func set_mobile_run_pressed(value: bool) -> void:
	mobile_run_pressed = value

func set_mobile_brake_pressed(value: bool) -> void:
	mobile_brake_pressed = value

func set_mobile_jump_pressed(value: bool) -> void:
	if value and is_controlled:
		exit_vehicle()

func _indicator_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.45, 0.22, 0.02)
	m.roughness = 0.3
	m.emission_enabled = true
	m.emission = Color(1.0, 0.55, 0.05)
	m.emission_energy_multiplier = 0.15
	return m

func _update_indicators(delta: float) -> void:
	if indicator_left_mat == null:
		return
	indicator_timer += delta
	var side: float = 0.0
	if not is_controlled and ai_traffic_enabled and has_npc_driver:
		side = traffic_turn_sign
	elif is_controlled and absf(steering) > 0.22 and linear_velocity.length() > 2.0:
		side = 1.0 if steering > 0.0 else -1.0
	var blink_on: bool = side != 0.0 and fposmod(indicator_timer, 0.9) < 0.45
	indicator_left_mat.emission_energy_multiplier = 2.6 if (blink_on and side > 0.0) else 0.15
	indicator_right_mat.emission_energy_multiplier = 2.6 if (blink_on and side < 0.0) else 0.15

func _red_light_ahead() -> bool:
	var forward: Vector3 = global_transform.basis.z
	forward.y = 0.0
	if forward.length() < 0.01:
		return false
	forward = forward.normalized()
	for node in get_tree().get_nodes_in_group("traffic_lights"):
		var light: Node3D = node as Node3D
		if light == null:
			continue
		var light_state: String = String(light.get("state"))
		if light_state != "red" and light_state != "yellow":
			continue
		var light_forward: Vector3 = light.global_transform.basis.z
		light_forward.y = 0.0
		if light_forward.length() < 0.01 or forward.dot(light_forward.normalized()) > -0.7:
			continue
		var to_light: Vector3 = light.global_position - global_position
		to_light.y = 0.0
		var ahead: float = forward.dot(to_light)
		var side: float = absf(forward.cross(to_light).y)
		# Сурх 10с: пеши хати ист меистад; аллакай ба чорроҳа даромада бошад
		# (ahead хурд) дар мобайн намеистад. Зард 5с: дур бошӣ ист, наздик гузар.
		if ahead > 6.0 and ahead < 30.0 and side < 5.0 and (light_state == "red" or ahead > 14.0):
			if is_red_runner and light_state == "red":
				ran_red_light = true # аз сурх гузашт — милитсия мегирад
				return false
			return true
	return false

# Масофа то наздиктарин монеа дар пеш: мошин, пиёдагард ё бозигар.
# Пиёда дар зебра/роҳ бошад ҳам мебинад ва роҳ медиҳад.
func _hazard_gap() -> float:
	var forward: Vector3 = global_transform.basis.z
	forward.y = 0.0
	if forward.length() < 0.01:
		return 999.0
	forward = forward.normalized()
	var gap: float = 999.0
	for group_name in ["drivable", "pedestrians", "player"]:
		for node in get_tree().get_nodes_in_group(group_name):
			if node == self or not (node is Node3D):
				continue
			var to_obj: Vector3 = (node as Node3D).global_position - global_position
			to_obj.y = 0.0
			var ahead: float = forward.dot(to_obj)
			if ahead < 2.0 or ahead > 30.0:
				continue
			var side: float = absf(forward.cross(to_obj).y)
			var width: float = 2.3 if group_name == "drivable" else 1.7
			if side < width:
				gap = minf(gap, ahead)
	if obstacle_raycast != null and obstacle_raycast.is_colliding():
		var hit: Vector3 = obstacle_raycast.get_collision_point() - global_position
		hit.y = 0.0
		var ray_ahead: float = forward.dot(hit)
		if ray_ahead > 1.0:
			gap = minf(gap, ray_ahead + 2.0)
	return gap

func _process_traffic_ai(delta: float) -> void:
	if sleeping:
		sleeping = false
	var speed: float = linear_velocity.length()
	road_check_timer -= delta
	if road_check_timer <= 0.0:
		road_check_timer = 0.15
		_update_road_steering(speed)
	steering = move_toward(steering, road_steer_target, 1.6 * delta)
	# Суръати хоста: шаҳрӣ, дар гардиш ва берун аз роҳ оҳиста
	var desired: float = traffic_speed_target
	if absf(road_steer_target) > 0.18 or traffic_turn_sign != 0.0:
		desired = minf(desired, 5.0)
	if off_road_time > 0.5:
		desired = minf(desired, 4.0)
	# Фосилаи бехатар: ҳар қадар тез, ҳамон қадар дуртар аз мошини пеш
	var gap: float = _hazard_gap()
	follow_gap = gap
	var safe_gap: float = 7.5 + speed * 0.85
	if gap < safe_gap:
		desired = minf(desired, maxf(0.0, (gap - 6.0) * 0.55))
	if _red_light_ahead():
		desired = 0.0
	# Газ/тормоз нарм ва мутаносиб — ҷаҳиш ва бархӯрд нест
	if desired <= 0.05:
		engine_force = 0.0
		brake = brake_power * 1.7 if speed > 0.4 else brake_power
		stuck_timer += delta
	elif speed < desired - 0.4:
		engine_force = clampf((desired - speed) * 420.0, 350.0, 1250.0)
		brake = 0.0
		stuck_timer = 0.0
	elif speed > desired + 1.2:
		engine_force = 0.0
		brake = clampf((speed - desired) * 9.0, 4.0, brake_power * 1.5)
		stuck_timer = 0.0
	else:
		engine_force = 260.0 # суръатро нигоҳ медорад
		brake = 0.0
		stuck_timer = 0.0

func _update_follow_gap() -> void:
	follow_gap = 999.0
	var forward: Vector3 = global_transform.basis.z
	forward.y = 0.0
	if forward.length() < 0.01:
		return
	forward = forward.normalized()
	for node in get_tree().get_nodes_in_group("drivable"):
		if node == self or not (node is Node3D):
			continue
		var to_car: Vector3 = (node as Node3D).global_position - global_position
		to_car.y = 0.0
		var ahead: float = forward.dot(to_car)
		if ahead < 3.0 or ahead > 24.0:
			continue
		var side: float = absf(forward.cross(to_car).y)
		if side < 2.4 and ahead < follow_gap:
			follow_gap = ahead

func _update_road_steering(speed: float) -> void:
	var world: World3D = get_world_3d()
	var forward: Vector3 = global_transform.basis.z
	forward.y = 0.0
	if forward.length() < 0.01:
		return
	forward = forward.normalized()
	var look: float = 7.0 + speed * 0.6
	var origin: Vector3 = global_position
	# steering-и мусбат = чап (тарафи +25° дар атрофи Y)
	var ahead: bool = WorldUtil.is_road(world, origin + forward * look)
	var left: bool = WorldUtil.is_road(world, origin + forward.rotated(Vector3.UP, 0.45) * look)
	var right: bool = WorldUtil.is_road(world, origin + forward.rotated(Vector3.UP, -0.45) * look)
	var on_road: bool = WorldUtil.is_road(world, origin)
	off_road_time = 0.0 if on_road else off_road_time + 0.15
	if patrol_lane_x != 0.0:
		# Патрул дар хати худ рост меравад: ба тротуар намебарояд, намегардад
		var right_p: Vector3 = Vector3(-forward.z, 0.0, forward.x)
		var rel: float = (patrol_lane_x - origin.x) * right_p.x
		road_steer_target = clampf(-rel * 0.09, -steering_limit * 0.6, steering_limit * 0.6)
		traffic_turn_sign = 0.0
		return
	if ahead:
		if traffic_turn_sign != 0.0 and global_position.distance_to(traffic_waypoint) < 6.0:
			traffic_turn_sign = 0.0
		# Хати худро нигоҳ медорем: канорҳои роҳро меёбем, маркази хати рост — ҳадаф
		var right_vec: Vector3 = Vector3(-forward.z, 0.0, forward.x)
		var probe: Vector3 = origin + forward * look
		var edge_r: float = 0.0
		var edge_l: float = 0.0
		for d in [3.0, 6.0, 9.0]:
			if WorldUtil.is_road(world, probe + right_vec * d):
				edge_r = d
			if WorldUtil.is_road(world, probe - right_vec * d):
				edge_l = -d
		var lane_rel: float = (edge_r + edge_l) * 0.5 + 1.75
		# steering-и мусбат = чап; ҳадаф дар рост бошад, ба рост мегардем
		road_steer_target = clampf(-lane_rel * 0.07, -steering_limit * 0.6, steering_limit * 0.6)
	elif left and not right:
		traffic_turn_sign = 1.0
		road_steer_target = steering_limit
	elif right and not left:
		traffic_turn_sign = -1.0
		road_steer_target = -steering_limit
	elif left and right:
		# Чорроҳа: самтро як бор интихоб мекунем (waypoint), на ҳар 0.15с тасодуфӣ
		if traffic_turn_sign == 0.0 or global_position.distance_to(traffic_waypoint) < 5.0:
			var r: float = randf()
			traffic_turn_sign = 0.0 if r < 0.55 else (1.0 if r < 0.775 else -1.0)
			var turn_dir: Vector3 = forward.rotated(Vector3.UP, traffic_turn_sign * PI * 0.5)
			var lane_right: Vector3 = Vector3(-turn_dir.z, 0.0, turn_dir.x)
			traffic_waypoint = origin + turn_dir * 16.0 + lane_right * 1.75
		road_steer_target = traffic_turn_sign * steering_limit
	else:
		# Роҳ нест: тези ба як тараф мегардем то роҳро ёбем
		var wide_left: bool = WorldUtil.is_road(world, origin + forward.rotated(Vector3.UP, 1.2) * 8.0)
		road_steer_target = steering_limit if wide_left else -steering_limit

# Дарро танҳо одам мекушояд (USE: савор шудан / фуромадан / ронандаро
# берун кашидан). Худ аз худ, дар трафик ва дар витрина кушода намешавад.
func open_doors_by_person() -> void:
	doors_open = true
	door_close_timer = 1.4

func close_doors() -> void:
	doors_open = false
	door_close_timer = 0.0

func _update_doors(delta: float) -> void:
	if doors_open:
		door_close_timer -= delta
		if door_close_timer <= 0.0 or linear_velocity.length() > 2.5:
			close_doors()
	var target: float = 1.0 if doors_open else 0.0
	if absf(door_open_amount - target) < 0.001:
		return
	door_open_amount = move_toward(door_open_amount, target, delta * 2.6)
	for i in range(door_nodes.size()):
		var d := door_nodes[i]
		if is_instance_valid(d):
			d.transform.basis = door_closed_basis[i] * Basis(Vector3.UP, door_side[i] * door_open_amount * 1.15)

func interact(player: PlayerController) -> void:
	if is_destroyed:
		return
	if for_sale and not is_controlled:
		var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
		if hud != null and hud.has_method("show_interaction_hint"):
			hud.call("show_interaction_hint", "Ин мошин фурӯшӣ аст — дар МОШИНБОЗОР харед.")
		return
	if is_controlled:
		if current_player == player:
			exit_vehicle()
	else:
		enter_vehicle(player)

func enter_vehicle(player: PlayerController) -> void:
	if has_npc_driver:
		# Ронандаро аз мошин берун мекашем (carjacking)
		eject_driver(true)
		if player.has_method("_police_nearby") and bool(player.call("_police_nearby", 40.0)):
			player.add_crime_stars(1)
		var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
		if hud != null and hud.has_method("show_interaction_hint"):
			hud.call("show_interaction_hint", "Ронандаро берун кашидед ва мошинро гирифтед!")
	race_targets.clear()
	open_doors_by_person() # одам бо USE дарро кушод, баъд пӯшида мешавад
	set_meta("player_used", true)
	current_player = player
	is_controlled = true
	ai_traffic_enabled = false
	player.current_vehicle = self
	player.camera_yaw = 0.0
	player.velocity = Vector3.ZERO
	player.visible = false
	player.set_collision_layer_value(1, false)
	player.set_collision_mask_value(1, false)
	if start_sound_player != null and not start_sound_player.playing:
		start_sound_player.play()
	if radio_system != null:
		radio_system.start_radio()

	var camera_pivot: Node3D = player.camera_pivot
	if camera_pivot != null:
		var pivot_transform: Transform3D = camera_pivot.global_transform
		camera_pivot.reparent(self)
		camera_pivot.global_transform = pivot_transform
		camera_pivot.position = Vector3(0.0, 1.9, 0.0)

func toggle_interior_cam() -> void:
	if is_controlled:
		interior_cam = not interior_cam

func exit_vehicle() -> void:
	if not is_controlled or not is_instance_valid(current_player):
		return
	interior_cam = false
	open_doors_by_person() # одам фуромад — дар кушода, баъд пӯшида мешавад

	_stop_acceleration_sound()
	if radio_system != null:
		radio_system.stop_radio()

	var player: PlayerController = current_player
	var camera_pivot: Node3D = player.camera_pivot
	if camera_pivot != null:
		camera_pivot.reparent(player)
		camera_pivot.position = Vector3(0.0, 1.7, 0.0)
	# Самти камераро баъд аз фуромадан ҳамон тавр нигоҳ медорем
	player.camera_yaw = rotation.y + PI + player.camera_yaw

	var exit_basis: Basis = global_transform.basis
	var exit_position: Vector3 = global_position + exit_basis.x * 2.2 + Vector3(0.0, 1.0, 0.0)
	player.global_position = exit_position
	player.velocity = Vector3.ZERO
	player.visible = true
	player.set_collision_layer_value(1, true)
	player.set_collision_mask_value(1, true)
	player.current_vehicle = null
	current_player = null
	is_controlled = false
	ai_traffic_enabled = true
	engine_force = 0.0
	brake = 5.0

func cycle_radio() -> void:
	if radio_system != null and is_controlled:
		radio_system.next_station()

func _unhandled_input(event: InputEvent) -> void:
	if not is_controlled:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			cycle_radio()
		elif event.keycode == KEY_H:
			honk()
		elif event.keycode == KEY_C:
			toggle_interior_cam()

func _create_chassis_collision() -> void:
	for child in get_children():
		if child is CollisionShape3D:
			return

	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.name = "ChassisCollision"
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(1.9, 0.55, 4.2)
	collision.shape = shape
	collision.position = Vector3(0.0, 0.62, 0.0)
	add_child(collision)

func _create_wheels() -> void:
	var wheel_positions: Array[Vector3] = [
		Vector3(-0.80, 0.40, 1.32),
		Vector3(0.80, 0.40, 1.32),
		Vector3(-0.80, 0.40, -1.32),
		Vector3(0.80, 0.40, -1.32),
	]

	for i in range(wheel_positions.size()):
		var wheel: VehicleWheel3D = VehicleWheel3D.new()
		wheel.name = "Wheel%d" % i
		wheel.position = wheel_positions[i]
		wheel.wheel_radius = 0.38
		wheel.wheel_rest_length = 0.22
		wheel.suspension_stiffness = 45.0
		wheel.suspension_travel = 0.22
		wheel.damping_compression = 0.45
		wheel.damping_relaxation = 0.56
		wheel.wheel_friction_slip = 2.2
		wheel.use_as_traction = i >= 2
		wheel.use_as_steering = i < 2
		add_child(wheel)

		var wheel_mesh: MeshInstance3D = MeshInstance3D.new()
		wheel_mesh.name = "Mesh"
		var wheel_cylinder: CylinderMesh = CylinderMesh.new()
		wheel_cylinder.top_radius = 0.34
		wheel_cylinder.bottom_radius = 0.34
		wheel_cylinder.height = 0.22
		wheel_cylinder.radial_segments = 24
		wheel_mesh.mesh = wheel_cylinder
		wheel_mesh.rotation_degrees.z = 90.0
		wheel_mesh.material_override = _standard_material(Color(0.03, 0.03, 0.035), 0.9, 0.0)
		wheel.add_child(wheel_mesh)
		# Диски нуқрагӣ бо спитсаҳо
		var rim: MeshInstance3D = MeshInstance3D.new()
		var rim_cylinder: CylinderMesh = CylinderMesh.new()
		rim_cylinder.top_radius = 0.20
		rim_cylinder.bottom_radius = 0.20
		rim_cylinder.height = 0.23
		rim_cylinder.radial_segments = 20
		rim.mesh = rim_cylinder
		rim.rotation_degrees.z = 90.0
		rim.material_override = _standard_material(Color(0.75, 0.77, 0.80), 0.25, 0.9)
		wheel.add_child(rim)
		for k in range(5):
			var spoke: MeshInstance3D = MeshInstance3D.new()
			var spoke_mesh: BoxMesh = BoxMesh.new()
			spoke_mesh.size = Vector3(0.24, 0.34, 0.06)
			spoke.mesh = spoke_mesh
			spoke.rotation.x = TAU * float(k) / 5.0
			spoke.material_override = _standard_material(Color(0.15, 0.15, 0.17), 0.4, 0.6)
			wheel.add_child(spoke)

func _create_drift_effects() -> void:
	# Дуди чархҳои қафо ҳангоми дрифт бо ручник
	for sx in [-0.80, 0.80]:
		var smoke := GPUParticles3D.new()
		smoke.name = "DriftSmoke"
		smoke.amount = 28
		smoke.lifetime = 0.75
		smoke.local_coords = false
		smoke.emitting = false
		smoke.position = Vector3(sx, 0.25, -1.32)
		smoke.visibility_range_end = 220.0
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0.0, 1.0, -1.0)
		pm.spread = 28.0
		pm.initial_velocity_min = 1.5
		pm.initial_velocity_max = 3.5
		pm.gravity = Vector3(0.0, 1.2, 0.0)
		pm.scale_min = 0.6
		pm.scale_max = 1.4
		smoke.process_material = pm
		var puff := SphereMesh.new()
		puff.radius = 0.22
		puff.height = 0.44
		puff.radial_segments = 8
		puff.rings = 4
		var puff_mat := StandardMaterial3D.new()
		puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		puff_mat.albedo_color = Color(0.85, 0.85, 0.88, 0.35)
		puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		puff.material = puff_mat
		smoke.draw_pass_1 = puff
		add_child(smoke)
		drift_smoke.append(smoke)

func _leave_skid_marks() -> void:
	# Изи сиёҳи чарх дар асфалт (то 160-то, кӯҳна нест мешавад)
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	var vel: Vector3 = linear_velocity
	vel.y = 0.0
	if vel.length() < 1.0:
		return
	var rot_y: float = atan2(vel.x, vel.z)
	for sx in [-0.80, 0.80]:
		var mark := MeshInstance3D.new()
		mark.name = "SkidMark"
		var mm := BoxMesh.new()
		mm.size = Vector3(0.28, 0.02, 1.3)
		mark.mesh = mm
		mark.material_override = _standard_material(Color(0.05, 0.05, 0.06), 0.95, 0.0)
		mark.global_transform = Transform3D(Basis(Vector3.UP, rot_y),
			to_global(Vector3(sx, 0.0, -1.32)) + Vector3(0.0, 0.15, 0.0))
		mark.visibility_range_end = 220.0
		parent_node.add_child(mark)
		skid_marks.append(mark)
	while skid_marks.size() > 160:
		var old_mark: MeshInstance3D = skid_marks.pop_front()
		if is_instance_valid(old_mark):
			old_mark.queue_free()


func _create_model() -> void:
	var model: Node3D = Node3D.new()
	model.name = "VehicleModel"
	model.scale = Vector3.ONE * model_scale
	add_child(model)

	# Gullwing: дарҳояш дар худи GLB кушода сохта шудаанд ва ҷудо
	# ҳаракат намекунанд — то GLB-и дари пӯшида наояд, дар шаҳр
	# бо дари кушода пайдо намешавад (save-и кӯҳна ҳам).
	if model_resource_path.contains("gullwing"):
		model_resource_path = "res://Gameplay/Vehicles/gt-race-car.glb"
	if not model_resource_path.is_empty() and ResourceLoader.exists(model_resource_path):
		var resource: Resource = load(model_resource_path)
		if resource is PackedScene:
			var loaded: Node = (resource as PackedScene).instantiate()
			loaded.name = "LoadedModel"
			_sanitize_loaded_meshes(loaded)
			model.add_child(loaded)
			if loaded is Node3D:
				_normalize_model(model, loaded as Node3D)
				_collect_door_nodes(loaded as Node3D)
		return

	var body: MeshInstance3D = MeshInstance3D.new()
	body.name = "Body"
	var body_mesh: BoxMesh = BoxMesh.new()
	body_mesh.size = Vector3(1.82, 0.5, 3.9)
	body.mesh = body_mesh
	body.position.y = 0.72
	body.material_override = _standard_material(Color(0.50, 0.10, 0.08), 0.22, 0.35)
	model.add_child(body)

	var cabin: MeshInstance3D = MeshInstance3D.new()
	cabin.name = "Cabin"
	var cabin_mesh: BoxMesh = BoxMesh.new()
	cabin_mesh.size = Vector3(1.55, 0.55, 1.7)
	cabin.mesh = cabin_mesh
	cabin.position = Vector3(0.0, 1.12, -0.25)
	cabin.material_override = _standard_material(Color(0.08, 0.12, 0.16), 0.12, 0.55)
	model.add_child(cabin)

# Ҳар моделро ба андозаи мошини ҳақиқӣ (дарозӣ 4.2 м) меорем:
# моделҳои гуногун миқёси гуногун доранд (Supra хурд, McLaren калон).
func _normalize_model(model: Node3D, loaded: Node3D) -> void:
	var bounds: AABB = AABB()
	var has_bounds: bool = false
	var inverse: Transform3D = model.global_transform.affine_inverse()
	for child in loaded.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance: MeshInstance3D = child as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		var rel: Transform3D = inverse * mesh_instance.global_transform
		var local_bounds: AABB = rel * mesh_instance.mesh.get_aabb()
		bounds = local_bounds if not has_bounds else bounds.merge(local_bounds)
		has_bounds = true
	if not has_bounds:
		return
	var length: float = maxf(bounds.size.x, bounds.size.z)
	if length <= 0.001:
		return
	var target_len: float = 4.2
	if model_resource_path.contains("Military10/"):
		# Андозаи ҳақиқӣ: автобус 10.5, поезд 13, танк 8/6, ракета 9, самолёт 14
		if model_resource_path.contains("bus.glb"): target_len = 10.5
		elif model_resource_path.contains("train.glb"): target_len = 13.0
		elif model_resource_path.contains("tank_heavy"): target_len = 8.0
		elif model_resource_path.contains("tank_light"): target_len = 6.0
		elif model_resource_path.contains("rocket"): target_len = 9.0
		elif model_resource_path.contains("fighter"): target_len = 14.0
		mass = 5200.0 if target_len > 9.0 else 4200.0
	elif model_resource_path.contains("New7/"):
		# Canard fighter 15, business jet 14, вертолёт 12 м
		if model_resource_path.contains("canard"): target_len = 15.0
		elif model_resource_path.contains("business_jet"): target_len = 14.0
		elif model_resource_path.contains("helicopter"): target_len = 12.0
		mass = 4200.0
	elif model_resource_path.contains("Cars10/"):
		# Дарозии реалии ҳар намуд (лимузин дароз, хэтчбек кӯтоҳ)
		if model_resource_path.contains("limousine"):
			target_len = 5.6
		elif model_resource_path.contains("luxury_suv") or model_resource_path.contains("off_roader") or model_resource_path.contains("executive"):
			target_len = 4.9
		elif model_resource_path.contains("hot_hatchback"):
			target_len = 4.1
		else:
			target_len = 4.6
	var factor: float = clampf(target_len / length, 0.01, 200.0)
	body_size = Vector3(minf(bounds.size.x, bounds.size.z) * factor, bounds.size.y * factor, target_len)
	var center: Vector3 = bounds.get_center()
	var target_center: Vector3 = Vector3(0.0, 0.05 + bounds.size.y * factor * 0.5, 0.0)
	var origin: Vector3 = loaded.position
	loaded.scale = loaded.scale * factor
	loaded.position = target_center - (center - origin) * factor
	if model_resource_path.contains("Military10/") or model_resource_path.contains("New7/"):
		# Коллизия/чарх ба андозаи калон, чархи процедуралӣ пинҳон (дубора не)
		var col := get_node_or_null("ChassisCollision") as CollisionShape3D
		if col != null and col.shape is BoxShape3D:
			(col.shape as BoxShape3D).size = Vector3(2.5, 1.4, target_len * 0.92)
			col.position.y = 1.1
		var wi := 0
		for child in get_children():
			if child is VehicleWheel3D:
				var w := child as VehicleWheel3D
				w.position = Vector3(signf(w.position.x) * 1.05, 0.55, signf(w.position.z) * target_len * 0.34)
				w.wheel_radius = 0.55
				for sub in w.get_children():
					if sub is MeshInstance3D:
						(sub as MeshInstance3D).visible = false
				wi += 1
		for node in loaded.find_children("*", "MeshInstance3D", true, false):
			var mi := node as MeshInstance3D
			mi.visibility_range_end = 420.0
			# Mesh-и Collision-и GLB (сабзи шаффоф) пинҳон — безеб мекунад
			if mi.name.to_lower().contains("collision"):
				mi.visible = false
			elif mi.mesh != null:
				for si in range(mi.mesh.get_surface_count()):
					var m: Material = mi.mesh.surface_get_material(si)
					if m != null and m.resource_name == "Collision":
						mi.visible = false
		print("MILITARY10 model=", model_resource_path, " len=", target_len)
	if model_resource_path.contains("Cars10/"):
		# Чарх/рули худи GLB мемонад ва ҳаракат мекунад; чархи
		# процедуралӣ пинҳон — дубора намешавад, чарх сиёҳ аст
		for node in loaded.find_children("*", "Node3D", true, false):
			var n3 := node as Node3D
			if n3.name.begins_with("Wheel_"):
				model_wheels.append(n3)
			elif n3.name.begins_with("Steering") and n3 is MeshInstance3D:
				steering_wheel_node = n3
				steering_base_basis = n3.transform.basis
			if n3 is MeshInstance3D:
				(n3 as MeshInstance3D).visibility_range_end = 320.0
		for child in get_children():
			if child is VehicleWheel3D:
				for sub_node in child.get_children():
					if sub_node is MeshInstance3D:
						(sub_node as MeshInstance3D).visible = false
		print("CARS10 model=", model_resource_path, " wheels=", model_wheels.size(), " steering=", steering_wheel_node != null)

# Дарҳои ҷудои модел (агар GLB дошта бошад): ҳолати пӯшида сабт
# мешавад ва дар аввал пӯшида мемонад.
func _collect_door_nodes(loaded: Node3D) -> void:
	door_nodes.clear()
	door_closed_basis.clear()
	door_side.clear()
	for node in loaded.find_children("*", "Node3D", true, false):
		var n3 := node as Node3D
		if n3.name.to_lower().contains("door"):
			door_nodes.append(n3)
			door_closed_basis.append(n3.transform.basis)
			door_side.append(1.0 if to_local(n3.global_position).x >= 0.0 else -1.0)
	doors_open = false
	door_open_amount = 0.0

func _standard_material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material

func _sanitize_loaded_meshes(node: Node) -> void:
	# Ранги тана: агар модел хокистарӣ бошад, ранги зинда медиҳем
	var paints: Array[Color] = [Color(0.65, 0.05, 0.05), Color(0.05, 0.20, 0.65),
		Color(0.90, 0.90, 0.92), Color(0.05, 0.05, 0.07), Color(0.85, 0.60, 0.05),
		Color(0.05, 0.45, 0.25)]
	var paint: Color = paints[abs(hash(model_resource_path)) % paints.size()]
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance: MeshInstance3D = child as MeshInstance3D
		# Чархи худи моделро пинҳон мекунем: чархи сиёҳи мо мемонад, дубора намешавад
		var lower_name: String = mesh_instance.name.to_lower() if mesh_instance != null else ""
		if model_resource_path.contains("Cars10/") or model_resource_path.contains("Military10/"):
			continue # ранги аслӣ GLB мемонад (копӣ, аз нав ранг не)
		if lower_name.contains("wheel") or lower_name.contains("tyre") or lower_name.contains("tire"):
			mesh_instance.visible = false
			continue
		if mesh_instance != null and mesh_instance.mesh != null:
			for s in range(mesh_instance.mesh.get_surface_count()):
				var mat: Material = mesh_instance.mesh.surface_get_material(s)
				if mat is BaseMaterial3D:
					var base := mat as BaseMaterial3D
					var c: Color = base.albedo_color
					var sat: float = maxf(c.r, maxf(c.g, c.b)) - minf(c.r, minf(c.g, c.b))
					var mat_name: String = base.resource_name.to_lower()
					if sat < 0.12 and c.r > 0.30 and not mat_name.contains("wheel") and not mat_name.contains("tire") and not mat_name.contains("tyre") and not mat_name.contains("rim") and not mat_name.contains("glass") and not mat_name.contains("chrome"):
						var copy := base.duplicate() as BaseMaterial3D
						copy.albedo_color = paint
						copy.metallic = 0.6
						copy.roughness = 0.3
						mesh_instance.set_surface_override_material(s, copy)
		if mesh_instance != null and mesh_instance.mesh == null:
			var fallback_mesh: BoxMesh = BoxMesh.new()
			fallback_mesh.size = Vector3(1.5, 0.5, 3.5)
			mesh_instance.mesh = fallback_mesh

func _create_audio() -> void:
	start_sound_player = _create_audio_player("StartSound", start_sound_path)
	# Ба ҷои як mp3-и умумӣ ҳар мошин садои муҳаррики худро дорад
	engine_audio = EngineAudioScript.new()
	engine_audio.setup(self)
	add_child(engine_audio)

func _create_audio_player(player_name: String, resource_path: String) -> AudioStreamPlayer3D:
	if resource_path.is_empty() or not ResourceLoader.exists(resource_path):
		return null

	var audio_player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	audio_player.name = player_name
	audio_player.stream = load(resource_path)
	audio_player.volume_db = -4.0
	audio_player.max_distance = 30.0
	audio_player.unit_size = 3.0
	add_child(audio_player)
	return audio_player

func _play_acceleration_sound() -> void:
	if acceleration_sound_player != null and not acceleration_sound_player.playing:
		acceleration_sound_player.stream_paused = false
		acceleration_sound_player.play()

func _stop_acceleration_sound() -> void:
	if acceleration_sound_player != null and acceleration_sound_player.playing:
		acceleration_sound_player.stop()

# ---------- Зарар, дуд ва таркиш ----------
func take_damage(amount: float) -> void:
	if is_destroyed:
		return
	vehicle_health = maxf(vehicle_health - amount, 0.0)
	# Ронандаи шаҳрванд аз мошини вайрон метарсад ва мегурезад
	if has_npc_driver and not is_controlled and race_targets.is_empty() and vehicle_health < max_vehicle_health * 0.45:
		eject_driver(true)
		ai_traffic_enabled = false
	if smoke_particles != null:
		smoke_particles.emitting = vehicle_health < max_vehicle_health * 0.45
	if fire_particles != null:
		fire_particles.emitting = vehicle_health < max_vehicle_health * 0.2
	if vehicle_health <= 0.0:
		explode()

func _on_body_entered(body: Node) -> void:
	if is_destroyed:
		return
	var impact_speed: float = maxf(last_speed, linear_velocity.length())
	if body is VehicleController or body is StaticBody3D:
		var speed_drop: float = last_speed - linear_velocity.length()
		if speed_drop > 4.0:
			take_damage(speed_drop * 2.2)
			if crash_sound_player != null and not crash_sound_player.playing:
				crash_sound_player.play()
		if body is VehicleController and speed_drop > 4.0:
			(body as VehicleController).take_damage(speed_drop * 1.5)
	elif body.has_method("take_damage") and impact_speed > 6.0 and not (body is PlayerController and body == current_player):
		# Бозигар каме бештар тоб меорад, то бозӣ хеле сахт набошад
		var factor: float = 2.0 if body is PlayerController else 6.0
		body.call("take_damage", impact_speed * factor)
		if is_controlled and is_instance_valid(current_player) and (body is Pedestrian or (body is Enemy and (body as Enemy).is_police)):
			current_player.add_crime_stars(1)

func explode() -> void:
	if is_destroyed:
		return
	is_destroyed = true
	ai_traffic_enabled = false
	race_targets.clear()
	if has_npc_driver:
		# Ронанда дар таркиш намемонад, ӯ мегурезад
		eject_driver(true)
	var player_inside: PlayerController = current_player if is_controlled else null
	if player_inside != null:
		exit_vehicle()
		player_inside.take_damage(1000.0)
	if radio_system != null:
		radio_system.stop_radio()
	_stop_acceleration_sound()
	# Мошини сӯхта
	var burnt: StandardMaterial3D = _standard_material(Color(0.05, 0.05, 0.05), 1.0, 0.0)
	for node in find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = burnt
	for light in headlights:
		light.visible = false
	if fire_particles != null:
		fire_particles.emitting = true
	if smoke_particles != null:
		smoke_particles.emitting = true
	# Дурахши таркиш
	var flash: OmniLight3D = OmniLight3D.new()
	flash.light_color = Color(1.0, 0.6, 0.2)
	flash.light_energy = 12.0
	flash.omni_range = 18.0
	flash.position = Vector3(0.0, 1.5, 0.0)
	add_child(flash)
	var tween: Tween = create_tween()
	tween.tween_property(flash, "light_energy", 0.0, 0.8)
	tween.tween_callback(flash.queue_free)
	if crash_sound_player != null:
		crash_sound_player.volume_db = 6.0
		crash_sound_player.play()
	apply_central_impulse(Vector3(randf_range(-1.0, 1.0), 6.0, randf_range(-1.0, 1.0)) * mass)
	# Зарар ба атроф
	for node in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("pedestrians") + get_tree().get_nodes_in_group("enemies") + get_tree().get_nodes_in_group("drivable"):
		if node == self or not (node is Node3D) or node == player_inside:
			continue
		var dist: float = global_position.distance_to((node as Node3D).global_position)
		if dist < 7.0 and node.has_method("take_damage"):
			var falloff: float = 1.0 - dist / 7.0
			if node is VehicleController:
				(node as VehicleController).take_damage(60.0 * falloff)
			elif node is PlayerController:
				if (node as PlayerController).current_vehicle == null:
					node.call("take_damage", 90.0 * falloff)
			else:
				node.call("take_damage", 200.0 * falloff)
	var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
	if hud != null and hud.has_method("show_radio_banner") and player_inside == null and _is_near_player(40.0):
		hud.call("show_radio_banner", " ТАРКИШ!", "Мошин таркид")
	# Баъд аз 25 сония мошини сӯхта нест мешавад
	get_tree().create_timer(25.0).timeout.connect(func() -> void:
		if is_instance_valid(self):
			queue_free()
	)

func _is_near_player(radius: float) -> bool:
	var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	return player != null and player.global_position.distance_to(global_position) < radius

func repair() -> void:
	vehicle_health = max_vehicle_health
	if smoke_particles != null:
		smoke_particles.emitting = false
	if fire_particles != null:
		fire_particles.emitting = false

func _make_particles(color: Color, amount: int, lifetime: float, velocity_y: float, size: float) -> GPUParticles3D:
	var particles: GPUParticles3D = GPUParticles3D.new()
	particles.amount = amount
	particles.lifetime = lifetime
	particles.emitting = false
	particles.position = Vector3(0.0, 1.0, 1.4)
	var material: ParticleProcessMaterial = ParticleProcessMaterial.new()
	material.direction = Vector3(0.0, 1.0, 0.0)
	material.spread = 18.0
	material.initial_velocity_min = velocity_y * 0.6
	material.initial_velocity_max = velocity_y
	material.gravity = Vector3(0.0, 0.6, 0.0)
	material.scale_min = size * 0.6
	material.scale_max = size
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	material.emission_sphere_radius = 0.4
	particles.process_material = material
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.6, 0.6)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	if color.r > 0.8:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 3.0
	quad.material = mat
	particles.draw_pass_1 = quad
	add_child(particles)
	return particles

func _create_damage_effects() -> void:
	smoke_particles = _make_particles(Color(0.25, 0.25, 0.25, 0.55), 24, 2.2, 2.5, 1.6)
	fire_particles = _make_particles(Color(1.0, 0.45, 0.1, 0.85), 32, 0.7, 3.5, 1.0)
	crash_sound_player = _create_audio_player("CrashSound", "res://Audio/Vehicles/car-crash.wav")
	horn_sound_player = _create_audio_player("HornSound", "res://Audio/Vehicles/car-horn.wav")

func honk() -> void:
	if horn_sound_player != null and not horn_sound_player.playing:
		horn_sound_player.play()

# ---------- Рақами мошин (Тоҷикистон) ----------
func _create_plates() -> void:
	if plate_text.is_empty():
		plate_text = WorldUtil.random_tajik_plate()
	for side in [1.0, -1.0]:
		var plate_root: Node3D = Node3D.new()
		plate_root.name = "PlateFront" if side > 0.0 else "PlateRear"
		plate_root.position = Vector3(0.0, 0.48, 2.13 * side)
		if side < 0.0:
			plate_root.rotation.y = PI
		add_child(plate_root)

		var board: MeshInstance3D = MeshInstance3D.new()
		var quad: QuadMesh = QuadMesh.new()
		quad.size = Vector2(0.52, 0.12)
		board.mesh = quad
		board.material_override = _standard_material(Color(0.97, 0.97, 0.97), 0.6, 0.0)
		plate_root.add_child(board)

		var flag: MeshInstance3D = MeshInstance3D.new()
		var flag_quad: QuadMesh = QuadMesh.new()
		flag_quad.size = Vector2(0.05, 0.035)
		flag.mesh = flag_quad
		flag.position = Vector3(-0.225, 0.02, 0.002)
		flag.material_override = _flag_material()
		plate_root.add_child(flag)

		var tj: Label3D = Label3D.new()
		tj.text = "TJ"
		tj.font_size = 22
		tj.pixel_size = 0.001
		tj.modulate = Color(0.05, 0.1, 0.5)
		tj.outline_size = 0
		tj.position = Vector3(-0.225, -0.03, 0.003)
		plate_root.add_child(tj)

		var label: Label3D = Label3D.new()
		label.text = plate_text
		label.font_size = 64
		label.pixel_size = 0.0012
		label.modulate = Color(0.02, 0.02, 0.02)
		label.outline_size = 0
		label.position = Vector3(0.025, 0.0, 0.003)
		plate_root.add_child(label)
		plate_labels.append(label)

func _flag_material() -> StandardMaterial3D:
	# Байрақи Тоҷикистон: сурх / сафед / сабз
	var image: Image = Image.create(1, 7, false, Image.FORMAT_RGB8)
	var colors: Array[Color] = [Color("#CC0000"), Color("#CC0000"), Color.WHITE, Color.WHITE, Color.WHITE, Color("#006600"), Color("#006600")]
	for y in range(7):
		image.set_pixel(0, y, colors[y])
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(image)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return mat

func set_plate(text: String) -> void:
	plate_text = WorldUtil.format_tajik_plate(text)
	for label in plate_labels:
		label.text = plate_text

# ---------- Фараҳо ва чароғҳои ақиб ----------
# Линзаи дидашаванда + нур шабона; ақиб сурх, ҳангоми тормоз равшантар.
func _lens(pos: Vector3, mat: StandardMaterial3D, lens_name: String) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = lens_name
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 0.105
	sphere.height = 0.21
	sphere.radial_segments = 12
	sphere.rings = 6
	mi.mesh = sphere
	mi.scale = Vector3(1.35, 0.6, 0.35)
	mi.position = pos
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _create_headlights() -> void:
	headlight_lens_mat = StandardMaterial3D.new()
	headlight_lens_mat.albedo_color = Color(0.92, 0.96, 1.0)
	headlight_lens_mat.metallic = 0.4
	headlight_lens_mat.roughness = 0.15
	headlight_lens_mat.emission_enabled = true
	headlight_lens_mat.emission = Color(1.0, 0.95, 0.82)
	headlight_lens_mat.emission_energy_multiplier = 0.25
	taillight_mat = StandardMaterial3D.new()
	taillight_mat.albedo_color = Color(0.55, 0.03, 0.03)
	taillight_mat.roughness = 0.25
	taillight_mat.emission_enabled = true
	taillight_mat.emission = Color(1.0, 0.05, 0.04)
	taillight_mat.emission_energy_multiplier = 0.7
	indicator_left_mat = _indicator_material()
	indicator_right_mat = _indicator_material()
	# Ҷойи фар аз андозаи воқеии ҳамин мошин: пеш +Z, ақиб -Z.
	# Мошини хурд, SUV, автобус, танк — ҳар кадом фараш дар ҷойи худ.
	var half_len: float = body_size.z * 0.5
	var lamp_x: float = clampf(body_size.x * 0.36, 0.42, 1.05)
	var lamp_y: float = clampf(body_size.y * 0.46, 0.55, 1.15)
	var tail_y: float = clampf(body_size.y * 0.50, 0.58, 1.25)
	for x in [-lamp_x, lamp_x]:
		_lens(Vector3(x, lamp_y, half_len + 0.02), headlight_lens_mat, "HeadlightLens")
		_lens(Vector3(x, tail_y, -half_len - 0.02), taillight_mat, "TaillightLens")
		var light: SpotLight3D = SpotLight3D.new()
		light.name = "HeadlightBeam"
		light.position = Vector3(x, lamp_y, half_len + 0.06)
		light.rotation.y = PI # SpotLight ба -Z нур мепартояд; мошин ба +Z меравад
		light.rotation.x = deg_to_rad(-6.0) # нур каме поён, ба роҳ
		light.spot_range = 34.0
		light.spot_angle = 38.0
		light.spot_attenuation = 1.15
		light.light_energy = 9.0
		light.light_color = Color(1.0, 0.95, 0.85)
		light.shadow_enabled = false
		light.visible = false
		add_child(light)
		headlights.append(light)
	# Поворотникҳо: пеш ва қафо, дар канори кузов
	var ind_x: float = clampf(body_size.x * 0.5 - 0.09, 0.55, 1.25)
	for z in [half_len + 0.03, -half_len - 0.03]:
		_lens(Vector3(ind_x, lamp_y + 0.02, z), indicator_left_mat, "IndicatorLeft")
		_lens(Vector3(-ind_x, lamp_y + 0.02, z), indicator_right_mat, "IndicatorRight")

func _is_dark() -> bool:
	var cycle: Node = get_tree().get_first_node_in_group("day_night")
	if cycle == null:
		return false
	if bool(cycle.get("is_night")):
		return true
	var hour: float = float(cycle.get("current_hour"))
	return hour >= 18.0 or hour < 7.0 # шом/саҳар ҳам фар авто фурӯзон

func _update_headlights() -> void:
	var dark: bool = _is_dark()
	# Танҳо мошини рондашаванда: трафик/полис/бозигар. Истода ва витрина хомӯш.
	var driven: bool = is_controlled or has_npc_driver or not race_targets.is_empty() or patrol_lane_x != 0.0
	var on: bool = false
	if not is_destroyed and not for_sale:
		if headlights_override >= 0:
			on = headlights_override == 1
		else:
			on = dark and driven
	headlights_on = on
	# Нур танҳо назди камера (телефон сабук); линза ҳама ҷо дурахшад
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	var near_cam: bool = cam == null or global_position.distance_to(cam.global_position) < 95.0
	for light in headlights:
		light.visible = on and near_cam
	if headlight_lens_mat != null:
		headlight_lens_mat.emission_energy_multiplier = 2.6 if on else 0.25
	if taillight_mat != null and not brake_lights_on:
		taillight_mat.emission_energy_multiplier = 1.3 if (on or (dark and driven)) and not is_destroyed else 0.7

func _update_brake_lights() -> void:
	var on: bool = brake > 1.0 and not is_destroyed
	if on == brake_lights_on:
		return
	brake_lights_on = on
	if on:
		if taillight_mat != null:
			taillight_mat.emission_energy_multiplier = 2.6
	else:
		_update_headlights() # ба ҳолати шаб/рӯз бармегардад, на собит 0.7


# ---------- Ронандаи шаҳрванд ----------
func set_npc_driver(enabled: bool) -> void:
	has_npc_driver = enabled
	if enabled:
		sleeping = false
	if enabled and npc_driver_model == null:
		var jackets: Array[Color] = [Color(0.85, 0.25, 0.2), Color(0.2, 0.55, 0.35), Color(0.25, 0.4, 0.7), Color(0.88, 0.88, 0.9), Color(0.4, 0.3, 0.5)]
		npc_driver_model = HumanoidModel.create_humanoid(false, jackets[randi() % jackets.size()], Color(0.12, 0.15, 0.22), Color(0.82, 0.62, 0.48), Color(0.08, 0.06, 0.05), false)
		npc_driver_model.name = "NpcDriver"
		var anim: AnimationPlayer = npc_driver_model.get_node_or_null("AnimationPlayer") as AnimationPlayer
		if anim != null:
			anim.stop()
		# Нишастааст: пойҳо дар дохили мошин пинҳонанд
		for leg in ["Pelvis/LeftHip", "Pelvis/RightHip"]:
			var node: Node3D = npc_driver_model.get_node_or_null(leg) as Node3D
			if node != null:
				node.visible = false
		# Ронанда нишаста дар дохил: сари ӯ аз бом ҳеҷ гоҳ намебарояд.
		# Баландӣ аз андозаи воқеии ҳамин мошин гирифта мешавад.
		# ҚОИДАИ САХТ: сар ҳеҷ вақт аз бом набарояд. Баландӣ аз
		# AABB-и воқеии ҳамин мошин; бом паст бошад — ронанда
		# хурдтар/пасттар, боз ҳам нағунҷад — пинҳон (сар нест).
		var roof_y: float = maxf(body_size.y, 0.55)
		var head_top: float = roof_y - 0.22
		var driver_scale: float = clampf(head_top / 1.75, 0.42, 0.84)
		npc_driver_model.visible = head_top > 0.72
		npc_driver_model.scale = Vector3.ONE * driver_scale
		# Пеши мошин +Z, ронанда дар тарафи чап (+X), дар ҷойи нишаст
		npc_driver_model.position = Vector3(0.38, head_top - 1.75 * driver_scale, -0.25)
		npc_driver_model.rotation.y = PI
		add_child(npc_driver_model)
	elif not enabled and npc_driver_model != null:
		npc_driver_model.queue_free()
		npc_driver_model = null

func eject_driver(flee: bool) -> void:
	if not has_npc_driver:
		return
	open_doors_by_person()
	set_npc_driver(false)
	driver_bailed = true
	var ped: Pedestrian = Pedestrian.new()
	ped.name = "ExDriver_%d" % randi()
	var parent: Node = get_parent()
	if parent == null:
		return
	parent.add_child(ped)
	ped.global_position = global_position + global_transform.basis.x * 2.4 + Vector3.UP * 0.4
	if flee:
		ped.flee_from(global_position, 9.0)

# ---------- Мошинҳои корӣ (Таксӣ / Ёрии таъҷилӣ) ----------
func setup_job_vehicle(kind: String) -> void:
	job_type = kind
	var sign_root: Node3D = Node3D.new()
	sign_root.name = "JobSign"
	sign_root.position = Vector3(0.0, 1.55, -0.2)
	add_child(sign_root)
	var box: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.emission_enabled = true
	var label: Label3D = Label3D.new()
	label.pixel_size = 0.006
	label.font_size = 48
	label.outline_size = 8
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0.0, 0.45, 0.0)
	if kind == "taxi":
		mesh.size = Vector3(0.7, 0.22, 0.3)
		mat.albedo_color = Color(1.0, 0.82, 0.1)
		mat.emission = Color(1.0, 0.8, 0.1)
		mat.emission_energy_multiplier = 1.4
		label.text = "TAXI"
		label.modulate = Color(1.0, 0.85, 0.1)
		# Таксометр дар дохили салон (дар паҳлӯи панели асбобҳо)
		var meter: Label3D = Label3D.new()
		meter.name = "TaxiMeter"
		meter.text = "0.00 смн"
		meter.pixel_size = 0.0022
		meter.font_size = 40
		meter.outline_size = 6
		meter.modulate = Color(1.0, 0.25, 0.2)
		meter.position = Vector3(0.3, 1.08, 0.45)
		meter.rotation.y = PI
		meter.no_depth_test = false
		add_child(meter)
	else:
		mesh.size = Vector3(1.2, 0.14, 0.32)
		mat.albedo_color = Color(0.95, 0.95, 0.95)
		label.text = " 103"
		label.modulate = Color(1.0, 0.2, 0.2)
		for i in range(2):
			var light: OmniLight3D = OmniLight3D.new()
			light.light_color = Color(1.0, 0.1, 0.1) if i == 0 else Color(0.15, 0.35, 1.0)
			light.light_energy = 0.0
			light.omni_range = 9.0
			light.position = Vector3(-0.45 + 0.9 * i, 0.15, 0.0)
			sign_root.add_child(light)
			job_lights.append(light)
	box.mesh = mesh
	box.material_override = mat
	sign_root.add_child(box)
	sign_root.add_child(label)

func _update_job_lights(delta: float) -> void:
	job_light_timer += delta
	var on: bool = is_controlled and not is_destroyed
	var phase: bool = int(job_light_timer * 4.0) % 2 == 0
	for i in range(job_lights.size()):
		job_lights[i].light_energy = (5.0 if (i == 0) == phase else 0.0) if on else 0.0

# ---------- Зеҳни сунъии пойга ----------
func start_race_ai(points: Array[Vector3], speed: float) -> void:
	race_targets = points.duplicate()
	race_index = 0
	race_speed = speed
	race_finished = false
	race_stuck_timer = 0.0
	race_reverse_timer = 0.0
	ai_traffic_enabled = false
	sleeping = false

func _process_race_ai(delta: float) -> void:
	if race_index >= race_targets.size():
		race_finished = true
		engine_force = 0.0
		brake = brake_power
		return
	var target: Vector3 = race_targets[race_index]
	var flat: Vector2 = Vector2(target.x - global_position.x, target.z - global_position.z)
	if flat.length() < 11.0:
		race_index += 1
		return
	var speed: float = linear_velocity.length()
	if sleeping:
		sleeping = false
	var local: Vector3 = to_local(target)
	# steering-и мусбат = чап (+X)
	var angle: float = atan2(local.x, local.z)
	if race_reverse_timer > 0.0:
		race_reverse_timer -= delta
		engine_force = -reverse_power * 1.2
		brake = 0.0
		# Ба қафо бо рули баръакс, то пеши мошин ба самти нуқта гардад
		steering = -signf(angle) * steering_limit if absf(angle) > 0.05 else steering_limit
		return
	steering = move_toward(steering, clampf(angle * 1.3, -steering_limit, steering_limit), 3.0 * delta)
	var target_speed: float = race_speed * (0.55 if absf(angle) > 0.6 else 1.0)
	if speed < target_speed:
		engine_force = engine_power * 1.1
		brake = 0.0
	else:
		engine_force = 0.0
		brake = 3.0
	if speed < 1.2:
		race_stuck_timer += delta
		race_total_stuck += delta
		if race_stuck_timer > 2.0:
			race_stuck_timer = 0.0
			race_reverse_timer = 1.6
		# Агар хеле дароз дармонда бошад ва бозигар дур бошад, ба нуқтаи навбатӣ мегузарад
		if race_total_stuck > 9.0 and not _is_near_player(45.0):
			race_total_stuck = 0.0
			global_position = target + Vector3.UP * 0.8
			linear_velocity = Vector3.ZERO
			if race_index + 1 < race_targets.size():
				var nxt: Vector3 = race_targets[race_index + 1]
				rotation = Vector3(0.0, atan2(nxt.x - target.x, nxt.z - target.z), 0.0)
	else:
		race_stuck_timer = 0.0
		race_total_stuck = maxf(race_total_stuck - delta * 0.5, 0.0)

func race_progress_value() -> float:
	if race_index >= race_targets.size():
		return float(race_targets.size()) * 10000.0
	var target: Vector3 = race_targets[race_index]
	return float(race_index) * 10000.0 - global_position.distance_to(target)


func toggle_headlights() -> bool:
	# ФАРА: ҳолати ҳозираро баръакс мекунад — шаб ҳам хомӯш, рӯз ҳам фурӯзон
	headlights_override = 0 if headlights_on else 1
	headlights_manual = headlights_override == 1
	_update_headlights()
	return headlights_on
