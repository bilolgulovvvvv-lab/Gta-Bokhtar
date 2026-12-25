extends Node3D

const PlayerControllerScript: GDScript = preload("res://Gameplay/Player/PlayerController.gd")
const PREFERRED_MAP_PATHS: Array[String] = [
	"res://City/Buildings/BokhtarMap.tscn",
	"res://City/BokhtarMap.tscn",
	"res://Models/BokhtarMap.glb",
	"res://Models/BokhtarMap.gltf",
]
const VehicleControllerScript: GDScript = preload("res://Gameplay/Vehicles/VehicleController.gd")
const VEHICLE_MODELS: Array[String] = [
	"res://Gameplay/Vehicles/realistic-modern-car.glb",
	"res://Gameplay/Vehicles/red-sports-car.glb",
	"res://Gameplay/Vehicles/black-sports-car.glb",
	"res://Gameplay/Vehicles/gullwing-door-supercar.glb",
	"res://Gameplay/Vehicles/gt-race-car.glb",
]

@export var player_spawn: Vector3 = Vector3(0.0, 1.0, 8.0)
@export var map_scene_path: String = ""

func _ready() -> void:
	_create_lighting()
	_load_bokhtar_map()
	_create_player()
	_create_vehicles()
	_create_fallback_world()

func _load_bokhtar_map() -> void:
	var map_path: String = map_scene_path
	if map_path.is_empty():
		for candidate in PREFERRED_MAP_PATHS:
			if ResourceLoader.exists(candidate):
				map_path = candidate
				break

	if map_path.is_empty():
		return

	var resource: Resource = load(map_path)
	if resource is PackedScene:
		var map_instance: Node = (resource as PackedScene).instantiate()
		map_instance.name = "BokhtarMap"
		add_child(map_instance)
	else:
		push_error("Unsupported Bokhtar map resource: " + map_path)

func _create_lighting() -> void:
	var world_environment: WorldEnvironment = WorldEnvironment.new()
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.42, 0.68, 0.88)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_color = Color(0.74, 0.82, 0.88)
	environment.ambient_light_energy = 0.55
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.66, 0.76, 0.82)
	environment.fog_density = 0.004
	world_environment.environment = environment
	add_child(world_environment)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-42.0, -35.0, 0.0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	add_child(sun)

func _create_fallback_world() -> void:
	if get_node_or_null("BokhtarMap") != null:
		return

	var ground: StaticBody3D = StaticBody3D.new()
	ground.name = "Ground"
	add_child(ground)

	var ground_collision: CollisionShape3D = CollisionShape3D.new()
	var ground_shape: BoxShape3D = BoxShape3D.new()
	ground_shape.size = Vector3(220.0, 1.0, 220.0)
	ground_collision.shape = ground_shape
	ground_collision.position.y = -0.5
	ground.add_child(ground_collision)

	var ground_mesh: MeshInstance3D = MeshInstance3D.new()
	var ground_box: BoxMesh = BoxMesh.new()
	ground_box.size = Vector3(220.0, 1.0, 220.0)
	ground_mesh.mesh = ground_box
	ground_mesh.position.y = -0.5
	ground_mesh.material_override = _standard_material(Color(0.22, 0.31, 0.24), 0.9, 0.0)
	ground.add_child(ground_mesh)

	var road_material: StandardMaterial3D = _standard_material(Color(0.15, 0.16, 0.18), 0.85, 0.0)
	for road_x in [-60.0, -30.0, 0.0, 30.0, 60.0]:
		var road: MeshInstance3D = MeshInstance3D.new()
		var road_mesh: BoxMesh = BoxMesh.new()
		road_mesh.size = Vector3(7.5, 0.08, 220.0)
		road.mesh = road_mesh
		road.position = Vector3(road_x, 0.02, 0.0)
		road.material_override = road_material
		add_child(road)

	for road_z in [-60.0, -30.0, 0.0, 30.0, 60.0]:
		var road: MeshInstance3D = MeshInstance3D.new()
		var road_mesh: BoxMesh = BoxMesh.new()
		road_mesh.size = Vector3(220.0, 0.08, 7.5)
		road.mesh = road_mesh
		road.position = Vector3(0.0, 0.025, road_z)
		road.material_override = road_material
		add_child(road)

	var building_materials: Array[StandardMaterial3D] = [
		_standard_material(Color(0.62, 0.58, 0.50), 0.82, 0.08),
		_standard_material(Color(0.48, 0.55, 0.58), 0.78, 0.12),
		_standard_material(Color(0.52, 0.42, 0.34), 0.84, 0.06),
	]
	for block_x in [-78.0, -45.0, -15.0, 15.0, 45.0, 78.0]:
		for block_z in [-78.0, -45.0, -15.0, 15.0, 45.0, 78.0]:
			var building: StaticBody3D = StaticBody3D.new()
			building.name = "Building_%d_%d" % [int(block_x), int(block_z)]
			building.position = Vector3(block_x, 0.0, block_z)
			add_child(building)

			var width: float = 16.0
			var depth: float = 16.0
			var height: float = 7.0 + float((int(abs(block_x)) + int(abs(block_z))) % 16)

			var building_collision: CollisionShape3D = CollisionShape3D.new()
			var building_shape: BoxShape3D = BoxShape3D.new()
			building_shape.size = Vector3(width, height, depth)
			building_collision.shape = building_shape
			building_collision.position.y = height * 0.5
			building.add_child(building_collision)

			var building_mesh: MeshInstance3D = MeshInstance3D.new()
			var building_box: BoxMesh = BoxMesh.new()
			building_box.size = Vector3(width, height, depth)
			building_mesh.mesh = building_box
			building_mesh.position.y = height * 0.5
			building_mesh.material_override = building_materials[
				(int(abs(block_x)) + int(abs(block_z))) % building_materials.size()
			]
			building.add_child(building_mesh)

func _create_player() -> void:
	var player: CharacterBody3D = CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PlayerControllerScript)
	player.position = player_spawn
	add_child(player)

	var body_collision: CollisionShape3D = CollisionShape3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	body_collision.shape = capsule
	body_collision.position.y = 0.9
	player.add_child(body_collision)

	var model: Node3D = Node3D.new()
	model.name = "Model"
	player.add_child(model)

	var body: MeshInstance3D = MeshInstance3D.new()
	body.name = "Body"
	var body_mesh: CapsuleMesh = CapsuleMesh.new()
	body_mesh.radius = 0.38
	body_mesh.height = 1.43
	body.mesh = body_mesh
	body.position.y = 0.95
	body.material_override = _standard_material(Color(0.10, 0.32, 0.48), 0.15, 0.25)
	model.add_child(body)

	var head: MeshInstance3D = MeshInstance3D.new()
	head.name = "Head"
	var head_mesh: SphereMesh = SphereMesh.new()
	head_mesh.radius = 0.32
	head_mesh.height = 0.64
	head.mesh = head_mesh
	head.position.y = 2.05
	head.material_override = _standard_material(Color(0.72, 0.52, 0.36), 0.05, 0.1)
	model.add_child(head)

	var camera_pivot: Node3D = Node3D.new()
	camera_pivot.name = "CameraPivot"
	player.add_child(camera_pivot)

	var camera: Camera3D = Camera3D.new()
	camera.name = "Camera3D"
	camera.position = Vector3(0.0, 0.0, 5.5)
	camera.current = true
	camera_pivot.add_child(camera)
	camera_pivot.position.y = 1.7

func _standard_material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material

func _create_vehicles() -> void:
	var spawn_positions: Array[Vector3] = [
		Vector3(4.5, 0.5, 4.0),
		Vector3(-4.5, 0.5, 14.0),
		Vector3(4.5, 0.5, 24.0),
		Vector3(-4.5, 0.5, -10.0),
		Vector3(4.5, 0.5, -24.0),
	]

	for i in range(spawn_positions.size()):
		var vehicle: VehicleController = VehicleControllerScript.new()
		vehicle.name = "DrivableCar%d" % i
		vehicle.model_resource_path = VEHICLE_MODELS[i % VEHICLE_MODELS.size()]
		vehicle.model_scale = 1.0
		vehicle.position = spawn_positions[i]
		vehicle.rotation.y = PI if i % 2 == 0 else 0.0
		add_child(vehicle)
