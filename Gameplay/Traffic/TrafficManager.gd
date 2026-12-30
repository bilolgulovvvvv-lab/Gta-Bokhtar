extends Node
class_name TrafficManager

# GTA-BOKHTAR
# Gameplay/Traffic/TrafficManager.gd
# Мошинҳои шаҳр дар роҳҳо пайдо мешаванд ва аз рӯи роҳ ҳаракат мекунанд.
# Системаи ситораҳо (1–5): ҳар қадар ситора зиёд, ҳамон қадар мошин ва милитсияи пиёда.

const VehicleControllerScript: GDScript = preload("res://Gameplay/Vehicles/VehicleController.gd")
const PoliceCarScript: GDScript = preload("res://Gameplay/Police/PoliceCar.gd")
const EnemyScript: GDScript = preload("res://Gameplay/Enemies/Enemy.gd")
const TRAFFIC_MODELS: Array[String] = [
	"res://Gameplay/Vehicles/realistic-modern-car.glb",
	"res://Gameplay/Vehicles/black-car.glb",
	"res://Gameplay/Vehicles/realistic-modern-car.glb",
	"res://Gameplay/Vehicles/red-sports-car.glb",
	"res://Gameplay/Vehicles/black-sports-car.glb",
	"res://Gameplay/Vehicles/gold-sports-car.glb",
	"res://Gameplay/Vehicles/2025_kuhl_racing_a90_gr_supra_spec-d.glb",
	"res://Gameplay/Vehicles/free_porsche_911_carrera_4s.glb",
]

@export var max_traffic: int = 18
@export var spawn_min_distance: float = 22.0
@export var spawn_max_distance: float = 170.0
@export var despawn_distance: float = 230.0

var player: PlayerController
var traffic_cars: Array[VehicleController] = []
var wanted_police_cars: Array[PoliceCar] = []
var police_officers: Array[Enemy] = []
var tick_timer: float = 0.1
var calm_timer: float = 0.0

func _ready() -> void:
	if OS.has_feature("mobile"):
		max_traffic = 10

func _process(delta: float) -> void:
	tick_timer -= delta
	if tick_timer > 0.0:
		return
	tick_timer = 0.5
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as PlayerController
		if player == null:
			return
	_cleanup()
	_update_traffic()
	_update_wanted_response()

func _cleanup() -> void:
	var origin: Vector3 = player.global_position
	for car in traffic_cars.duplicate():
		if not is_instance_valid(car):
			traffic_cars.erase(car)
		elif not car.is_controlled and car.global_position.distance_to(origin) > despawn_distance:
			traffic_cars.erase(car)
			car.queue_free()
	for car in wanted_police_cars.duplicate():
		if not is_instance_valid(car):
			wanted_police_cars.erase(car)
		elif not car.is_controlled and car.global_position.distance_to(origin) > despawn_distance * 1.3:
			wanted_police_cars.erase(car)
			car.queue_free()
	for officer in police_officers.duplicate():
		if not is_instance_valid(officer):
			police_officers.erase(officer)
		elif officer.global_position.distance_to(origin) > despawn_distance:
			police_officers.erase(officer)
			officer.queue_free()

func _find_spawn_point(min_dist: float, max_dist: float) -> Dictionary:
	var world: World3D = player.get_world_3d()
	for attempt in range(80):
		var probe: Vector3
		if randf() < 0.5:
			# Нисфи мошинҳо дар хиёбони марказӣ — шаҳр зинда дида шавад
			probe = Vector3(26.0, 0.0, clampf(player.global_position.z + randf_range(-80.0, 25.0), -78.0, 28.0))
			if probe.distance_to(player.global_position) < min_dist:
				continue
		else:
			var angle: float = randf() * TAU
			var dist: float = randf_range(min_dist, max_dist)
			probe = player.global_position + Vector3(cos(angle), 0.0, sin(angle)) * dist
		if not WorldUtil.is_road(world, probe):
			continue
		if _vehicle_near(probe, 12.0):
			continue
		var ground_y: float = WorldUtil.ground_height(world, probe, player.global_position.y)
		var dir: Vector3 = WorldUtil.road_direction(world, probe)
		if absf(probe.x - 26.0) < 0.1 and probe.z > -90.0 and probe.z < 40.0:
			# Дар хиёбон ҳарду самт: як тараф ба рост, дигар ба чап
			dir = Vector3(0.0, 0.0, 1.0) if randf() < 0.5 else Vector3(0.0, 0.0, -1.0)
		return {"pos": Vector3(probe.x, ground_y, probe.z), "dir": dir}
	return {}

func _vehicle_near(pos: Vector3, radius: float) -> bool:
	for node in get_tree().get_nodes_in_group("drivable"):
		if node is Node3D and (node as Node3D).global_position.distance_to(pos) < radius:
			return true
	return false

func _update_traffic() -> void:
	for n in range(3):
		_spawn_one_traffic_car()

func _spawn_one_traffic_car() -> void:
	if traffic_cars.size() >= max_traffic:
		return
	var spot: Dictionary = _find_spawn_point(spawn_min_distance, spawn_max_distance)
	if spot.is_empty():
		return
	var car: VehicleController = VehicleControllerScript.new()
	car.name = "Traffic_%d" % randi()
	car.model_resource_path = TRAFFIC_MODELS[randi() % TRAFFIC_MODELS.size()]
	car.ai_traffic_enabled = true
	car.traffic_speed_target = randf_range(9.0, 14.0)
	_place_vehicle(car, spot)
	traffic_cars.append(car)

func _place_vehicle(car: VehicleController, spot: Dictionary) -> void:
	var parent: Node = get_parent()
	parent.add_child(car)
	var dir: Vector3 = spot["dir"]
	# Ҳаракати росттарафа: дар хати рости худ (1.75 м аз маркази роҳ)
	var right: Vector3 = Vector3(-dir.z, 0.0, dir.x)
	car.global_position = (spot["pos"] as Vector3) + right * 1.75 + Vector3.UP * 0.7
	car.rotation.y = atan2(dir.x, dir.z)

func _update_wanted_response() -> void:
	var wanted: int = player.wanted_level
	if wanted <= 0:
		calm_timer += 1.0
		if calm_timer > 12.0:
			# Милитсияи иловагӣ бармегардад
			for officer in police_officers:
				if is_instance_valid(officer):
					officer.queue_free()
			police_officers.clear()
		return
	calm_timer = 0.0

	# Мошинҳои милитсия: 1 ситора = 1, ... 5 ситора = 5 (бо мошини патрули аслӣ)
	var desired_cars: int = clampi(wanted, 1, 5) - 1
	if wanted_police_cars.size() < desired_cars:
		var spot: Dictionary = _find_spawn_point(70.0, 120.0)
		if not spot.is_empty():
			var police: PoliceCar = PoliceCarScript.new()
			police.name = "PoliceBackup_%d" % randi()
			police.model_resource_path = "res://Gameplay/Vehicles/black-car.glb"
			_place_vehicle(police, spot)
			police.engine_power = 2600.0 + 250.0 * wanted
			wanted_police_cars.append(police)

	# Милитсияи пиёда: аз 2 ситора сар карда
	var desired_officers: int = 0 if wanted < 2 else (wanted - 1) * 2
	if police_officers.size() < desired_officers:
		var world: World3D = player.get_world_3d()
		var angle: float = randf() * TAU
		var probe: Vector3 = player.global_position + Vector3(cos(angle), 0.0, sin(angle)) * randf_range(28.0, 45.0)
		var officer: Enemy = EnemyScript.new()
		officer.name = "PoliceOfficer_%d" % randi()
		officer.is_police = true
		officer.run_speed = 6.4 + wanted * 0.3
		officer.attack_range = 18.0
		officer.damage_per_shot = 6.0 + wanted
		officer.fire_interval = 1.8
		get_parent().add_child(officer)
		officer.global_position = Vector3(probe.x, WorldUtil.ground_height(world, probe, player.global_position.y) + 1.0, probe.z)
		police_officers.append(officer)
