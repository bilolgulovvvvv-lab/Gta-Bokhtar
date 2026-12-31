extends Node3D
class_name PoliceManager

# GTA-BOKHTAR
# Gameplay/Police/PoliceManager.gd
# Тақвияти динамикии полис (мошинҳои милитсия ва кормандони пиёда/ОМОН) вобаста ба 1–5 ситора

const PoliceCarScript: GDScript = preload("res://Gameplay/Police/PoliceCar.gd")
const PoliceOfficerScript: GDScript = preload("res://Gameplay/Police/PoliceOfficer.gd")

var player: PlayerController
var check_timer: float = 0.0
var last_wanted_level: int = 0
var spawned_cruisers: Array[PoliceCar] = []
var spawned_officers: Array[PoliceOfficer] = []

func _ready() -> void:
	add_to_group("police_manager")

func _process(delta: float) -> void:
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as PlayerController
		return

	if player.wanted_level != last_wanted_level:
		last_wanted_level = player.wanted_level
		_sync_police_forces()

	check_timer += delta
	if check_timer >= 2.0:
		check_timer = 0.0
		_sync_police_forces()

func _cleanup_lists() -> void:
	var valid_cars: Array[PoliceCar] = []
	for c in spawned_cruisers:
		if is_instance_valid(c):
			valid_cars.append(c)
	spawned_cruisers = valid_cars

	var valid_officers: Array[PoliceOfficer] = []
	for o in spawned_officers:
		if is_instance_valid(o):
			valid_officers.append(o)
	spawned_officers = valid_officers

func _sync_police_forces() -> void:
	_cleanup_lists()
	if not is_instance_valid(player):
		return

	var wanted: int = player.wanted_level
	if wanted <= 0:
		# Тоза кардани таъқиби иловагӣ пас аз паст шудани ситораҳо
		for c in spawned_cruisers:
			if is_instance_valid(c) and not c.is_controlled:
				c.queue_free()
		spawned_cruisers.clear()
		for o in spawned_officers:
			if is_instance_valid(o):
				o.queue_free()
		spawned_officers.clear()
		return

	# Шумораи талабшавандаи мошинҳо ва кормандон барои 1..5 ситора
	var desired_extra_cars: int = 0
	var desired_officers: int = 1
	var use_omon: bool = false

	match wanted:
		1:
			desired_extra_cars = 0 # 1 мошини асосӣ аллакай дар шаҳр ҳаст
			desired_officers = 1
		2:
			desired_extra_cars = 1
			desired_officers = 2
		3:
			desired_extra_cars = 1
			desired_officers = 4
		4:
			desired_extra_cars = 2
			desired_officers = 5
			use_omon = true
		5:
			desired_extra_cars = 3
			desired_officers = 6
			use_omon = true

	while spawned_cruisers.size() < desired_extra_cars:
		var pos: Vector3 = _pick_spawn_pos(32.0, 48.0)
		var cruiser: PoliceCar = PoliceCarScript.new()
		cruiser.name = "PoliceBackup_%d" % spawned_cruisers.size()
		cruiser.position = pos + Vector3(0.0, 0.7, 0.0)
		get_parent().add_child(cruiser)
		spawned_cruisers.append(cruiser)

	while spawned_officers.size() < desired_officers:
		var pos_o: Vector3 = _pick_spawn_pos(22.0, 36.0)
		var officer: PoliceOfficer = PoliceOfficerScript.new()
		officer.name = "PoliceOfficer_%d" % spawned_officers.size()
		officer.is_omon = use_omon
		officer.position = pos_o + Vector3(0.0, 0.9, 0.0)
		get_parent().add_child(officer)
		spawned_officers.append(officer)

func _pick_spawn_pos(min_r: float, max_r: float) -> Vector3:
	var angle: float = randf_range(0.0, TAU)
	var dist: float = randf_range(min_r, max_r)
	var base: Vector3 = player.global_position
	if is_instance_valid(player.current_vehicle):
		base = player.current_vehicle.global_position
	var candidate: Vector3 = base + Vector3(cos(angle) * dist, 0.0, sin(angle) * dist)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		Vector3(candidate.x, 120.0, candidate.z),
		Vector3(candidate.x, -20.0, candidate.z)
	)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var hit_pos: Vector3 = hit.get("position", candidate)
		candidate.y = hit_pos.y
	else:
		candidate.y = 0.5
	return candidate
