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

var model_resource_path: String = ""
var start_sound_player: AudioStreamPlayer3D
var acceleration_sound_player: AudioStreamPlayer3D
var horn_sound_player: AudioStreamPlayer3D
var crash_sound_player: AudioStreamPlayer3D
var obstacle_raycast: RayCast3D
var ram_area: Area3D
var stuck_timer: float = 0.0
var ram_cooldown: float = 0.0
var radio_system: RadioSystem

@export var traffic_waypoints: Array[Vector3] = []
var current_waypoint_idx: int = 0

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
	_create_ram_detector()
	if traffic_waypoints.is_empty():
		traffic_waypoints = [
			Vector3(6.0, 0.5, 42.0),
			Vector3(42.0, 0.5, 42.0),
			Vector3(42.0, 0.5, -42.0),
			Vector3(-42.0, 0.5, -42.0),
			Vector3(-42.0, 0.5, 42.0),
		]
	radio_system = RadioSystem.new()
	radio_system.name = "RadioSystem"
	add_child(radio_system)

func _create_traffic_sensors() -> void:
	obstacle_raycast = RayCast3D.new()
	obstacle_raycast.name = "FrontObstacleRay"
	obstacle_raycast.position = Vector3(0.0, 0.5, 2.2)
	obstacle_raycast.target_position = Vector3(0.0, 0.0, 8.5)
	obstacle_raycast.enabled = true
	add_child(obstacle_raycast)

func _create_ram_detector() -> void:
	ram_area = Area3D.new()
	ram_area.name = "RamDetector"
	ram_area.monitoring = true
	ram_area.monitorable = false
	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(2.2, 1.1, 4.5)
	col.shape = box
	col.position = Vector3(0.0, 0.7, 0.0)
	ram_area.add_child(col)
	ram_area.body_entered.connect(_on_ram_body_entered)
	add_child(ram_area)

func _on_ram_body_entered(body: Node) -> void:
	if body == self or body == current_player or ram_cooldown > 0.0:
		return
	var speed: float = linear_velocity.length()
	if speed < 4.5:
		return
	if body.has_method("take_damage"):
		ram_cooldown = 0.25
		var dmg: float = clampf(speed * 5.2, 22.0, 120.0)
		if body.has_method("apply_vehicle_knockback"):
			var knock: Vector3 = linear_velocity.normalized() * clampf(speed * 0.85, 5.0, 16.0) + Vector3(0.0, 4.0, 0.0)
			body.call("apply_vehicle_knockback", knock)
		body.call("take_damage", dmg)
		if crash_sound_player != null and not crash_sound_player.playing:
			crash_sound_player.play()
		if is_controlled and is_instance_valid(current_player):
			if body is Pedestrian or body.is_in_group("police_officers"):
				current_player.add_crime_stars(1)

func _physics_process(delta: float) -> void:
	ram_cooldown = maxf(ram_cooldown - delta, 0.0)
	if not is_controlled:
		if ai_traffic_enabled:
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

	var steering_input: float = input.x
	var target_steering: float = clampf(steering_input * steering_limit * speed_scale, -steering_limit, steering_limit)
	steering = move_toward(steering, target_steering, 2.2 * delta)

	if Input.is_key_pressed(KEY_SPACE) or mobile_brake_pressed:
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

func _process_traffic_ai(delta: float) -> void:
	# Маҳдудияти ҳудуди шаҳр: агар мошин аз ҳад дур равад ё афтад, ба роҳ бармегардонем
	if global_position.length() > 220.0 or global_position.y < -15.0:
		if not traffic_waypoints.is_empty():
			var wp_reset: Vector3 = traffic_waypoints[current_waypoint_idx]
			global_position = Vector3(wp_reset.x, 1.5, wp_reset.z)
			linear_velocity = Vector3.ZERO
			angular_velocity = Vector3.ZERO
		return

	var speed: float = linear_velocity.length()
	var has_obstacle: bool = obstacle_raycast != null and obstacle_raycast.is_colliding()

	if has_obstacle:
		# Дар пеш монеа (пиёдагард, мошин ё бозигар) ҳаст: тормоз мекунем
		engine_force = 0.0
		brake = brake_power * 1.6
		stuck_timer += delta
		if stuck_timer > 2.5:
			# Агар роҳ муддати дароз банд бошад, ба қафо гардиш мекунем
			engine_force = -reverse_power * 0.7
			steering = steering_limit * 0.75
			brake = 0.0
	else:
		stuck_timer = 0.0
		if not traffic_waypoints.is_empty():
			var wp: Vector3 = traffic_waypoints[current_waypoint_idx]
			var flat_dist: float = Vector2(wp.x - global_position.x, wp.z - global_position.z).length()
			if flat_dist < 8.0:
				current_waypoint_idx = (current_waypoint_idx + 1) % traffic_waypoints.size()
				wp = traffic_waypoints[current_waypoint_idx]
			var local_wp: Vector3 = to_local(wp)
			var target_steer: float = clampf(local_wp.x * 0.14, -steering_limit, steering_limit)
			steering = move_toward(steering, target_steer, 2.4 * delta)
		else:
			steering = move_toward(steering, 0.0, 1.8 * delta)

		if speed < traffic_speed_target:
			engine_force = 1200.0
			brake = 0.0
		else:
			engine_force = 0.0
			brake = 1.5

func interact(player: PlayerController) -> void:
	if is_controlled:
		if current_player == player:
			exit_vehicle()
	else:
		enter_vehicle(player)

func enter_vehicle(player: PlayerController) -> void:
	current_player = player
	is_controlled = true
	ai_traffic_enabled = false
	player.current_vehicle = self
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

func exit_vehicle() -> void:
	if not is_controlled or not is_instance_valid(current_player):
		return

	_stop_acceleration_sound()
	if radio_system != null:
		radio_system.stop_radio()

	var player: PlayerController = current_player
	var camera_pivot: Node3D = player.camera_pivot
	if camera_pivot != null:
		camera_pivot.reparent(player)
		camera_pivot.position = Vector3(0.0, 1.7, 0.0)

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

func repair_and_respray() -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	rotation.x = 0.0
	rotation.z = 0.0
	var colors: Array[Color] = [Color.RED, Color.DODGER_BLUE, Color.GOLD, Color.WEB_GREEN, Color.WHITE, Color.BLACK]
	var rnd_col: Color = colors[randi() % colors.size()]
	var body_mesh: MeshInstance3D = get_node_or_null("VehicleModel/Body") as MeshInstance3D
	if body_mesh != null and body_mesh.material_override is StandardMaterial3D:
		(body_mesh.material_override as StandardMaterial3D).albedo_color = rnd_col

func _unhandled_input(event: InputEvent) -> void:
	if not is_controlled or get_tree().paused:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			cycle_radio()
		elif event.keycode == KEY_H:
			if horn_sound_player != null and not horn_sound_player.playing:
				horn_sound_player.play()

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
		Vector3(-0.95, 0.42, 1.35),
		Vector3(0.95, 0.42, 1.35),
		Vector3(-0.95, 0.42, -1.35),
		Vector3(0.95, 0.42, -1.35),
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
		wheel.use_as_traction = i >= 2
		wheel.use_as_steering = i < 2
		add_child(wheel)

		var wheel_mesh: MeshInstance3D = MeshInstance3D.new()
		wheel_mesh.name = "Mesh"
		var wheel_cylinder: CylinderMesh = CylinderMesh.new()
		wheel_cylinder.top_radius = 0.38
		wheel_cylinder.bottom_radius = 0.38
		wheel_cylinder.height = 0.24
		wheel_cylinder.radial_segments = 16
		wheel_mesh.mesh = wheel_cylinder
		wheel_mesh.rotation_degrees.z = 90.0
		wheel_mesh.material_override = _standard_material(Color(0.035, 0.035, 0.045), 0.4, 0.05)
		wheel.add_child(wheel_mesh)

func _create_model() -> void:
	var model: Node3D = Node3D.new()
	model.name = "VehicleModel"
	model.scale = Vector3.ONE * model_scale
	add_child(model)

	if not model_resource_path.is_empty() and ResourceLoader.exists(model_resource_path):
		var resource: Resource = load(model_resource_path)
		if resource is PackedScene:
			var loaded: Node = (resource as PackedScene).instantiate()
			loaded.name = "LoadedModel"
			_sanitize_loaded_meshes(loaded)
			model.add_child(loaded)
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

func _standard_material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material

func _sanitize_loaded_meshes(node: Node) -> void:
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance: MeshInstance3D = child as MeshInstance3D
		if mesh_instance != null and mesh_instance.mesh == null:
			var fallback_mesh: BoxMesh = BoxMesh.new()
			fallback_mesh.size = Vector3(1.5, 0.5, 3.5)
			mesh_instance.mesh = fallback_mesh

func _create_audio() -> void:
	start_sound_player = _create_audio_player("StartSound", start_sound_path)
	acceleration_sound_player = _create_audio_player("AccelerationSound", acceleration_sound_path)
	horn_sound_player = _create_audio_player("HornSound", "res://Audio/Vehicles/car-horn.wav")
	crash_sound_player = _create_audio_player("CrashSound", "res://Audio/Vehicles/car-crash.wav")
	if acceleration_sound_player != null:
		acceleration_sound_player.stream_paused = true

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
